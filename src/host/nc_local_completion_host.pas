unit nc_local_completion_host;

{ Tab continuation of long input, off the keystroke path. The engine prepares a
  request: the decoded top1/top2 with its tail words (completing the word cut
  by the input end) and next words. A worker thread weighs them with the shared
  character LM, which also proposes its own next characters
  (nc_char_lm_choose_continuation), and hands an accepted continuation back on
  the caller's thread. Without an LM there is nothing to weigh and no result. }

interface

uses
    Winapi.Windows,
    System.SysUtils,
    System.Classes,
    System.SyncObjs,
    System.Generics.Collections,
    nc_engine_intf,
    nc_char_lm;

type
    TncLocalCompletionHost = class;

    TncLocalCompletionTask = record
        session_id: string;
        session_instance_id: UInt64;
        candidate_generation: UInt64;
        request: TncLongNeuralCompletionRequest;
    end;

    TncLocalCompletionResultEvent = reference to procedure(
        const task: TncLocalCompletionTask;
        const completion_result: TncLongNeuralCompletionResult);

    TncLocalCompletionFinishedEvent = reference to procedure(
        const task: TncLocalCompletionTask; const accepted: Boolean;
        const completion_result: TncLongNeuralCompletionResult);

    TncLocalCompletionWorker = class(TThread)
    private
        m_owner: TncLocalCompletionHost;
    protected
        procedure Execute; override;
    public
        constructor create(const owner: TncLocalCompletionHost);
        procedure detach_owner;
    end;

    TncLocalCompletionHost = class
    private
        m_lock: TCriticalSection;
        m_wakeup: TEvent;
        m_worker: TncLocalCompletionWorker;
        m_pending_task: TncLocalCompletionTask;
        m_has_pending_task: Boolean;
        m_result_event: TncLocalCompletionResultEvent;
        m_finished_event: TncLocalCompletionFinishedEvent;
        m_result_timeout_ms: UInt64;
        m_char_lm: IncCharLm;
        // Counts the models set: the worker's readings are one model's.
        m_char_lm_generation: Integer;
        // The worker's own: the readings of typed syllables (the model's
        // beam), by the text before the input and the syllables read.
        m_reading_cache: TDictionary<string, TArray<TncCharLmReading>>;
        m_reading_generation: Integer;
        procedure worker_execute;
        function pop_task(out task: TncLocalCompletionTask): Boolean;
        function run_task(const task: TncLocalCompletionTask;
            out completion_result: TncLongNeuralCompletionResult): Boolean;
        procedure queue_finished(const task: TncLocalCompletionTask;
            const accepted: Boolean;
            const completion_result: TncLongNeuralCompletionResult);
        procedure deliver_finished(const task: TncLocalCompletionTask;
            const accepted: Boolean;
            const completion_result: TncLongNeuralCompletionResult);
    public
        { finished_event also sees abstentions (benchmark bridges); a
          deterministic benchmark never drops a late result. }
        constructor create(const result_event: TncLocalCompletionResultEvent;
            const finished_event: TncLocalCompletionFinishedEvent = nil;
            const deterministic_benchmark: Boolean = False);
        destructor Destroy; override;
        procedure enqueue(const task: TncLocalCompletionTask);
        { Pass TncCharLmHost.background_view; nil turns Tab continuation off. }
        procedure set_char_lm(const model: IncCharLm);
    end;

implementation

uses
    nc_pinyin_parser;

const
    // A later result is dropped. The session also drops results for an input
    // that has moved on, so this only bounds how late a hint may appear: room
    // for a loaded machine while still ahead of a typical next keystroke.
    c_result_timeout_ms = 80;

constructor TncLocalCompletionWorker.create(
    const owner: TncLocalCompletionHost);
begin
    inherited create(True);
    FreeOnTerminate := False;
    Priority := tpLower;
    m_owner := owner;
end;

procedure TncLocalCompletionWorker.detach_owner;
begin
    m_owner := nil;
end;

procedure TncLocalCompletionWorker.Execute;
var
    owner: TncLocalCompletionHost;
begin
    owner := m_owner;
    if owner <> nil then
    begin
        owner.worker_execute;
    end;
end;

constructor TncLocalCompletionHost.create(
    const result_event: TncLocalCompletionResultEvent;
    const finished_event: TncLocalCompletionFinishedEvent;
    const deterministic_benchmark: Boolean);
begin
    inherited create;
    m_lock := TCriticalSection.Create;
    m_wakeup := TEvent.Create(nil, False, False, '');
    m_pending_task := Default(TncLocalCompletionTask);
    m_has_pending_task := False;
    m_char_lm_generation := 0;
    m_reading_generation := 0;
    m_reading_cache := TDictionary<string, TArray<TncCharLmReading>>.Create;
    m_result_event := result_event;
    m_finished_event := finished_event;
    if deterministic_benchmark then
        m_result_timeout_ms := 0
    else
        m_result_timeout_ms := c_result_timeout_ms;
    m_worker := TncLocalCompletionWorker.create(Self);
    m_worker.Start;
end;

destructor TncLocalCompletionHost.Destroy;
begin
    m_result_event := nil;
    m_finished_event := nil;
    if m_worker <> nil then
    begin
        m_worker.Terminate;
        m_wakeup.SetEvent;
        m_worker.WaitFor;
        TThread.RemoveQueuedEvents(m_worker);
        m_worker.detach_owner;
        m_worker.Free;
        m_worker := nil;
    end;
    m_wakeup.Free;
    m_wakeup := nil;
    m_lock.Free;
    m_lock := nil;
    m_reading_cache.Free;
    m_reading_cache := nil;
    inherited Destroy;
end;

function TncLocalCompletionHost.pop_task(
    out task: TncLocalCompletionTask): Boolean;
begin
    task := Default(TncLocalCompletionTask);
    m_lock.Acquire;
    try
        Result := m_has_pending_task;
        if Result then
        begin
            task := m_pending_task;
            m_pending_task := Default(TncLocalCompletionTask);
            m_has_pending_task := False;
        end;
    finally
        m_lock.Release;
    end;
end;

// A tail word's first replace_units syllables are exactly the last typed
// syllables (the word does not lengthen a syllable that may still be typed).
function tail_reread_is_exact(const query_syllables, word_pinyin, word_text: string;
    const replace_units: Integer): Boolean;
var
    typed: TArray<string>;
    parsed: TncPinyinParseResult;
    parser: TncPinyinParser;
    idx: Integer;
begin
    Result := False;
    typed := query_syllables.Split([''''], TStringSplitOptions.ExcludeEmpty);
    if (replace_units < 1) or (replace_units > Length(typed)) then
        Exit;
    parser := TncPinyinParser.create;
    try
        parsed := parser.parse(LowerCase(word_pinyin.Replace(#3, '').Replace('''', '')));
    finally
        parser.Free;
    end;
    if Length(parsed) <> nc_char_lm_code_point_count(word_text) then
        Exit;
    for idx := 0 to replace_units - 1 do
        if not SameText(parsed[idx].text, typed[Length(typed) - replace_units + idx]) then
            Exit;
    Result := True;
end;

function TncLocalCompletionHost.run_task(const task: TncLocalCompletionTask;
    out completion_result: TncLongNeuralCompletionResult): Boolean;
const
    // As the engine asks of a hint (apply_partial_syllable_completion).
    c_min_saved_letters = 2;
    // The steps of reading typed syllables that are kept.
    c_reading_cache_limit = 256;
    // No probability mass, on the scale of log probabilities.
    c_nothing = -1.0e300;
var
    started_at: UInt64;
    char_lm: IncCharLm;
    best, generation: Integer;
    probability, typed_share, least: Double;
    rich: Boolean;

    function in_time: Boolean;
    begin
        Result := (m_result_timeout_ms = 0) or
            (GetTickCount64 - started_at <= m_result_timeout_ms);
    end;

    // The character of the syllable being typed and what follows it; whether
    // the engine would show it (a hint saves two letters or more).
    function partial_answer(out answer: TncLongNeuralCompletionResult): Boolean;
    var
        letters, saved: Integer;
    begin
        answer := Default(TncLongNeuralCompletionResult);
        answer.confidence := probability;
        answer.partial := True;
        answer.suffix_text := task.request.partial_chars[best];
        answer.suffix_pinyin_path := task.request.partial_syllables[best];
        answer.base_rank := 1;
        letters := Length(answer.suffix_pinyin_path) - Length(task.request.partial_letters);
        // What follows the character is taken by the letters the hint saves
        // (nc_char_lm_extend_continuation): freely while the hint is not
        // worth its key, since it has nothing to lose. Not where the letters
        // are a syllable themselves: there the character of a longer syllable
        // takes the place of the typed reading's answer, so a hint that
        // saves a letter has that answer to lose, and what follows it needs
        // the one probability (without the letters), as before 2026-12-18.
        saved := letters;
        if task.request.partial_is_syllable and
            (nc_char_lm_tab_rule('ext_syllable', 0.0) = 0.0) then
            saved := -1;
        answer.extension := nc_char_lm_extend_continuation(char_lm,
            task.request.context_text,
            task.request.partial_base_text + answer.suffix_text,
            nc_char_lm_partial_extend_probability, saved);
        Result := (answer.extension <> '') or (letters >= c_min_saved_letters);
    end;

    // The answer of the typed reading: the next character after a short
    // input, the Tab tree's continuation of a long one. False without one to
    // show; the confidence is set wherever the model was asked.
    function typed_answer(out answer: TncLongNeuralCompletionResult): Boolean;
    var
        candidates: TArray<TncCharLmContinuation>;
        sources: TArray<Integer>;
        item, chosen: TncCharLmContinuation;
        base, next_char: string;
        idx, choice: Integer;
        confidence, floor: Double;
    begin
        Result := False;
        answer := Default(TncLongNeuralCompletionResult);
        if task.request.sure_next_only then
        begin
            // A short input: the next character after its reading, at the share
            // a syllable being typed needs, and what follows that.
            if not nc_char_lm_next_char(char_lm, task.request.context_text,
                task.request.top1_text, next_char, confidence) then
                Exit;
            answer.confidence := confidence;
            answer.typed_share := typed_share;
            // Where the last syllable begins longer ones the hint is right only
            // if the syllable ended. It is shown whatever share the model gives
            // the typed syllable: a longer syllable's character sure enough took
            // its place above, and a hint the typist does not take costs nothing.
            if rich then
                floor := nc_char_lm_partial_min_probability
            else
                floor := nc_char_lm_partial_plain_min_probability;
            // Sure of no character: no answer, and a completion of the
            // dictionary's beside it stays.
            if confidence < floor then
                Exit;
            answer.suffix_text := next_char;
            answer.suffix_path := next_char;
            answer.base_rank := 1;
            answer.replace_units := 0;
            answer.lm_next := True;
            answer.extension := nc_char_lm_extend_continuation(char_lm,
                task.request.context_text, task.request.top1_text + next_char,
                nc_char_lm_partial_extend_probability, nc_char_lm_syllable_letters(next_char));
            Exit(True);
        end;
        // The engine's tail and next words stay on the result, so reports see
        // them and the chosen one can be returned with its reading.
        answer.candidates := Copy(task.request.tail_candidates);
        answer.typed_share := typed_share;
        for idx := 0 to High(answer.candidates) do
        begin
            case answer.candidates[idx].base_rank of
                1: base := task.request.top1_text;
                2: base := task.request.top2_text;
            else
                Continue;
            end;
            if (base = '') or (answer.candidates[idx].suffix_text = '') or
                (answer.candidates[idx].replace_units < 0) or
                (answer.candidates[idx].replace_units >= Length(base)) then
                Continue;
            item := Default(TncCharLmContinuation);
            item.base_text := Copy(base, 1, Length(base) -
                answer.candidates[idx].replace_units);
            item.suffix_text := answer.candidates[idx].suffix_text;
            item.full_base_text := base;
            item.base_rank := answer.candidates[idx].base_rank;
            item.replace_units := answer.candidates[idx].replace_units;
            item.tail_rank := answer.candidates[idx].tail_rank;
            item.exact_reread := tail_reread_is_exact(task.request.query_syllables,
                answer.candidates[idx].suffix_pinyin_path,
                item.suffix_text, item.replace_units);
            candidates := candidates + [item];
            sources := sources + [idx];
        end;
        if ((Length(candidates) = 0) and (task.request.top1_text = '')) or
            not nc_char_lm_choose_continuation(char_lm, task.request.context_text,
            candidates, [task.request.top1_text, task.request.top2_text], chosen, choice,
            confidence) then
            Exit;
        answer.confidence := confidence;
        if confidence < nc_char_lm_tab_min_probability then
            Exit;
        if choice < 0 then
        begin
            // An LM next character: the engine reads it and checks the re-read
            // typed tail before showing it.
            next_char := Copy(chosen.suffix_text, chosen.replace_units + 1, MaxInt);
            answer.suffix_text := chosen.suffix_text;
            answer.suffix_path := next_char;
            if chosen.replace_units > 0 then
                answer.suffix_path := Copy(chosen.suffix_text, 1,
                    chosen.replace_units) + #3 + next_char;
            answer.base_rank := chosen.base_rank;
            answer.replace_units := chosen.replace_units;
            answer.lm_next := True;
        end
        else
        begin
            idx := sources[choice];
            answer.suffix_text := answer.candidates[idx].suffix_text;
            answer.suffix_pinyin_path := answer.candidates[idx].suffix_pinyin_path;
            answer.suffix_path := answer.candidates[idx].suffix_path;
            answer.base_rank := answer.candidates[idx].base_rank;
            answer.replace_units := answer.candidates[idx].replace_units;
        end;
        // The LM's confident continuation follows, so that a word is not cut after
        // its first character; the engine reads it from the dictionary.
        if chosen.lm_next then
            answer.extension := nc_char_lm_extend_continuation(char_lm,
                task.request.context_text, chosen.base_text + chosen.suffix_text,
                nc_char_lm_tab_extend_lm_next_probability)
        else
            answer.extension := nc_char_lm_extend_continuation(char_lm,
                task.request.context_text, chosen.base_text + chosen.suffix_text,
                nc_char_lm_tab_extend_word_probability);
        Result := True;
    end;

    // ln(exp(left) + exp(right)); c_nothing stands for no mass.
    function log_add(const left, right: Double): Double;
    begin
        if left <= c_nothing / 2 then
            Exit(right);
        if right <= c_nothing / 2 then
            Exit(left);
        if left >= right then
            Result := left + Ln(1.0 + Exp(right - left))
        else
            Result := right + Ln(1.0 + Exp(left - right));
    end;

    // The readings of the request's first count syllables the model rates
    // highest after the text before the input, one syllable a step; a step
    // made at an earlier key is kept.
    function readings_of(const count: Integer; out value: TArray<TncCharLmReading>): Boolean;
    var
        key: string;
        k: Integer;
        previous: TArray<TncCharLmReading>;
    begin
        Result := False;
        SetLength(value, 0);
        if (count < 1) or (count > Length(task.request.reading_chars)) or
            (count > Length(task.request.reading_syllables)) then
            Exit;
        key := task.request.context_text + #1;
        SetLength(previous, 0);
        for k := 0 to count - 1 do
        begin
            key := key + task.request.reading_syllables[k] + '''';
            if not m_reading_cache.TryGetValue(key, value) then
            begin
                if not nc_char_lm_extend_readings(char_lm, task.request.context_text, previous,
                    task.request.reading_chars[k], c_char_lm_reading_width, value) then
                    Exit;
                if m_reading_cache.Count >= c_reading_cache_limit then
                    m_reading_cache.Clear;
                m_reading_cache.AddOrSetValue(key, value);
            end;
            previous := value;
        end;
        Result := Length(value) > 0;
    end;

    // The answer on the worker's own reading of the typed syllables: the
    // readings the model rates highest and the page's, each with the
    // character that follows it (the next character at a syllable end, the
    // character the letters begin inside a syllable; both where the last
    // syllable's letters may go on). A reading weighs its probability after
    // the text before the input, the page's exp(prior) times that; the
    // answer is the pair of reading and character with the largest weight,
    // its confidence that weight's share of all the readings'.
    function reading_answer(out answer: TncLongNeuralCompletionResult): Boolean;
    var
        next_model: IncCharLmNext;
        bases: TArray<TncCharLmReading>;
        texts, longer_chars, longer_syllables, next_chars: TArray<string>;
        next_texts: TArray<Integer>;
        logp, next_logp: TArray<Single>;
        text_logp: TArray<Double>;
        char_logp: TArray<TArray<Double>>;
        page: string;
        n, idx, at, budget, saved: Integer;
        prior, total, weight, score, top, longer_bonus, longer_top: Double;
        reading_texts, longer_texts, asked_texts: TArray<string>;
        reading_page, longer_page: string;
        asked: TArray<Integer>;
        asked_logp: TArray<Single>;
        longer_text_logp: TArray<Double>;
        longer_char_logp: TArray<TArray<Double>>;
        have_longer: Boolean;
        ok_next: Boolean;

        procedure collect(const count: Integer; const page_text: string);
        var
            k: Integer;
            found: Boolean;
        begin
            SetLength(texts, 0);
            if (count >= 1) and readings_of(count, bases) then
            begin
                SetLength(texts, Length(bases));
                for k := 0 to High(bases) do
                    texts[k] := bases[k].text;
            end;
            page := '';
            if (count >= 1) and (Length(page_text) = count) then
            begin
                page := page_text;
                found := False;
                for k := 0 to High(texts) do
                    found := found or (texts[k] = page);
                if not found then
                    texts := texts + [page];
            end;
        end;
    begin
        Result := False;
        answer := Default(TncLongNeuralCompletionResult);
        n := Length(task.request.reading_chars);
        if (n = 0) or (Length(task.request.reading_syllables) <> n) then
            Exit;
        prior := nc_char_lm_tab_rule('read_prior', c_char_lm_reading_prior);
        total := c_nothing;
        top := c_nothing;
        if (task.request.partial_letters <> '') and not task.request.partial_is_syllable then
        begin
            // A syllable being typed, behind the readings of every complete one.
            collect(n, task.request.partial_base_text);
            if (Length(texts) = 0) or (Length(task.request.partial_chars) = 0) or
                not nc_char_lm_query_after(char_lm, task.request.context_text, texts,
                task.request.partial_chars, text_logp, char_logp) then
                Exit;
            for idx := 0 to High(texts) do
            begin
                weight := text_logp[idx];
                if texts[idx] = page then
                    weight := weight + prior;
                for at := 0 to High(task.request.partial_chars) do
                begin
                    if (at > High(task.request.partial_syllables)) or
                        (char_logp[idx][at] <= c_char_lm_no_logp / 2) then
                        Continue;
                    score := weight + char_logp[idx][at];
                    total := log_add(total, score);
                    if score > top then
                    begin
                        top := score;
                        answer.base_text := texts[idx];
                        answer.suffix_text := task.request.partial_chars[at];
                        answer.suffix_pinyin_path := task.request.partial_syllables[at];
                        answer.partial := True;
                    end;
                end;
            end;
        end
        else
        begin
            // A syllable end: the next character after each reading.
            if not Supports(char_lm, IncCharLmNext, next_model) then
                Exit;
            collect(n, task.request.top1_text);
            if Length(texts) = 0 then
                Exit;
            reading_texts := texts;
            reading_page := page;
            budget := 2 + nc_char_lm_code_point_count(task.request.context_text);
            for idx := 0 to High(reading_texts) do
                Inc(budget, nc_char_lm_code_point_count(reading_texts[idx]));
            // The last syllable's letters may go on: the characters of the
            // longer syllables after the readings of those before it, weighed
            // first. Their rows are kept from the key before, and a reading
            // whose own weight lies below the best of them can be the answer
            // with no character after it, so its next character is not asked.
            have_longer := False;
            longer_top := c_nothing;
            longer_bonus := 0.0;
            SetLength(longer_texts, 0);
            longer_page := '';
            if task.request.partial_is_syllable then
            begin
                SetLength(longer_chars, 0);
                SetLength(longer_syllables, 0);
                for at := 0 to High(task.request.partial_chars) do
                    if (at <= High(task.request.partial_syllables)) and
                        (task.request.partial_syllables[at] <> task.request.partial_letters) then
                    begin
                        longer_chars := longer_chars + [task.request.partial_chars[at]];
                        longer_syllables := longer_syllables + [task.request.partial_syllables[at]];
                    end;
                if n > 1 then
                    collect(n - 1, task.request.partial_base_text)
                else
                begin
                    texts := [''];
                    page := '';
                end;
                longer_texts := texts;
                longer_page := page;
                longer_bonus := Ln(nc_char_lm_tab_rule('read_longer', 1.0));
                have_longer := (Length(longer_chars) > 0) and (Length(longer_texts) > 0) and
                    nc_char_lm_query_after(char_lm, task.request.context_text, longer_texts, longer_chars,
                    longer_text_logp, longer_char_logp);
                if have_longer then
                    for idx := 0 to High(longer_texts) do
                    begin
                        weight := longer_text_logp[idx];
                        if (longer_page <> '') and (longer_texts[idx] = longer_page) then
                            weight := weight + prior;
                        for at := 0 to High(longer_chars) do
                            if (longer_char_logp[idx][at] > c_char_lm_no_logp / 2) and
                                (weight + longer_char_logp[idx][at] + longer_bonus > longer_top) then
                                longer_top := weight + longer_char_logp[idx][at] + longer_bonus;
                    end;
            end;
            // The readings' own weights, then the next character of those that
            // can still lead: the same bits as one call for them all.
            ok_next := (char_lm.score_texts(task.request.context_text, reading_texts, Length(reading_texts),
                budget, logp) >= Length(reading_texts)) and (Length(logp) >= Length(reading_texts));
            if ok_next then
            begin
                SetLength(asked, Length(reading_texts));
                SetLength(asked_texts, 0);
                SetLength(next_texts, 0);
                for idx := 0 to High(reading_texts) do
                begin
                    weight := logp[idx];
                    if reading_texts[idx] = reading_page then
                        weight := weight + prior;
                    asked[idx] := -1;
                    if weight >= longer_top then
                    begin
                        asked[idx] := Length(asked_texts);
                        next_texts := next_texts + [Length(asked_texts)];
                        asked_texts := asked_texts + [reading_texts[idx]];
                    end;
                end;
                if Length(asked_texts) > 0 then
                    ok_next := (next_model.score_texts_next(task.request.context_text, asked_texts,
                        Length(asked_texts), budget, next_texts, 1, asked_logp, next_chars,
                        next_logp) >= Length(asked_texts)) and (Length(next_chars) >= Length(asked_texts)) and
                        (Length(next_logp) >= Length(asked_texts));
            end;
            if not ok_next then
                Exit;
            for idx := 0 to High(reading_texts) do
            begin
                weight := logp[idx];
                if reading_texts[idx] = reading_page then
                    weight := weight + prior;
                total := log_add(total, weight);
                if (asked[idx] < 0) or (next_chars[asked[idx]] = '') then
                    Continue;
                score := weight + next_logp[asked[idx]];
                if score > top then
                begin
                    top := score;
                    answer.base_text := reading_texts[idx];
                    answer.suffix_text := next_chars[asked[idx]];
                    answer.suffix_pinyin_path := '';
                    answer.partial := False;
                    answer.lm_next := True;
                end;
            end;
            if have_longer then
                for idx := 0 to High(longer_texts) do
                begin
                    weight := longer_text_logp[idx];
                    if (longer_page <> '') and (longer_texts[idx] = longer_page) then
                        weight := weight + prior;
                    for at := 0 to High(longer_chars) do
                    begin
                        if longer_char_logp[idx][at] <= c_char_lm_no_logp / 2 then
                            Continue;
                        score := weight + longer_char_logp[idx][at];
                        total := log_add(total, score);
                        if score + longer_bonus > top then
                        begin
                            top := score + longer_bonus;
                            answer.base_text := longer_texts[idx];
                            answer.suffix_text := longer_chars[at];
                            answer.suffix_pinyin_path := longer_syllables[at];
                            answer.partial := True;
                            answer.lm_next := False;
                        end;
                    end;
                end;
        end;
        if (top <= c_nothing / 2) or (answer.suffix_text = '') then
            Exit;
        answer.reading := True;
        answer.base_rank := 1;
        answer.typed_share := -1.0;
        answer.confidence := Exp(top - total);
        if answer.confidence > 1.0 then
            answer.confidence := 1.0;
        if rich then
            least := nc_char_lm_partial_min_probability
        else
            least := nc_char_lm_partial_plain_min_probability;
        if answer.confidence < least then
            Exit;
        if answer.partial then
            saved := Length(answer.suffix_pinyin_path) - Length(task.request.partial_letters)
        else
            saved := nc_char_lm_syllable_letters(answer.suffix_text);
        answer.extension := nc_char_lm_extend_continuation(char_lm, task.request.context_text,
            answer.base_text + answer.suffix_text, nc_char_lm_partial_extend_probability, saved);
        // A hint saves two letters or more.
        Result := (answer.extension <> '') or (saved >= c_min_saved_letters);
    end;

begin
    Result := False;
    completion_result := Default(TncLongNeuralCompletionResult);
    typed_share := -1.0;
    m_lock.Acquire;
    try
        char_lm := m_char_lm;
        generation := m_char_lm_generation;
    finally
        m_lock.Release;
    end;
    if char_lm = nil then
        Exit;
    started_at := GetTickCount64;
    // Text enough before the input (c_char_lm_judging_context): the model's
    // own characters inside a syllable take the share for it.
    rich := Length(task.request.context_text) >= c_char_lm_judging_context;
    if generation <> m_reading_generation then
    begin
        m_reading_cache.Clear;
        m_reading_generation := generation;
    end;
    // The worker's own reading of the typed syllables, where the request
    // has their characters (attach_tab_readings); else, or without an answer
    // there, the page's reading as before.
    if (Length(task.request.reading_chars) > 0) and reading_answer(completion_result) then
        Exit(in_time);
    completion_result := Default(TncLongNeuralCompletionResult);
    if task.request.partial_letters <> '' then
    begin
        // A syllable still being typed: the character its letters begin, and
        // what follows it. Where the letters are a syllable themselves (the
        // request then has the decoded texts as well), the answer stands only
        // when the character reads a longer one; else the decoded texts are
        // continued as at any syllable end.
        if not nc_char_lm_choose_partial(char_lm, task.request.context_text,
            task.request.partial_base_text, task.request.partial_chars,
            task.request.partial_syllables, task.request.partial_letters, best, probability,
            typed_share) then
        begin
            best := -1;
            typed_share := -1.0;
        end;
        if (best >= 0) and (best <= High(task.request.partial_syllables)) and
            (task.request.partial_syllables[best] <> task.request.partial_letters) then
        begin
            // Letters that may be a syllable of their own ask for more than
            // letters inside one, with text before the input as well; inside
            // a syllable a character without that text has its own share.
            if task.request.partial_is_syllable then
                least := nc_char_lm_partial_syllable_min_probability
            else if rich then
                least := nc_char_lm_partial_min_probability
            else
                least := nc_char_lm_partial_plain_min_probability;
            completion_result.confidence := probability;
            // The engine shows a hint that saves two letters or more: the
            // character of a syllable one letter longer than the typed one,
            // with nothing the model is sure of behind it, is not shown.
            // Where the letters are a syllable of their own, the typed
            // reading's continuation takes its place, not an empty Tab area.
            if (probability >= least) and
                (partial_answer(completion_result) or (task.request.top1_text = '')) then
                Exit(in_time);
        end;
        // No character is sure, or the one that is would not be shown: the
        // decoded texts are continued, where the request has them.
        if task.request.top1_text = '' then
            Exit;
        completion_result := Default(TncLongNeuralCompletionResult);
    end;
    Result := typed_answer(completion_result) and in_time;
end;

procedure TncLocalCompletionHost.queue_finished(
    const task: TncLocalCompletionTask; const accepted: Boolean;
    const completion_result: TncLongNeuralCompletionResult);
var
    task_copy: TncLocalCompletionTask;
    accepted_copy: Boolean;
    result_copy: TncLongNeuralCompletionResult;
begin
    task_copy := task;
    accepted_copy := accepted;
    result_copy := completion_result;
    TThread.Queue(m_worker,
        procedure
        begin
            deliver_finished(task_copy, accepted_copy, result_copy);
        end);
end;

procedure TncLocalCompletionHost.deliver_finished(
    const task: TncLocalCompletionTask; const accepted: Boolean;
    const completion_result: TncLongNeuralCompletionResult);
var
    handler: TncLocalCompletionResultEvent;
    finished_handler: TncLocalCompletionFinishedEvent;
begin
    handler := m_result_event;
    if accepted and Assigned(handler) then
    begin
        handler(task, completion_result);
    end;
    finished_handler := m_finished_event;
    if Assigned(finished_handler) then
    begin
        finished_handler(task, accepted, completion_result);
    end;
end;

procedure TncLocalCompletionHost.worker_execute;
var
    task: TncLocalCompletionTask;
    completion_result: TncLongNeuralCompletionResult;
    accepted: Boolean;
begin
    while (m_worker <> nil) and (not m_worker.Terminated) do
    begin
        if not pop_task(task) then
        begin
            m_wakeup.WaitFor(250);
            if m_worker.Terminated then
            begin
                Break;
            end;
            if not pop_task(task) then
            begin
                Continue;
            end;
        end;
        if m_worker.Terminated then
        begin
            Break;
        end;
        accepted := run_task(task, completion_result);
        // Production only needs accepted results. The optional finished event
        // lets synchronous benchmark bridges observe abstentions without
        // adding no-op main-thread callbacks to the normal Host path.
        if accepted or Assigned(m_finished_event) then
        begin
            queue_finished(task, accepted, completion_result);
        end;
    end;
end;

procedure TncLocalCompletionHost.enqueue(
    const task: TncLocalCompletionTask);
begin
    // A request for a syllable still being typed may have no decoded text.
    if (task.session_id = '') or
        (task.request.query_prefix = '') or
        ((task.request.top1_anchor_path = '') and (task.request.partial_letters = '')) then
    begin
        Exit;
    end;
    m_lock.Acquire;
    try
        m_pending_task := task;
        m_has_pending_task := True;
    finally
        m_lock.Release;
    end;
    m_wakeup.SetEvent;
end;

procedure TncLocalCompletionHost.set_char_lm(const model: IncCharLm);
begin
    m_lock.Acquire;
    try
        m_char_lm := model;
        Inc(m_char_lm_generation);
    finally
        m_lock.Release;
    end;
end;

end.
