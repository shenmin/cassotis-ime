unit nc_input_respelling;

{ Other spellings of a long input, for the engine to decode where the keys as
  typed read badly: with fuzzy pinyin on, the syllables respelled by its rules
  (zi for zhi, chan for chang), and where the letters stop reading as
  syllables, the letters with one typo undone. Each spelling comes with the
  text of its heaviest dictionary words, a rough reading the shared LM can
  compare with the typed reading's first candidate (TncEngine.try_respell_input).

  The path score of a spelling: every word costs c_respell_edge_cost, weighs
  c_respell_weight_scale per 1000 of its dictionary weight (at most 1200), and
  every syllable respelled costs c_respell_change_cost. Tuned on the official
  long cases respelled by tools/build_fuzzy_cases.py, rows 2000 to 3499. }

interface

uses
    System.SysUtils,
    System.Math,
    System.Generics.Collections,
    System.Generics.Defaults,
    nc_types,
    nc_fuzzy_pinyin,
    nc_pinyin_parser;

type
    // The heaviest dictionary word of exactly units characters under key.
    TncRespellWordLookup = reference to function(const key: string;
        const units: Integer; out text: string; out weight: Integer): Boolean;

    TncRespelling = record
        syllables: TArray<string>;
        text: string;
        score: Double;
        changes: Integer;
    end;
    TncRespellings = TArray<TncRespelling>;

    // The engine's choice of a respelling (TncEngine.try_respell_input).
    // CASSOTIS_RESPELL=name=value,... sets them for a tuning run.
    TncRespellParams = record
        // Respellings by the fuzzy rules the shared LM reads.
        fuzzy_count: Integer;
        // Corrections of a typo the shared LM reads, the best by their paths.
        typo_count: Integer;
        // Letters before the place where the letters stop reading as
        // syllables that a typo correction may change.
        typo_window: Integer;
        // How far the rough text of a respelling has to lead the typed
        // input's first candidate to be decoded (nats).
        fuzzy_lead: Double;
        typo_lead: Double;
        // How far the first candidate of the respelling's decode has to lead
        // the typed input's to be kept (nats).
        fuzzy_keep: Double;
        typo_keep: Double;
        // No LM call where every respelling's path lies this far below the
        // typed one's.
        fuzzy_floor: Double;
        // The short-phrase stage's readings respelled by the fuzzy rules, and
        // what a respelled syllable costs a draft of one (nats).
        phrase_readings: Integer;
        phrase_cost: Double;
        // What a character fuzzy pinyin matched costs where the shared LM
        // orders a syllable's characters after a context (nats a respelled
        // syllable; negative: such a character keeps its place).
        char_cost: Double;
        // The same for a word of two to four syllables against the page's
        // first word (TncEngine.apply_fuzzy_short_word).
        word_cost: Double;
    end;

const
    c_respell_edge_cost = 4.0;
    c_respell_weight_scale = 2.0;
    c_respell_weight_cap = 1200;
    c_respell_change_cost = 1.0;
    c_respell_max_span = 4;
    c_respell_span_changes = 2;

function nc_respell_params: TncRespellParams;
// The count best spellings of the syllables by the dictionary's words, the
// syllables as typed among them (changes 0) whenever any path reads them.
function nc_best_respellings(const syllables: TArray<string>;
    const rules: TncFuzzyPinyinRules; const lookup: TncRespellWordLookup;
    const count: Integer): TncRespellings;
// Whether the letters read as canonical syllables to their end (an r right
// after a syllable reads as erhua).
function nc_letters_read_as_syllables(const letters: string): Boolean;
// Whether the letters read as syllables, the last one possibly unfinished
// (zhongguoq on the way to zhongguoqi): no typo while typing.
function nc_letters_read_while_typing(const letters: string): Boolean;
// The number of letters from the start that read as syllables at most (the
// whole length where they all do).
function nc_letters_read_up_to(const letters: string): Integer;
// The letters with one key undone near where they stop reading as syllables:
// a letter left out, two letters swapped back, a letter put in or replaced,
// within window letters before that place and the letter after it. Only
// spellings that read as syllables to their end; none where the letters
// already do.
function nc_single_edit_corrections(const letters: string;
    const window: Integer): TArray<string>;
// The letters typed that a respelling's first respelled_letters letters stand
// for: the keys and the respelling (apostrophes left out) aligned by the
// fewest edits (a letter kept, replaced, put in or left out, or two letters
// swapped), the typed letters up to that place on the alignment. A typed
// letter the respelling dropped right there stays with the rest. -1 where the
// place takes no letter or every letter of the keys.
// boundary_swapped: two typed letters swapped across the place (youysa for
// youya|shuo): the result then counts the letters up to the second of the
// pair, which the prefix takes, and the first goes with the rest, as
// nc_try_split_pinyin_input splits such keys. Without the out parameter such a
// place gives -1.
function nc_respelled_letters_typed(const typed, respelled: string;
    const respelled_letters: Integer; out boundary_swapped: Boolean): Integer; overload;
function nc_respelled_letters_typed(const typed, respelled: string;
    const respelled_letters: Integer): Integer; overload;

implementation

var
    g_params: TncRespellParams;

function nc_respell_params: TncRespellParams;
begin
    Result := g_params;
end;

procedure load_params;
var
    item, name, value: string;
    at: Integer;
begin
    g_params.fuzzy_count := 8;
    g_params.typo_count := 10;
    g_params.typo_window := 4;
    g_params.fuzzy_lead := -2.0;
    g_params.typo_lead := 0.0;
    g_params.fuzzy_keep := 4.0;
    g_params.typo_keep := 0.0;
    g_params.fuzzy_floor := 2.0;
    g_params.phrase_readings := 3;
    g_params.phrase_cost := 4.0;
    g_params.char_cost := 2.0;
    g_params.word_cost := 2.0;
    for item in GetEnvironmentVariable('CASSOTIS_RESPELL').Split([',', ';', ' ']) do
    begin
        at := Pos('=', item);
        if at <= 1 then Continue;
        name := LowerCase(Trim(Copy(item, 1, at - 1)));
        value := Trim(Copy(item, at + 1, MaxInt));
        if name = 'fuzzy_count' then g_params.fuzzy_count := StrToIntDef(value, g_params.fuzzy_count)
        else if name = 'typo_count' then g_params.typo_count := StrToIntDef(value, g_params.typo_count)
        else if name = 'typo_window' then g_params.typo_window := StrToIntDef(value, g_params.typo_window)
        else if name = 'fuzzy_lead' then
            g_params.fuzzy_lead := StrToFloatDef(value, g_params.fuzzy_lead, TFormatSettings.Invariant)
        else if name = 'typo_lead' then
            g_params.typo_lead := StrToFloatDef(value, g_params.typo_lead, TFormatSettings.Invariant)
        else if name = 'phrase_readings' then
            g_params.phrase_readings := StrToIntDef(value, g_params.phrase_readings)
        else if name = 'word_cost' then
            g_params.word_cost := StrToFloatDef(value, g_params.word_cost, TFormatSettings.Invariant)
        else if name = 'char_cost' then
            g_params.char_cost := StrToFloatDef(value, g_params.char_cost, TFormatSettings.Invariant)
        else if name = 'phrase_cost' then
            g_params.phrase_cost := StrToFloatDef(value, g_params.phrase_cost, TFormatSettings.Invariant)
        else if name = 'fuzzy_keep' then
            g_params.fuzzy_keep := StrToFloatDef(value, g_params.fuzzy_keep, TFormatSettings.Invariant)
        else if name = 'typo_keep' then
            g_params.typo_keep := StrToFloatDef(value, g_params.typo_keep, TFormatSettings.Invariant)
        else if name = 'fuzzy_floor' then
            g_params.fuzzy_floor := StrToFloatDef(value, g_params.fuzzy_floor, TFormatSettings.Invariant);
    end;
end;

type
    TncRespellState = record
        score: Double;
        changes: Integer;
        syllables: TArray<string>;
        text: string;
    end;

    TncSyllableOption = record
        text: string;
        cost: Integer;
    end;

function reads_at(const letters: string; const start, size: Integer): Boolean;
var
    part: string;
begin
    part := Copy(letters, start + 1, size);
    Result := nc_is_canonical_pinyin_syllable(part) or
        ((part = 'r') and (start > 0));
end;

function nc_letters_read_up_to(const letters: string): Integer;
var
    ok: TArray<Boolean>;
    finish, start: Integer;
begin
    SetLength(ok, Length(letters) + 1);
    ok[0] := True;
    Result := 0;
    for finish := 1 to Length(letters) do
    begin
        for start := Max(0, finish - 6) to finish - 1 do
            if ok[start] and reads_at(letters, start, finish - start) then
            begin
                ok[finish] := True;
                Break;
            end;
        if ok[finish] then Result := finish;
    end;
end;

function nc_letters_read_while_typing(const letters: string): Boolean;
var
    ok: TArray<Boolean>;
    finish, start: Integer;
begin
    Result := False;
    if letters = '' then Exit;
    SetLength(ok, Length(letters) + 1);
    ok[0] := True;
    for finish := 1 to Length(letters) do
        for start := Max(0, finish - 6) to finish - 1 do
            if ok[start] and reads_at(letters, start, finish - start) then
            begin
                ok[finish] := True;
                Break;
            end;
    if ok[Length(letters)] then Exit(True);
    for start := Max(0, Length(letters) - 5) to Length(letters) - 1 do
        if ok[start] and nc_canonical_pinyin_syllable_begins_with(
            Copy(letters, start + 1, MaxInt)) then
            Exit(True);
end;

function nc_letters_read_as_syllables(const letters: string): Boolean;
begin
    Result := (letters <> '') and (nc_letters_read_up_to(letters) = Length(letters));
end;

function nc_single_edit_corrections(const letters: string;
    const window: Integer): TArray<string>;
const
    c_letters = 'abcdefghijklmnopqrstuvwxyz';
var
    seen: TDictionary<string, Boolean>;
    stop, low_index, high_index, index, k: Integer;
    list: TList<string>;

    procedure consider(const value: string);
    begin
        if (value = '') or (value = letters) or seen.ContainsKey(value) then Exit;
        seen.Add(value, True);
        if nc_letters_read_as_syllables(value) then list.Add(value);
    end;
begin
    Result := nil;
    stop := nc_letters_read_up_to(letters);
    if (letters = '') or (stop >= Length(letters)) then Exit;
    low_index := Max(0, stop - window);
    high_index := Min(Length(letters) - 1, stop + 1);
    seen := TDictionary<string, Boolean>.Create;
    list := TList<string>.Create;
    try
        for index := low_index to high_index do
        begin
            // index is 0-based: the letter letters[index + 1]
            consider(Copy(letters, 1, index) + Copy(letters, index + 2, MaxInt));
            if index + 1 < Length(letters) then
                consider(Copy(letters, 1, index) + letters[index + 2] + letters[index + 1] +
                    Copy(letters, index + 3, MaxInt));
            for k := 1 to Length(c_letters) do
            begin
                consider(Copy(letters, 1, index) + c_letters[k] + Copy(letters, index + 2, MaxInt));
                consider(Copy(letters, 1, index) + c_letters[k] + Copy(letters, index + 1, MaxInt));
            end;
        end;
        for k := 1 to Length(c_letters) do
            consider(letters + c_letters[k]);
        Result := list.ToArray;
    finally
        list.Free;
        seen.Free;
    end;
end;

function nc_respelled_letters_typed(const typed, respelled: string;
    const respelled_letters: Integer): Integer;
var
    swapped: Boolean;
begin
    Result := nc_respelled_letters_typed(typed, respelled, respelled_letters, swapped);
    if swapped then Result := -1;
end;

function nc_respelled_letters_typed(const typed, respelled: string;
    const respelled_letters: Integer; out boundary_swapped: Boolean): Integer;
var
    t, r: string;
    cost: array of array of Integer;
    i, j, n, m, best: Integer;
    ch: Char;
begin
    Result := -1;
    boundary_swapped := False;
    t := '';
    for ch in LowerCase(typed) do
        if ch <> '''' then t := t + ch;
    r := '';
    for ch in LowerCase(respelled) do
        if ch <> '''' then r := r + ch;
    n := Length(t);
    m := Length(r);
    if (respelled_letters <= 0) or (respelled_letters >= m) or (n = 0) then Exit;
    // cost[i][j]: the fewest edits from the first i typed letters to the
    // first j respelled ones.
    SetLength(cost, n + 1, m + 1);
    for i := 0 to n do cost[i][0] := i;
    for j := 0 to m do cost[0][j] := j;
    for i := 1 to n do
        for j := 1 to m do
        begin
            best := cost[i - 1][j - 1] + Ord(t[i] <> r[j]);
            best := Min(best, cost[i - 1][j] + 1);
            best := Min(best, cost[i][j - 1] + 1);
            if (i > 1) and (j > 1) and (t[i] = r[j - 1]) and (t[i - 1] = r[j]) then
                best := Min(best, cost[i - 2][j - 2] + 1);
            cost[i][j] := best;
        end;
    // Back along one alignment of the fewest edits, keeping and replacing
    // letters first, until the respelling's place is reached.
    i := n;
    j := m;
    while j > respelled_letters do
    begin
        if (i > 0) and (cost[i][j] = cost[i - 1][j - 1] + Ord(t[i] <> r[j])) then
        begin
            Dec(i);
            Dec(j);
        end
        else if (i > 1) and (j > 1) and (t[i] = r[j - 1]) and (t[i - 1] = r[j]) and
            (cost[i][j] = cost[i - 2][j - 2] + 1) then
        begin
            if j - 2 < respelled_letters then
            begin
                // The pair lies across the place: the prefix ends with the
                // second key typed, the rest begins with the first.
                boundary_swapped := True;
                Exit(i);
            end;
            Dec(i, 2);
            Dec(j, 2);
        end
        else if cost[i][j] = cost[i][j - 1] + 1 then
            Dec(j)
        else
            Dec(i);
    end;
    // Typed letters the respelling left out just before the place go with the
    // rest of the keys, where the alignment has nothing else to do there.
    while (i > 0) and (j > 0) and (cost[i][j] = cost[i - 1][j] + 1) and
        (cost[i][j] <> cost[i - 1][j - 1] + Ord(t[i] <> r[j])) and
        (cost[i][j] <> cost[i][j - 1] + 1) do
        Dec(i);
    if (i <= 0) or (i >= n) then Exit;
    Result := i;
end;

function syllable_options(const syllable: string;
    const rules: TncFuzzyPinyinRules): TArray<TncSyllableOption>;
var
    variants: TncFuzzyPinyinSyllableVariants;
    variant: TncFuzzyPinyinSyllableVariant;
    option: TncSyllableOption;
begin
    option.text := syllable;
    option.cost := 0;
    Result := [option];
    if rules = [] then Exit;
    variants := nc_build_fuzzy_syllable_variants(syllable, rules, False);
    for variant in variants do
    begin
        if (variant.text = '') or (variant.text = syllable) or
            not nc_is_canonical_pinyin_syllable(variant.text) then
            Continue;
        option.text := variant.text;
        option.cost := Max(1, variant.cost);
        Result := Result + [option];
    end;
end;

function nc_best_respellings(const syllables: TArray<string>;
    const rules: TncFuzzyPinyinRules; const lookup: TncRespellWordLookup;
    const count: Integer): TncRespellings;
type
    TncCombo = record
        key: string;
        parts: TArray<string>;
        cost: Integer;
    end;
var
    beams: TArray<TList<TncRespellState>>;
    options: TArray<TArray<TncSyllableOption>>;
    comparer: IComparer<TncRespellState>;
    combos, next_combos: TArray<TncCombo>;
    combo, grown: TncCombo;
    state, next_state: TncRespellState;
    option: TncSyllableOption;
    n, position, size, k, limit, weight: Integer;
    text, joined: string;
    seen: TDictionary<string, Boolean>;
    found_typed: Boolean;
    typed: TncRespellings;
    list: TList<TncRespelling>;
    item: TncRespelling;

    function respelling_of(const value: TncRespellState): TncRespelling;
    begin
        Result.syllables := value.syllables;
        Result.text := value.text;
        Result.score := value.score;
        Result.changes := value.changes;
    end;
begin
    Result := nil;
    n := Length(syllables);
    if (n = 0) or (count <= 0) or not Assigned(lookup) then Exit;
    limit := 4 * count;
    SetLength(options, n);
    for position := 0 to n - 1 do
        options[position] := syllable_options(syllables[position], rules);
    comparer := TComparer<TncRespellState>.Construct(
        function(const left, right: TncRespellState): Integer
        begin
            Result := CompareValue(right.score, left.score);
        end);
    SetLength(beams, n + 1);
    for position := 0 to n do
        beams[position] := TList<TncRespellState>.Create;
    seen := TDictionary<string, Boolean>.Create;
    list := TList<TncRespelling>.Create;
    try
        state := Default(TncRespellState);
        beams[0].Add(state);
        for position := 0 to n - 1 do
        begin
            if beams[position].Count = 0 then Continue;
            beams[position].Sort(comparer);
            if beams[position].Count > limit then
                beams[position].Count := limit;
            for size := 1 to Min(c_respell_max_span, n - position) do
            begin
                combo := Default(TncCombo);
                combos := [combo];
                for k := position to position + size - 1 do
                begin
                    next_combos := nil;
                    for combo in combos do
                        for option in options[k] do
                        begin
                            if combo.cost + option.cost > c_respell_span_changes then Continue;
                            grown.key := combo.key + option.text;
                            grown.parts := combo.parts + [option.text];
                            grown.cost := combo.cost + option.cost;
                            next_combos := next_combos + [grown];
                        end;
                    combos := next_combos;
                end;
                for combo in combos do
                begin
                    if not lookup(combo.key, size, text, weight) then Continue;
                    for state in beams[position] do
                    begin
                        next_state.score := state.score - c_respell_edge_cost +
                            c_respell_weight_scale * Min(weight, c_respell_weight_cap) / 1000 -
                            c_respell_change_cost * combo.cost;
                        next_state.changes := state.changes + combo.cost;
                        next_state.syllables := state.syllables + combo.parts;
                        next_state.text := state.text + text;
                        beams[position + size].Add(next_state);
                    end;
                end;
            end;
        end;
        beams[n].Sort(comparer);
        found_typed := False;
        for state in beams[n] do
        begin
            joined := String.Join('''', state.syllables);
            if seen.ContainsKey(joined) then Continue;
            seen.Add(joined, True);
            if state.changes = 0 then found_typed := True;
            if list.Count < count then
                list.Add(respelling_of(state))
            else if state.changes = 0 then
            begin
                list.Add(respelling_of(state));
                Break;
            end;
            if (list.Count >= count) and found_typed then Break;
        end;
        if (not found_typed) and (rules <> []) then
        begin
            typed := nc_best_respellings(syllables, [], lookup, 1);
            for item in typed do list.Add(item);
        end;
        Result := list.ToArray;
    finally
        list.Free;
        seen.Free;
        for position := 0 to n do
            beams[position].Free;
    end;
end;

initialization
    load_params;

end.
