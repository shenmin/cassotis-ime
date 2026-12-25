unit nc_long_ablation;

{ Development-only switches that remove one long-sentence or short-word
  ranking stage for an ablation run: CASSOTIS_LONG_ABLATE=name[,name...]. With the variable unset
  every stage runs as before. Read once at startup, so hot search loops only
  index an array. }

interface

type
    TncLongAblation = (
        la_pool_ranker, la_exact_edge_lattice,
        // Without a context the dictionary's weights order a key's words: the
        // short-word choice runs only with one (2026-12-15). Ablated, the
        // context-free tree chooses without a context as it did before.
        la_short_weights_without_context,
        // Not a ranking stage: a key that completes a long input's pinyin is
        // decoded as a whole input. Ablated, it extends what earlier keys left.
        la_keystroke_whole_decode,
        // Not a ranking stage either: the long choice's runner-up, and the
        // choice a repair replaces, take the second complete slot. Ablated,
        // the second slot is what the final ranking left there.
        la_second_slot_choice,
        // The stage that writes a phrase of three to five syllables which is
        // no dictionary entry (the shared LM picks a draft, the
        // pinyin-conditioned model corrects it). Ablated, the page is what
        // the dictionary paths left; short_phrase_draft alone takes the first
        // draft without asking the shared LM.
        la_short_phrase, la_short_phrase_draft,
        // The long repair's gate (nc_long_repair_gate_gbdt). Ablated, a pass
        // takes its text when the two gains add up to 1.0 nats, as before
        // 2026-11-18.
        la_repair_gate,
        // A rare entry of the input's length that yields to the short-phrase
        // stage (c_yielding_entry_frequency). Ablated, every such entry keeps
        // the page, as before 2026-11-27.
        la_short_phrase_rare_entry,
        // A Tab continuation that rereads a typed character
        // (text_rereads_typed_syllables). Ablated, the continuations are
        // not checked, as before 2026-11-27.
        la_tab_typed_reading,
        // The text a Tab continuation is read after: 128 characters before the
        // input, across sentence ends (c_tab_context_chars). Ablated, the last
        // 12 characters of the sentence, as before 2026-11-29.
        la_tab_context,
        // The Tab hint for a syllable still being typed
        // (refresh_partial_syllable_completion). Ablated, such a key has what
        // the page's first candidate made of it, as before 2026-11-29.
        la_tab_partial_syllable,
        // What the user typed before continuing a text (nc_typed_memory).
        // Ablated, nothing is learned and nothing learned is shown.
        la_tab_memory,
        // The next character after the whole reading of a short input
        // (sure_next_only). Ablated, such a syllable end has no continuation
        // of the model's, as before 2026-11-29.
        la_tab_short_next,
        // A completion of the dictionary's gives way to the model's answer
        // where the model is sure enough of another character
        // (dictionary_hint_gives_way, c_char_lm_dictionary_yield_probability).
        // Ablated, the dictionary's completion keeps the Tab area and the
        // model is not asked beside it.
        la_tab_model_over_dictionary,
        // A completion of the dictionary's that is not shown because it
        // repeats the page's first candidate
        // (completion_repeats_first_candidate) gives way to any answer of the
        // model's. Ablated, it holds the Tab area as a shown one does, as
        // before 2026-12-01, and the area stays blank where the model is not
        // sure enough to take its place.
        la_tab_hidden_hint,
        // The hint of the key before, carried while the keys type along it
        // (m_tab_carry), takes the place of a completion of the dictionary's
        // only as the worker's answer would (dictionary_hint_gives_way).
        // Ablated, it keeps the Tab area whatever the dictionary offers at
        // the new key, as before 2026-12-01.
        la_tab_carry_yield,
        // A phrase of the short-phrase stage that reads the keys otherwise
        // (text_misreads_typed_syllables) is no draft, and a correction that
        // does keeps the draft. Ablated, neither is checked, as before
        // 2026-12-02.
        la_short_phrase_reading,
        // The long choice and the long repair do not put a word that ends in
        // a modal particle inside the text in the place of a commoner word
        // (long_puts_particle_mid_text). Ablated, the tree's choice and the
        // repair's gate decide alone, as before 2026-12-07.
        la_long_mid_particle,
        // The long choice reads the text before the input, as the short-word
        // choice does (nc_char_lm_choose_long with a context). Ablated, it
        // reads no context, as before 2026-12-07; an input with nothing before
        // it is the same either way.
        la_long_context,
        // The long repair's shared-LM gain reads the same text before the
        // input. Ablated, it reads none, as before 2026-12-07.
        la_repair_lm_context,
        // The one-key rerank puts its tail entries (dictionary words of
        // c_char_lm_completion_tail_weight or less) behind the others, and
        // they move no other entry's features, first call or lead; the
        // immediate choice leaves them out while a heavier entry can be
        // chosen. Ablated, the pool keeps the lookup's order and they compete
        // in the immediate choice, as before 2026-12-10.
        la_onekey_tail,
        // With a context the short-word choice makes the call with the
        // context for every group and chooses among all of its words by the
        // average of the context tree and the detail tree
        // (nc_char_lm_choose_short, 2026-12-12). Ablated, the context-free
        // view decides at a lead of c_char_lm_short_plain_lead over the next
        // word and else the context tree decides among all of them, the
        // detail tree switching at a margin, as before 2026-12-10.
        la_short_context_always,
        // An entry of three syllables or more that weighs
        // c_short_phrase_tail_entry_weight or less does not end the
        // short-phrase stage on its key; the stage's phrase goes before it
        // unless the shared LM rates the entry, as a clause, at least as
        // high. Ablated, any entry ends the stage, as before 2026-12-10.
        la_short_phrase_tail_entry,
        // In the long search a span's exact words of two or three syllables
        // of close weights are ordered by their own word-frequency score as
        // well (lookup_exact_full_pinyin_cached_local). Ablated, by weight
        // alone, as from 2026-12-09 to 2026-12-11.
        la_long_frequency_tiebreak,
        // A phrase of the short-phrase stage that writes a name of the
        // character LM's training novels the dictionary does not hold
        // (text_writes_fiction_name) is a draft only where every draft is
        // such a one, and a correction that writes one where its draft does
        // not keeps the draft. Ablated, neither is checked, as before
        // 2026-12-13.
        la_short_phrase_fiction_name,
        // After a context a single syllable's characters are ordered by the
        // model's next-character score, which is the character's whatever it
        // reads, times the typed reading's share of its readings by weight
        // (order_single_chars_by_lm; 会 of kuai after 已经6个5 had the score of
        // hui). Ablated, by the score alone, as before 2026-12-14.
        la_single_char_reading_share,
        // With a context the short-word choice leaves the call out where the
        // context-free view puts the page's first word first by
        // c_char_lm_short_skip_lead (nc_char_lm_choose_short, 2026-12-17).
        // Ablated, the call is made for every group, as from 2026-12-12.
        la_short_context_skip,
        // Where the one-key completion's immediate choice has no more
        // characters than the typed syllables (it finishes the syllable being
        // typed: 这样 at "zheya"), the rerank is not asked
        // (prepare_one_key_rerank, 2026-12-17). Ablated, the rerank chooses
        // there as well, as from 2026-12-12.
        la_onekey_syllable_keep,
        // Where the long repair's gate refuses the first pass's candidate at
        // a score of c_long_repair_second_floor or more, the candidate takes
        // the page's second complete sentence (weighed_rewrite, 2026-12-18).
        // Ablated, the long choice's runner-up stays there, as before.
        la_long_refused_second,
        // What follows a hint's character is taken by the letters the hint
        // saves so far (nc_char_lm_extend_continuation with saved_letters,
        // 2026-12-18): freely while the hint is not worth the key that takes
        // it, and then only where a character more is worth the risk.
        // Ablated, each character needs the same probability, as before.
        la_tab_extend_by_gain,
        // The Tab worker reads the typed syllables itself after the text
        // before the input and weighs its readings with the page's
        // (attach_tab_readings, 2026-12-18). Ablated, a hint goes on from
        // the page's first reading alone, as before.
        la_tab_own_reading,
        // A word's next entry that weighs about as much as the heaviest takes
        // part in the short-phrase stage's drafts as the heaviest does
        // (c_close_entry_weight, 2026-12-18: 以下 one above 一下 had left
        // 我修一下 out of the drafts). Ablated, a cut of three words or more
        // is drafted from each word's heaviest entry alone, as before.
        la_short_phrase_close_entry,
        // A long input decoded as respelled by the fuzzy rules where that
        // reads better, fuzzy pinyin off inside the decode
        // (TncEngine.try_respell_input, 2026-12-22). Ablated, a long input
        // takes fuzzy words span by span in its decode, as before.
        la_long_fuzzy_respelling,
        // A long input whose letters stop reading as syllables decoded with
        // one key undone near there where that reads better
        // (nc_single_edit_corrections, 2026-12-22). Ablated, it is decoded as
        // typed, as before.
        la_long_typo_correction,
        // With fuzzy pinyin the short-phrase stage drafts the syllables as the
        // fuzzy rules respell them as well (apply_short_phrase_lm,
        // 2026-12-22). Ablated, it drafts the syllables as typed.
        la_short_phrase_fuzzy,
        // With fuzzy pinyin the shared LM orders a syllable's characters after
        // a context, those fuzzy pinyin matched keeping their places
        // (order_single_chars_by_lm, 2026-12-22). Ablated, fuzzy pinyin keeps
        // the dictionary's order, as before.
        la_single_char_fuzzy,
        // With fuzzy pinyin and a context a word fuzzy pinyin matched competes
        // with the page's first word by the shared LM
        // (apply_fuzzy_short_word, 2026-12-22). Ablated, the words the keys
        // spell keep the first place.
        la_short_word_fuzzy,
        // An input of the short-phrase stage that ends in a particle unit
        // (ma, ba, ne, a, ya, la, o, wa or bei, with le before it or not: lema
        // as 了吗) where the syllables before it are a dictionary entry's key
        // takes the draft that reads them as the key's heaviest word where the
        // choice leads it by nc_particle_unit_lead or less (2026-12-22: 吓好了吗
        // above 下好了吗 for "xiahaolema"). Ablated, the choice stays.
        la_short_phrase_particle_unit,
        // The short-phrase stage leaves its phrases off the page where the
        // gate scores its first phrase below nc_short_phrase_gate_threshold
        // (nc_short_phrase_gate_gbdt, 2026-12-23: 句服从 for "jufucong", a
        // phrase pieced from words that no one writes). Ablated, the stage
        // shows its phrases as before.
        la_short_phrase_gate,
        // A Tab answer that goes on from a phrase the gate kept off the page
        // leaves a completion of the dictionary's in the Tab area
        // (dictionary_hint_gives_way, 2026-12-23: a real word is not to give
        // way to a pieced one). Ablated, it gives way by the yields.
        la_tab_pieced_base,
        // Where the offline completion index of a prefix holds only tail
        // entries and the one-key choice shows nothing, the choice is made
        // again without them, from the dictionary's range of the prefix
        // (TncEngine.refresh_one_key_completion, 2026-12-24: a batch's words
        // at weight 2 had blanked the Tab hints of six prefixes). Ablated,
        // nothing is shown there, as before.
        la_onekey_weak_index);

function nc_long_ablated(const stage: TncLongAblation): Boolean;
// How far the short-phrase stage's choice may lead the draft that reads the
// syllables before a particle unit as their word, and that draft still goes
// first (without and with a context; CASSOTIS_PARTICLE_UNIT=a,b sets them for
// a run, a negative value never).
function nc_particle_unit_lead(const with_context: Boolean): Single;
// The log-odds below which the short-phrase stage's first phrase stays off the
// page (CASSOTIS_PHRASE_GATE=<probability> sets it for a run).
function nc_short_phrase_gate_threshold: Double;

implementation

uses
    System.SysUtils;

const
    c_names: array[TncLongAblation] of string = (
        'pool_ranker', 'exact_edge_lattice',
        'short_weights_without_context',
        'keystroke_whole_decode', 'second_slot_choice',
        'short_phrase', 'short_phrase_draft', 'repair_gate', 'short_phrase_rare_entry',
        'tab_typed_reading', 'tab_context', 'tab_partial_syllable', 'tab_memory',
        'tab_short_next', 'tab_model_over_dictionary', 'tab_hidden_hint',
        'tab_carry_yield', 'short_phrase_reading', 'long_mid_particle',
        'long_context', 'repair_lm_context', 'onekey_tail',
        'short_context_always', 'short_phrase_tail_entry',
        'long_frequency_tiebreak', 'short_phrase_fiction_name', 'single_char_reading_share',
        'short_context_skip', 'onekey_syllable_keep', 'long_refused_second',
        'tab_extend_by_gain', 'tab_own_reading', 'short_phrase_close_entry',
        'long_fuzzy_respelling', 'long_typo_correction', 'short_phrase_fuzzy',
        'single_char_fuzzy', 'short_word_fuzzy', 'short_phrase_particle_unit',
        'short_phrase_gate',
        'tab_pieced_base', 'onekey_weak_index');

var
    g_ablated: array[TncLongAblation] of Boolean;
    g_particle_unit_lead: array[Boolean] of Single = (2.0, -1.0);
    // The probability of 0.3 as log-odds.
    g_short_phrase_gate_threshold: Double = -0.8472978603872037;

function nc_long_ablated(const stage: TncLongAblation): Boolean;
begin
    Result := g_ablated[stage];
end;

function nc_particle_unit_lead(const with_context: Boolean): Single;
begin
    Result := g_particle_unit_lead[with_context];
end;

function nc_short_phrase_gate_threshold: Double;
begin
    Result := g_short_phrase_gate_threshold;
end;

procedure load_ablations;
var
    name: string;
    stage: TncLongAblation;
    values: TArray<string>;
    probability: Double;
begin
    for name in GetEnvironmentVariable('CASSOTIS_LONG_ABLATE').Split([',', ';', ' ']) do
        for stage := Low(TncLongAblation) to High(TncLongAblation) do
            if SameText(Trim(name), c_names[stage]) then
                g_ablated[stage] := True;
    values := GetEnvironmentVariable('CASSOTIS_PARTICLE_UNIT').Split([',']);
    if Length(values) >= 1 then
        g_particle_unit_lead[False] := StrToFloatDef(Trim(values[0]), g_particle_unit_lead[False],
            TFormatSettings.Invariant);
    if Length(values) >= 2 then
        g_particle_unit_lead[True] := StrToFloatDef(Trim(values[1]), g_particle_unit_lead[True],
            TFormatSettings.Invariant);
    probability := StrToFloatDef(Trim(GetEnvironmentVariable('CASSOTIS_PHRASE_GATE')), -1,
        TFormatSettings.Invariant);
    if (probability > 0) and (probability < 1) then
        g_short_phrase_gate_threshold := Ln(probability / (1 - probability));
end;

initialization
    load_ablations;

end.
