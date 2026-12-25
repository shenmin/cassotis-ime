unit nc_dictionary_intf;

interface

uses
    System.SysUtils,
    nc_types,
    nc_user_word_import;

type
    TncDictionaryProvider = class
    public
        function lookup(const pinyin: string; out results: TncCandidateList): Boolean; virtual; abstract;
        function lookup_exact_full_pinyin(const pinyin: string;
            out results: TncCandidateList): Boolean; virtual;
        function lookup_isolated_exact_component(const pinyin: string;
            out results: TncCandidateList): Boolean; virtual;
        function lookup_full_pinyin_prefix(const pinyin_prefix: string;
            out results: TncCandidateList): Boolean; virtual;
        { Words whose syllables match a mixed full/abbreviated input exactly,
          e.g. "xiannrou" (xian + n + rou), user words first, then by weight. }
        function lookup_mixed_abbreviation_words(const pinyin: string;
            out results: TncCandidateList): Boolean; virtual;
        function lookup_candidate_prefix_completions(const pinyin_prefix: string;
            out results: TncOneKeyCompletionList): Boolean; virtual;
        { Base words whose leading syllables are exactly the given complete
          syllables and that continue with at least one more, up to
          max_syllables in all; highest weight first, at most limit. Completes
          the word cut by the end of a long input. }
        function lookup_word_completions(const syllables: TArray<string>;
            const max_syllables, limit: Integer;
            out results: TncOneKeyCompletionList): Boolean; virtual;
        { The characters that most often follow tail in the character n-gram
          table, best first, at most limit. }
        function lookup_next_characters(const tail: string; const limit: Integer;
            out characters: TArray<string>): Boolean; virtual;
        { The heaviest base words of min_length..max_length characters that
          start with prefix (the prefix alone when min_length is 1), with
          their pinyin, at most limit. }
        function lookup_words_starting_with(const prefix: string;
            const min_length, max_length, limit: Integer;
            out results: TncOneKeyCompletionList): Boolean; virtual;
        function lookup_one_key_completions(const pinyin_prefix: string;
            out results: TncOneKeyCompletionList): Boolean; virtual;
        { More words the typed prefix can complete to, beside the bounded pool
          of lookup_one_key_completions and never repeating it. They take part
          in the language-model rerank only, not in the immediate choice. }
        function lookup_one_key_completion_extras(const pinyin_prefix: string;
            out results: TncOneKeyCompletionList): Boolean; virtual;
        { The pool of lookup_one_key_completions as if the offline index held
          no row of the prefix, and without the dictionary words of
          weak_weight or less that the user never accepted. The engine asks
          for it where that index holds only such words and its choice shows
          nothing (TncEngine.refresh_one_key_completion). }
        function lookup_one_key_completions_past_weak_index(
            const pinyin_prefix: string; const weak_weight: Integer;
            out results: TncOneKeyCompletionList): Boolean; virtual;
        { The rerank's extras beside that pool, without the same words. }
        function lookup_one_key_completion_extras_past_weak_index(
            const pinyin_prefix: string; const weak_weight: Integer;
            out results: TncOneKeyCompletionList): Boolean; virtual;
        function lookup_long_one_key_completions(const anchor_path: string;
            out results: TncLongOneKeyCompletionList): Boolean; virtual;
        function lookup_long_one_key_completions_by_text(
            const anchor_text: string;
            out results: TncLongOneKeyCompletionList): Boolean; virtual;
        function lookup_one_key_completion_competition(
            const pinyin_prefix: string; const left_context: string;
            out results: TncOneKeyCompletionCompetitionEvidenceList): Boolean; virtual;
        function lookup_one_key_completion_pair_audit(
            const pinyin_prefix, left_context: string;
            const baseline_full_pinyin, baseline_text: string;
            const challenger_full_pinyin, challenger_text: string;
            out audit: TncOneKeyCompletionPairAudit): Boolean; virtual;
        { The base dictionary's own choice among the exact words of a short
          query when no context, user word or earlier choice decides: with
          baseline_text first, promoted_text goes above it. lead is the
          margin of that choice; candidates names the words and weights it
          was made among (word:weight|word:weight...), and the choice holds
          only for those. }
        function lookup_short_promotion(const pinyin, baseline_text: string;
            out promoted_text, candidates: string; out lead: Integer): Boolean; virtual;
        function resolve_exact_text_prefix(const text: string;
            const max_segments, max_units: Integer;
            out resolved: TncExactTextPath): Boolean; virtual;
        procedure record_one_key_completion_accept(const typed_prefix: string;
            const full_pinyin: string; const text: string); virtual;
        procedure record_one_key_completion_reject(const typed_prefix: string;
            const full_pinyin: string; const text: string); virtual;
        procedure record_long_one_key_completion_accept(
            const anchor_path, suffix_text: string); virtual;
        procedure record_long_one_key_completion_reject(
            const anchor_path, suffix_text: string); virtual;
        function lookup_fuzzy_full_pinyin(const pinyin: string;
            out results: TncCandidateList): Boolean; virtual;
        function lookup_fuzzy_full_pinyin_bounded(const pinyin: string;
            out results: TncCandidateList; const max_cost: Integer;
            const max_variants: Integer;
            const max_syllables: Integer;
            const max_candidates_per_variant: Integer = 0): Boolean; virtual;
        function lookup_literal_user_words(const query: string;
            out results: TncCandidateList): Boolean; virtual;
        function resolve_literal_user_word_pinyin(const query: string;
            const text: string; out full_pinyin: string): Boolean; virtual;
        function record_literal_user_word(const full_pinyin: string;
            const text: string): Boolean; virtual;
        function single_char_matches_pinyin(const pinyin: string; const text_unit: string): Boolean; virtual;
        { The syllables a single character reads (single_char_matches_pinyin
          for every canonical syllable unless a provider knows them). }
        function get_single_char_readings(const text_unit: string): TArray<string>; virtual;
        { The single characters stored under exactly this key, heaviest first:
          the readings of keys the parser takes for initials (ng: 嗯). }
        function lookup_key_single_chars(const pinyin: string;
            out results: TncCandidateList): Boolean; virtual;
        { The characters whose reading begins with the letters of a syllable
          still being typed, heaviest first, at most limit, each with that
          reading (one entry of syllables a character). }
        function lookup_syllable_prefix_chars(const letters: string; const limit: Integer;
            out chars, syllables: TArray<string>): Boolean; virtual;
        { What the user typed before (nc_typed_memory): a run of typed text
          to learn from (its characters from new_from on are new), and what
          follows the end of a text there; with allowed_first, beginning with
          one of those characters. Nothing without a user dictionary. }
        procedure learn_typed_run(const run: string; const new_from: Integer); virtual;
        function lookup_typed_continuation(const typed, allowed_first: string;
            out suffix: string; out anchor_chars, support, total: Integer): Boolean; virtual;
        procedure begin_learning_batch; virtual;
        procedure commit_learning_batch; virtual;
        procedure rollback_learning_batch; virtual;
        { The lookups between begin_read_batch and end_read_batch read the base
          dictionary in one read transaction (nested calls count): an
          autocommit statement locks and unlocks the file every time, about ten
          microseconds of system calls a query. }
        procedure begin_read_batch; virtual;
        procedure end_read_batch; virtual;
        procedure set_debug_mode(const enabled: Boolean); virtual;
        procedure set_fuzzy_pinyin_config(const enabled: Boolean;
            const rules: TncFuzzyPinyinRules); virtual;
        procedure record_fuzzy_choice(const pinyin: string;
            const text: string); virtual;
        procedure record_commit(const pinyin: string; const text: string;
            const explicit_choice: Boolean = False); virtual;
        procedure record_selected_short_phrase(const pinyin, text: string); virtual;
        { The raw letters the user committed for an input (English in Chinese
          mode). Kept as the latest choice of that input only: no user word,
          no heat. A Chinese choice for the same input replaces it. }
        procedure record_raw_input_choice(const input_key, text: string); virtual;
        function get_raw_input_choice(const input_key: string): string; virtual;
        procedure record_context_pair(const left_text: string; const committed_text: string); virtual;
        procedure record_context_trigram(const prev_prev_text: string; const prev_text: string;
            const committed_text: string); virtual;
        procedure record_context_query_choice(const context_suffix: string;
            const query_key: string; const candidate_text: string); virtual;
        procedure record_query_segment_path(const query_key: string; const encoded_path: string); virtual;
        procedure record_query_segment_path_penalty(const query_key: string; const encoded_path: string); virtual;
        procedure record_candidate_penalty(const pinyin: string; const text: string); virtual;
        function get_context_bonus(const left_text: string; const candidate_text: string): Integer; virtual;
        function get_context_trigram_bonus(const prev_prev_text: string; const prev_text: string;
            const candidate_text: string): Integer; virtual;
        function get_context_query_choice_bonus(const context_suffix: string;
            const query_key: string; const candidate_text: string): Integer; virtual;
        function get_query_choice_bonus(const query_key: string; const candidate_text: string): Integer; virtual;
        function get_query_latest_choice_text(const query_key: string): string; virtual;
        // The latest choice of the key, its last two choices at most two hours
        // apart and the last one at most two hours ago.
        function is_recent_repeated_query_choice(const query_key: string;
            const candidate_text: string): Boolean; virtual;
        function get_query_segment_path_bonus(const query_key: string; const encoded_path: string): Integer; virtual;
        function get_long_query_segment_path_bonus(const query_key: string;
            const encoded_path: string): Integer; virtual;
        function get_lm_transition_bonus(const query_key: string; const encoded_path: string): Integer; virtual;
        function get_exact_pair_path_evidence(const query_key: string;
            out results: TncPairPathEvidenceList): Boolean; virtual;
        function get_char_lm_text_scores(const texts: TArray<string>;
            out scores: TArray<Integer>): Boolean; virtual;
        function get_char_lm_suffix_scores(const texts: TArray<string>;
            out scores: TArray<Integer>): Boolean; virtual;
        // Direct model entries only. Missing entries are Low(Integer), never
        // backoff estimates; callers must not mistake them for observations.
        function get_char_lm_attested_scores(const ngrams: TArray<string>;
            out scores: TArray<Integer>): Boolean; virtual;
        function get_char_lm_parameters(const ngrams: TArray<string>;
            out scores, backoffs: TArray<Integer>;
            const reverse_model: Boolean = False): Boolean; virtual;
        function get_char_reverse_lm_suffix_scores(const texts: TArray<string>;
            out scores: TArray<Integer>): Boolean; virtual;
        function get_char_lm_cached_span_scores(const texts: TArray<string>;
            out scores: TArray<Integer>): Boolean; virtual;
        function get_char_lm_continuation_scores(const left_context: string;
            const texts: TArray<string>; out scores: TArray<Integer>): Boolean; virtual;
        function get_char_lm_short_context_scores(const left_context: string;
            const texts: TArray<string>; out scores: TArray<Integer>): Boolean; virtual;
        function get_query_segment_path_penalty(const query_key: string; const encoded_path: string): Integer; virtual;
        function get_compound_tail_support(const tail_text: string): Integer; virtual;
        function get_base_text_prefix_bonus(const prefix_text: string): Integer; virtual;
        function is_base_entry(const pinyin: string; const text: string): Boolean; virtual;
        function is_user_entry(const pinyin: string; const text: string): Boolean; virtual;
        function is_literal_user_entry(const query: string;
            const text: string): Boolean; virtual;
        function is_low_evidence_admin_place_alias_user_entry(const pinyin: string;
            const text: string; const latest_choice_text: string = '';
            const user_weight: Integer = -1; const commit_count: Integer = -1): Boolean; virtual;
        function should_suppress_exact_query_learning(const pinyin: string; const text: string): Boolean; virtual;
        procedure remove_user_entry(const pinyin: string; const text: string); virtual;
        function clear_user_dictionary: Boolean; virtual;
        { How often the general text holds a word as a word, as
          100 * log10(1 + occurrences) (dict_base_word_frequency); 0 for a
          word it lacks or a dictionary without the table. }
        function get_word_frequency_score(const text: string): Integer; virtual;
        { The same for everyday conversation (LCCC,
          dict_base_conversation_frequency). }
        function get_conversation_frequency_score(const text: string): Integer; virtual;
        { How often the general text holds a single character alone, outside
          the words counted, on the scale of the word frequencies (at least
          300, about a thousand occurrences, for the rarer characters alike);
          -1 for a text of more than one character or where nothing tells. }
        function get_char_alone_score(const text: string): Integer; virtual;
        { Whether a word that crosses the end of the text's first Length(typed)
          characters, which read the typed syllables, reads one of them
          otherwise, where the typed syllable is a reading of the character
          but not its heaviest, and no word that reads it as typed is as
          frequent: such a continuation rereads what was typed (就得到了 for
          "jiudei", 得到 reads dedao). False where nothing tells. }
        function text_rereads_typed_syllables(const text: string;
            const typed: TArray<string>): Boolean; virtual;
        { Whether a phrase put together from the typed syllables, a character
          a syllable, holds a common word that reads none of them as typed and
          is more frequent than every word in it that does: the text says
          something else than the keys (先着地 for "xianzhede" reads 着地
          zhaodi). parts: the words the text was cut into, whose dictionary
          entries read their syllables (nil: none known). False where nothing
          tells. }
        function text_misreads_typed_syllables(const text: string;
            const typed: TArray<string>; const parts: TArray<Integer>): Boolean; virtual;
        { Whether a text writes a name (or a term) of the character LM's
          training novels as such: a pair of characters of the novels that the
          dictionary holds in no word of the text, and whose characters do not
          both belong to other words of it (裴之嘛, where 配置嘛 was meant).
          False where nothing tells. }
        function text_writes_fiction_name(const text: string): Boolean; virtual;
        { A text's readings in the base dictionary with the heaviest weight of
          each, the heaviest first; False where the provider does not know
          them. }
        function get_reading_weights(const text: string; out readings: TArray<string>;
            out weights: TArray<Integer>): Boolean; virtual;
        { Records each word as the user's own choice, as often as its count says
          (a word's learning bonus grows with the log of its commits); imported
          is the number of words the user dictionary took. }
        function import_user_choices(const entries: TncUserWordImportEntries;
            out imported: Integer): Boolean; virtual;
        { The words the user dictionary has learned, with how often each was
          chosen, as import_user_choices takes them back: words of two
          characters or more under full pinyin, in the script of the active
          variant, the most frequent first. }
        function export_user_choices(out entries: TncUserWordImportEntries): Boolean; virtual;
        { Forgets each word under its pinyin: its user entry, its choices and
          the latest choice of its input, with no penalty (the word keeps the
          dictionary's place). removed is the number of words found. }
        function forget_user_choices(const entries: TncUserWordImportEntries;
            out removed: Integer): Boolean; virtual;
        function get_candidate_penalty(const pinyin: string; const text: string): Integer; virtual;
    end;

function nc_get_char_lm_span_scores(const dictionary: TncDictionaryProvider;
    const texts: TArray<string>; out scores: TArray<Integer>): Boolean;

implementation

uses
    nc_pinyin_parser;

function nc_get_char_lm_span_scores(const dictionary: TncDictionaryProvider;
    const texts: TArray<string>; out scores: TArray<Integer>): Boolean;
var text: string;
begin
    Result := False;
    scores := nil;
    if (dictionary = nil) or (Length(texts) = 0) then Exit;
    if dictionary.get_char_lm_cached_span_scores(texts, scores) and
        (Length(scores) = Length(texts)) then Exit(True);
    // Final local comparisons must not depend on earlier queries warming the
    // FIFO cache. Load only their bounded windows, with identical BOS/EOS policy.
    if Length(texts) > 64 then Exit;
    for text in texts do if Length(text) > 40 then Exit;
    Result := dictionary.get_char_lm_continuation_scores('', texts, scores) and
        (Length(scores) = Length(texts));
end;

function TncDictionaryProvider.lookup_exact_full_pinyin(const pinyin: string;
    out results: TncCandidateList): Boolean;
begin
    Result := lookup(pinyin, results);
end;

function TncDictionaryProvider.lookup_isolated_exact_component(
    const pinyin: string; out results: TncCandidateList): Boolean;
begin
    Result := lookup_exact_full_pinyin(pinyin, results);
end;

function TncDictionaryProvider.lookup_full_pinyin_prefix(const pinyin_prefix: string;
    out results: TncCandidateList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_mixed_abbreviation_words(const pinyin: string;
    out results: TncCandidateList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_one_key_completions(
    const pinyin_prefix: string;
    out results: TncOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_one_key_completion_extras(
    const pinyin_prefix: string;
    out results: TncOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_one_key_completions_past_weak_index(
    const pinyin_prefix: string; const weak_weight: Integer;
    out results: TncOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_one_key_completion_extras_past_weak_index(
    const pinyin_prefix: string; const weak_weight: Integer;
    out results: TncOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_word_completions(const syllables: TArray<string>;
    const max_syllables, limit: Integer; out results: TncOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_next_characters(const tail: string;
    const limit: Integer; out characters: TArray<string>): Boolean;
begin
    SetLength(characters, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_words_starting_with(const prefix: string;
    const min_length, max_length, limit: Integer;
    out results: TncOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_candidate_prefix_completions(
    const pinyin_prefix: string; out results: TncOneKeyCompletionList): Boolean;
var
    prefixes: TncCandidateList;
    evidence: TncOneKeyCompletionList;
    idx, evidence_idx: Integer;
begin
    SetLength(results, 0);
    if not lookup_full_pinyin_prefix(pinyin_prefix, prefixes) then Exit(False);
    lookup_one_key_completions(pinyin_prefix, evidence);
    SetLength(results, Length(prefixes));
    for idx := 0 to High(prefixes) do
    begin
        if Trim(prefixes[idx].comment) <> '' then Continue;
        for evidence_idx := 0 to High(evidence) do
            if (evidence[evidence_idx].source = okcs_base_exact) and
                SameText(evidence[evidence_idx].text, prefixes[idx].text) then
            begin
                results[idx] := evidence[evidence_idx];
                Break;
            end;
        results[idx].text := prefixes[idx].text;
        results[idx].weight := prefixes[idx].score;
        if prefixes[idx].has_dict_weight then
            results[idx].weight := prefixes[idx].dict_weight;
        results[idx].source := okcs_base_exact;
        if prefixes[idx].source = cs_user then
            results[idx].source := okcs_user_exact;
    end;
    Result := Length(results) > 0;
end;

function TncDictionaryProvider.lookup_long_one_key_completions(
    const anchor_path: string;
    out results: TncLongOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_long_one_key_completions_by_text(
    const anchor_text: string;
    out results: TncLongOneKeyCompletionList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_one_key_completion_competition(
    const pinyin_prefix: string; const left_context: string;
    out results: TncOneKeyCompletionCompetitionEvidenceList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_one_key_completion_pair_audit(
    const pinyin_prefix, left_context: string;
    const baseline_full_pinyin, baseline_text: string;
    const challenger_full_pinyin, challenger_text: string;
    out audit: TncOneKeyCompletionPairAudit): Boolean;
begin
    audit := Default(TncOneKeyCompletionPairAudit);
    Result := False;
end;

function TncDictionaryProvider.lookup_short_promotion(const pinyin,
    baseline_text: string; out promoted_text, candidates: string;
    out lead: Integer): Boolean;
begin
    promoted_text := '';
    candidates := '';
    lead := 0;
    Result := False;
end;

function TncDictionaryProvider.resolve_exact_text_prefix(
    const text: string; const max_segments, max_units: Integer;
    out resolved: TncExactTextPath): Boolean;
begin
    resolved := Default(TncExactTextPath);
    Result := False;
end;

procedure TncDictionaryProvider.record_one_key_completion_accept(
    const typed_prefix: string; const full_pinyin: string; const text: string);
begin
end;

procedure TncDictionaryProvider.record_one_key_completion_reject(
    const typed_prefix: string; const full_pinyin: string; const text: string);
begin
end;

procedure TncDictionaryProvider.record_long_one_key_completion_accept(
    const anchor_path, suffix_text: string);
begin
end;

procedure TncDictionaryProvider.record_long_one_key_completion_reject(
    const anchor_path, suffix_text: string);
begin
end;

function TncDictionaryProvider.lookup_fuzzy_full_pinyin(const pinyin: string;
    out results: TncCandidateList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_fuzzy_full_pinyin_bounded(
    const pinyin: string; out results: TncCandidateList;
    const max_cost: Integer; const max_variants: Integer;
    const max_syllables: Integer;
    const max_candidates_per_variant: Integer): Boolean;
begin
    Result := lookup_fuzzy_full_pinyin(pinyin, results);
end;

function TncDictionaryProvider.lookup_literal_user_words(const query: string;
    out results: TncCandidateList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.resolve_literal_user_word_pinyin(
    const query: string; const text: string; out full_pinyin: string): Boolean;
begin
    full_pinyin := '';
    Result := False;
end;

function TncDictionaryProvider.record_literal_user_word(
    const full_pinyin: string; const text: string): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.single_char_matches_pinyin(const pinyin: string;
    const text_unit: string): Boolean;
var
    results: TncCandidateList;
    idx: Integer;
    candidate_text: string;
begin
    Result := False;
    if (Trim(pinyin) = '') or (Trim(text_unit) = '') or (Length(Trim(text_unit)) <> 1) then
    begin
        Exit;
    end;

    if not lookup(pinyin, results) then
    begin
        Exit;
    end;

    for idx := 0 to High(results) do
    begin
        candidate_text := Trim(results[idx].text);
        if (candidate_text <> '') and (Length(candidate_text) = 1) and
            SameText(candidate_text, Trim(text_unit)) then
        begin
            Exit(True);
        end;
    end;
end;

function TncDictionaryProvider.get_single_char_readings(const text_unit: string): TArray<string>;
var
    syllable: string;
begin
    Result := nil;
    for syllable in nc_canonical_pinyin_syllables_starting_with('') do
        if single_char_matches_pinyin(syllable, text_unit) then
            Result := Result + [syllable];
end;

function TncDictionaryProvider.lookup_key_single_chars(const pinyin: string;
    out results: TncCandidateList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.lookup_syllable_prefix_chars(const letters: string;
    const limit: Integer; out chars, syllables: TArray<string>): Boolean;
begin
    SetLength(chars, 0);
    SetLength(syllables, 0);
    Result := False;
end;

procedure TncDictionaryProvider.learn_typed_run(const run: string; const new_from: Integer);
begin
end;

function TncDictionaryProvider.lookup_typed_continuation(const typed, allowed_first: string;
    out suffix: string; out anchor_chars, support, total: Integer): Boolean;
begin
    suffix := '';
    anchor_chars := 0;
    support := 0;
    total := 0;
    Result := False;
end;

procedure TncDictionaryProvider.begin_learning_batch;
begin
end;

procedure TncDictionaryProvider.begin_read_batch;
begin
end;

procedure TncDictionaryProvider.end_read_batch;
begin
end;

procedure TncDictionaryProvider.commit_learning_batch;
begin
end;

procedure TncDictionaryProvider.rollback_learning_batch;
begin
end;

procedure TncDictionaryProvider.set_debug_mode(const enabled: Boolean);
begin
end;

procedure TncDictionaryProvider.set_fuzzy_pinyin_config(
    const enabled: Boolean; const rules: TncFuzzyPinyinRules);
begin
end;

procedure TncDictionaryProvider.record_fuzzy_choice(const pinyin: string;
    const text: string);
begin
end;

procedure TncDictionaryProvider.record_commit(const pinyin: string; const text: string;
    const explicit_choice: Boolean = False);
begin
end;

procedure TncDictionaryProvider.record_selected_short_phrase(const pinyin, text: string);
begin
    record_commit(pinyin, text, True);
end;

procedure TncDictionaryProvider.record_context_pair(const left_text: string; const committed_text: string);
begin
end;

procedure TncDictionaryProvider.record_context_trigram(const prev_prev_text: string; const prev_text: string;
    const committed_text: string);
begin
end;

procedure TncDictionaryProvider.record_context_query_choice(
    const context_suffix: string; const query_key: string;
    const candidate_text: string);
begin
end;

procedure TncDictionaryProvider.record_query_segment_path(const query_key: string; const encoded_path: string);
begin
end;

procedure TncDictionaryProvider.record_query_segment_path_penalty(const query_key: string;
    const encoded_path: string);
begin
end;

procedure TncDictionaryProvider.record_candidate_penalty(const pinyin: string; const text: string);
begin
end;

function TncDictionaryProvider.get_context_bonus(const left_text: string; const candidate_text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_context_trigram_bonus(const prev_prev_text: string; const prev_text: string;
    const candidate_text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_context_query_choice_bonus(
    const context_suffix: string; const query_key: string;
    const candidate_text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_query_choice_bonus(const query_key: string;
    const candidate_text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_query_latest_choice_text(const query_key: string): string;
begin
    Result := '';
end;

function TncDictionaryProvider.is_recent_repeated_query_choice(const query_key: string;
    const candidate_text: string): Boolean;
begin
    Result := False;
end;

procedure TncDictionaryProvider.record_raw_input_choice(const input_key, text: string);
begin
end;

function TncDictionaryProvider.get_raw_input_choice(const input_key: string): string;
begin
    Result := '';
end;

function TncDictionaryProvider.get_query_segment_path_bonus(const query_key: string;
    const encoded_path: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_long_query_segment_path_bonus(
    const query_key: string; const encoded_path: string): Integer;
begin
    Result := get_query_segment_path_bonus(query_key, encoded_path);
end;

function TncDictionaryProvider.get_lm_transition_bonus(const query_key: string;
    const encoded_path: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_exact_pair_path_evidence(
    const query_key: string; out results: TncPairPathEvidenceList): Boolean;
begin
    SetLength(results, 0);
    Result := False;
end;

function TncDictionaryProvider.get_char_lm_text_scores(const texts: TArray<string>;
    out scores: TArray<Integer>): Boolean;
begin
    SetLength(scores, 0);
    Result := False;
end;

function TncDictionaryProvider.get_char_lm_suffix_scores(const texts: TArray<string>;
    out scores: TArray<Integer>): Boolean;
begin
    { Test and alternate providers can keep implementing the sentence scorer.
      SQLite overrides this to omit the false sentence-start context. }
    Result := get_char_lm_text_scores(texts, scores);
end;

function TncDictionaryProvider.get_char_lm_parameters(const ngrams: TArray<string>;
    out scores, backoffs: TArray<Integer>;
    const reverse_model: Boolean): Boolean;
begin
    scores := nil;
    backoffs := nil;
    Result := False;
end;

function TncDictionaryProvider.get_char_lm_attested_scores(
    const ngrams: TArray<string>; out scores: TArray<Integer>): Boolean;
var idx: Integer;
begin
    SetLength(scores, Length(ngrams));
    for idx := 0 to High(scores) do scores[idx] := Low(Integer);
    Result := False;
end;

function TncDictionaryProvider.get_char_reverse_lm_suffix_scores(
    const texts: TArray<string>; out scores: TArray<Integer>): Boolean;
begin
    SetLength(scores, 0);
    Result := False;
end;

function TncDictionaryProvider.get_char_lm_cached_span_scores(
    const texts: TArray<string>; out scores: TArray<Integer>): Boolean;
begin
    SetLength(scores, 0);
    Result := False;
end;

function TncDictionaryProvider.get_char_lm_continuation_scores(
    const left_context: string; const texts: TArray<string>;
    out scores: TArray<Integer>): Boolean;
var
    combined_texts: TArray<string>;
    idx: Integer;
begin
    SetLength(combined_texts, Length(texts));
    for idx := 0 to High(texts) do
    begin
        combined_texts[idx] := Trim(left_context) + Trim(texts[idx]);
    end;
    Result := get_char_lm_suffix_scores(combined_texts, scores);
end;

function TncDictionaryProvider.get_char_lm_short_context_scores(
    const left_context: string; const texts: TArray<string>;
    out scores: TArray<Integer>): Boolean;
begin
    Result := get_char_lm_continuation_scores(left_context, texts, scores);
end;

function TncDictionaryProvider.get_query_segment_path_penalty(const query_key: string;
    const encoded_path: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_compound_tail_support(const tail_text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_base_text_prefix_bonus(const prefix_text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.is_base_entry(const pinyin: string; const text: string): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.is_user_entry(const pinyin: string; const text: string): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.is_literal_user_entry(const query: string;
    const text: string): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.is_low_evidence_admin_place_alias_user_entry(
    const pinyin: string; const text: string; const latest_choice_text: string;
    const user_weight: Integer; const commit_count: Integer): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.should_suppress_exact_query_learning(const pinyin: string;
    const text: string): Boolean;
begin
    Result := False;
end;

procedure TncDictionaryProvider.remove_user_entry(const pinyin: string; const text: string);
begin
end;

function TncDictionaryProvider.clear_user_dictionary: Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.get_word_frequency_score(const text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_conversation_frequency_score(const text: string): Integer;
begin
    Result := 0;
end;

function TncDictionaryProvider.get_char_alone_score(const text: string): Integer;
begin
    Result := -1;
end;

function TncDictionaryProvider.text_rereads_typed_syllables(const text: string;
    const typed: TArray<string>): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.text_misreads_typed_syllables(const text: string;
    const typed: TArray<string>; const parts: TArray<Integer>): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.text_writes_fiction_name(const text: string): Boolean;
begin
    Result := False;
end;

function TncDictionaryProvider.get_reading_weights(const text: string; out readings: TArray<string>;
    out weights: TArray<Integer>): Boolean;
begin
    readings := nil;
    weights := nil;
    Result := False;
end;

function TncDictionaryProvider.import_user_choices(const entries: TncUserWordImportEntries;
    out imported: Integer): Boolean;
begin
    imported := 0;
    Result := False;
end;

function TncDictionaryProvider.export_user_choices(out entries: TncUserWordImportEntries): Boolean;
begin
    entries := nil;
    Result := False;
end;

function TncDictionaryProvider.forget_user_choices(const entries: TncUserWordImportEntries;
    out removed: Integer): Boolean;
begin
    removed := 0;
    Result := False;
end;

function TncDictionaryProvider.get_candidate_penalty(const pinyin: string; const text: string): Integer;
begin
    Result := 0;
end;

end.
