unit nc_char_lm;

{ Shared character-level causal language model.
  The engine sees only IncCharLm; the host implements it over nc_lm_* in the
  native bridge DLL. A nil or not-ready model leaves every ranking unchanged. }

interface

uses System.SysUtils, System.Math, nc_one_key_completion_gbdt, nc_tab_continuation_gbdt,
    nc_short_context_gbdt, nc_long_choice_gbdt, nc_word_frequency_evidence,
    nc_short_context_detail_gbdt, nc_short_with_context_gbdt;

type
    IncCharLm = interface
        ['{6B0F3C2E-7A51-4D0B-9C1E-2F5D8A4B7E13}']
        function char_lm_ready: Boolean;
        { Sums log P(text | context) for texts in order while their packed
          prefix trie stays within max_nodes; the first min_count texts are
          always scored. Returns how many leading texts were scored, or -1. }
        function score_texts(const context: string; const texts: TArray<string>;
            const min_count, max_nodes: Integer; out logp: TArray<Single>): Integer;
    end;

    { Optional: score_texts plus, for each index in next_texts, the top_k Han
      characters that follow that text, best first, with their
      log-probabilities. next_chars/next_logp hold top_k entries per index
      ('' where the text was not scored or the model had fewer). }
    IncCharLmNext = interface
        ['{9D3A6E21-5B7C-4F08-A1E4-3C6B2D8F0A57}']
        function score_texts_next(const context: string; const texts: TArray<string>;
            const min_count, max_nodes: Integer; const next_texts: TArray<Integer>;
            const top_k: Integer; out logp: TArray<Single>; out next_chars: TArray<string>;
            out next_logp: TArray<Single>): Integer;
    end;

    { Optional: score_texts plus, for each index in next_texts, the
      log-probabilities of asked characters after that text, wherever they
      rank. query_chars holds query_count entries per index ('' for none);
      query_logp gets one per entry, c_char_lm_no_logp where the model has no
      answer (an empty entry, a character outside its vocabulary, a text that
      was not scored). }
    IncCharLmQuery = interface
        ['{2C7E5A93-4D18-4B6F-8E3A-91F0B6D47C25}']
        function score_texts_query(const context: string; const texts: TArray<string>;
            const min_count, max_nodes: Integer; const next_texts: TArray<Integer>;
            const query_chars: TArray<string>; const query_count: Integer;
            out logp: TArray<Single>; out query_logp: TArray<Single>): Integer;
    end;

    { Optional: the greedy continuation of text after context, at most
      max_chars Han characters (one per element of chars), each with its
      log-probability under the full distribution. Returns how many characters
      were produced, or -1. }
    IncCharLmContinue = interface
        ['{4E8B2D71-93C6-4A5F-B0E2-7D1C5A9F3E68}']
        function continue_text(const context, text: string; const max_chars: Integer;
            out chars: TArray<string>; out logp: TArray<Single>): Integer;
    end;

    { A continuation proposed for Tab: the kept base prefix (top1 or top2 minus
      replace_units characters) and a dictionary word as the suffix. With
      replace_units > 0 the word continues the last typed syllables (a tail
      word: the word cut by the input end); with 0 it follows the decoded text
      (a next word). tail_rank is its weight rank among those words. }
    TncCharLmContinuation = record
        base_text: string;
        suffix_text: string;
        // The decoded text the base was kept from (top1 or top2); with
        // replace_units it gives the re-read of the typed tail.
        full_base_text: string;
        base_rank: Integer;
        replace_units: Integer;
        tail_rank: Integer;
        // A tail word whose replaced characters spell the typed syllables
        // exactly (not a longer syllable the input may still be typing): its
        // re-read tail may be followed by LM next characters.
        exact_reread: Boolean;
        // Only in a choice: an LM next character after the decoded text
        // (replace_units 0) or after a re-read typed tail; the suffix is the
        // re-read characters and the next character.
        lm_next: Boolean;
    end;

    { A one-key completion (a dictionary word continuing the typed syllables)
      with the dictionary evidence the completion ranker already has. }
    TncCharLmCompletionCandidate = record
        text: string;
        pool_rank: Integer;
        weight: Integer;
        popularity_prior: Integer;
        corpus_score: Integer;
        engine_lm_score: Integer;
        source_count: Integer;
        prefix_anchored: Boolean;
        // The user's accept and reject records for this completion.
        feedback_count: Integer;
        feedback_reject_count: Integer;
        // The lexicon layer of the word (0 general, 3 a specialist catalogue).
        vertical_layer_kind: Integer;
        // Its characters read the typed keys only by taking a complete
        // syllable as the beginning of a longer one (螺线管 for "luoxia").
        misreads_typed_keys: Boolean;
    end;

    { Engine evidence for a long-sentence pool candidate, filled by the final
      ranking (TncEngine.fill_long_pool_evidence lists the order). }
    TncCharLmLongEvidence = array[0..c_long_gbdt_evidence_count - 1] of Double;

    { A candidate of the final long-sentence pool: its final rank and the
      engine evidence for it. }
    TncCharLmLongCandidate = record
        text: string;
        rank: Integer;
        has_evidence: Boolean;
        evidence: TncCharLmLongEvidence;
    end;

    { A visible exact entry for the short-word choice: its page position, the
      dictionary evidence the candidate list carries, and how often the
      general text holds the word as a word (100 * log10(1 + occurrences);
      0 for none). }
    TncCharLmShortCandidate = record
        text: string;
        position: Integer;
        dict_weight: Integer;
        has_dict_weight: Boolean;
        display_score: Integer;
        user: Boolean;
        word_frequency: Integer;
        // The dictionary's character n-gram score of the text, read from the
        // beginning of a text (TncSqliteDictionary.get_char_lm_text_scores).
        char_ngram: Integer;
    end;

const
    // IncCharLmQuery's value where the model has no answer.
    c_char_lm_no_logp = -1e30;
    { Long-sentence choice over the final pool. The pool limit and the node
      budget were widened from 20 and 110 when the second-slot stages that
      lifted deep candidates into the scored pool were deleted; the rank
      weight and the visible bonus make the earlier score, one feature of
      nc_long_choice_gbdt. }
    c_char_lm_long_min_units = 6;
    c_char_lm_long_pool_limit = 32;
    c_char_lm_long_min_count = 2;
    c_char_lm_long_max_nodes = 176;
    c_char_lm_long_rank_weight = 0.25;
    c_char_lm_long_visible_bonus = 2.5;
    { Whole-word matches of mixed full and abbreviated input: the first this
      many, ordered by log P(text | context) - w * ln(position). }
    c_char_lm_short_limit = 5;
    c_char_lm_short_rank_weight = 1.0;
    { Short-word choice with left context: the visible exact entries for the
      input (prefix completions excluded), at most this many in page order. }
    c_char_lm_short_choice_limit = 8;
    { The choice looks at the context-free scores first, which the host keeps.
      When the ranker's best candidate leads the next by at least this on
      those alone, the call with the context is left out (a fifth of the
      calls). The tree that reads the general text's word frequencies leads
      by more without a context: with it the context overturned a lead of 5
      to 6 in 25 cases of the judged sets (fiction, general text, chat and the
      official set), every one to the right word, and a lead of 6 to 7 in 5,
      3 of them right (out/ctx_transition_20261029, overturn.py). At 5 the
      tree before it was overturned in 2 of 30,000 held-out fiction cases. }
    c_char_lm_short_plain_lead = 6.0;
    { Tab continuation: show the most probable candidate when P(correct) is at
      least this. Chosen by real runs on the 7,996-sentence fiction Tab dev set
      (after 5-fold CV over thresholds from 0.008 to 0.03 above the precision
      floor) for saved keys and whole-sentence hits as well as local hits, and
      among equal outcomes the fewest prompts. Typed key by key (615 held-out
      sentences, with the text before each and with nothing before it), a
      higher floor took keys for hints right more often (0.10: 20.57% ->
      20.51% and 13.98% -> 13.87% of the keys saved; 2026-11-29, undone the
      next day: a hint the user does not take costs nothing unless it takes a
      right one's place), and 0.015 changed no key, adding 9 and 20 hints,
      none of them right (section 27 of tools/MODEL_CONSOLIDATION_EXECUTION.md). }
    c_char_lm_tab_min_probability = 0.03;
    { The shown continuation is followed by the LM's greedy continuation while
      each character has at least this probability (after an LM next
      character, after a dictionary word), up to this many characters, so that
      a word is not cut after its first character. First chosen on the Tab
      dev set by saved characters and hits lost; chosen again by the keys a
      typist saves, typed key by key (out/tab_next_20261128, sections 27.15
      and 27.16 of tools/MODEL_CONSOLIDATION_EXECUTION.md). After an LM next
      character 0.5 saved 7 keys more than 0.7 on the three tuning sets (the
      tuning sentences with their text and typed alone, official short
      words), less than the 20 taken for a tie, with 10 hints right fewer: a
      right hint made into a longer one that is wrong as a whole. So 0.7 (the
      reviews of 2026-12-01: with 0.6 after a character of the model's as
      well, 13,442 keys and 4,936 hints right, against 13,902 and 4,556). 0.6
      after a word (with 0.5 before it) saved 8 more and 9 fewer than 0.85,
      with 22 hints right fewer. }
    c_char_lm_tab_extend_lm_next_probability = 0.7;
    c_char_lm_tab_extend_word_probability = 0.85;
    c_char_lm_tab_extend_max_chars = 3;
    { A syllable still being typed (nc_char_lm_choose_partial): the character
      is shown when its share among the characters the typed letters can
      begin is at least this, and what follows it while each character has
      at least the second probability. The next character after a short
      input (nc_char_lm_next_char) takes the same two. Chosen by the keys a
      typist saves, typed key by key: 615 held-out sentences with the text
      before each, the same typed alone, 1,500 official short words typed
      after the first characters of their clause (out/tab_next_20261128,
      section 27 of tools/MODEL_CONSOLIDATION_EXECUTION.md). A hint the
      typist does not take costs nothing unless it takes a right one's place
      (the user, 2026-11-30), so the share went down while keys were saved:
      0.25, 0.15, 0.10 and 0.05 saved 4,086 / 2,774 / 6,420, 4,153 / 2,855 /
      6,528, 4,150 / 2,873 / 6,538 and 4,155 / 2,879 / 6,541 keys of the
      three sets (from 0.15 on beside c_char_lm_dictionary_yield_probability
      at 0.35), with as many hints right or more; of the hints 0.05 adds to
      0.10 one in seventy is right. What follows the character: 0.5 and 0.4
      saved 106 / 44 / 43 and 193 / 90 / 87 keys more than 0.6, and 0.3 16 /
      32 / 99 fewer than 0.4 (a right character made into a longer hint that
      is wrong). Chosen again on the code of the reviews of 2026-12-01: 0.6
      saved 454 and 460 keys fewer on the three sets (with 0.5 and 0.7 after
      an LM next character), with 378 and 380 hints right more. }
    c_char_lm_partial_min_probability = 0.05;
    c_char_lm_partial_extend_probability = 0.4;
    { Where the typed letters are a syllable themselves (ya, which yang
      begins), the character of a longer syllable needs this share, with
      text before the input or without: the decoded text of the typed
      syllable is the other reading of the keys, and its answer takes the
      place of a character not shown. Typed key by key, the sentences typed
      alone and the short words: 0.5 and 0.35 saved 28 / -7 and 40 / 4 keys
      more than 0.7, and 0.25 3 / 33 fewer than 0.35. The official cut
      benchmark cuts at true syllable ends only, where such a character is
      always a miss: of the 1,013 hits of its first 4,000 cases 35 are lost
      at 0.35, 26 at 0.5, 14 at 0.6 and 8 at 0.7 (out/tab_next_20261128,
      end_cost.py).
      Until 2026-12-01 the share the model gives the typed syllable's own
      characters among all the characters the letters begin (the typed
      share, still reported with the answer) said more: with
      c_char_lm_judging_context characters of text before the input the
      longer syllable's character took the share of a syllable being typed,
      and a short input's next character was shown only where the typed
      share times its probability reached 0.15 (0.15 had saved 12 / 7 / -3
      keys more than 0.30 on the sentences with their text, alone and the
      short words, and 0 10 / -10 / -19 more than 0.15). Once the typed
      reading answered where a longer syllable's character saves one letter
      (the local completion host), 0 saved 26 / 6 / 3 keys more than 0.15,
      and the share with the text taken out as well 31 / 6 / 13. A long
      input's decoded text was continued whatever the typed share: a floor
      of 0.30 there had cost the tuning sentences 7 keys and 4 right hints
      for 143 hints fewer. }
    c_char_lm_partial_syllable_min_probability = 0.35;
    { The characters of text before the input from which the model's own
      character is trusted sooner: a completion of the dictionary's gives
      way to it at c_char_lm_dictionary_yield_probability instead of
      c_char_lm_dictionary_plain_yield_probability, and inside a syllable it
      takes c_char_lm_partial_min_probability instead of
      c_char_lm_partial_plain_min_probability. }
    c_char_lm_judging_context = 32;
    { The share the model's own characters need (a syllable being typed, the
      next character after a short input) where fewer than
      c_char_lm_judging_context characters stand before the input: the same
      as with them. A higher one was measured and left out (2026-11-29: 0.45
      against 0.35 gave official short words typed after a few characters
      more hints right at the same keys, and took 129 keys from 615
      sentences begun with nothing before them); nothing tells the engine a
      word from the start of a sentence. }
    c_char_lm_partial_plain_min_probability = 0.05;
    { A completion of the dictionary's gives way to the model's own character
      (a syllable being typed, the next character after a short input) only
      where the model gives that character at least the yield:
      c_char_lm_dictionary_yield_probability with c_char_lm_judging_context
      characters of text before the input,
      c_char_lm_dictionary_plain_yield_probability without. Below it the
      character is shown where the Tab area has nothing else. At the share
      itself the model's unsure characters took the place of right
      completions (official short words at share 0.20: 27 right completions
      replaced by wrong characters, 4 the other way). With the text the
      model reads what the dictionary does not and is right more often;
      after a few characters the dictionary's words are. Typed key by key at
      share 0.05, keys saved: the tuning sentences with their text 4,160 /
      4,169 / 4,155 / 4,135 / 4,118 / 4,087 at 0.05 / 0.15 / 0.35 / 0.50 /
      0.70 / 0.90; the official short words and the same sentences typed
      alone 9,420 / 9,533 / 9,588 / 9,598 / 9,583 at 0.35 / 0.50 / 0.70 /
      0.90 / 0.99 (the short words gaining, the sentences alone losing 20
      from 0.35 to 0.90). }
    c_char_lm_dictionary_plain_yield_probability = 0.9;
    c_char_lm_dictionary_yield_probability = 0.15;
    { The characters asked about a call of the query interface, and in all. }
    c_char_lm_partial_query_chars = 64;
    c_char_lm_partial_max_chars = 128;
    { One-key completion rerank: the dictionary pool, then the rerank-only
      extras (lookup_one_key_completion_extras) up to this many, plus the
      incumbent choice. Twelve pool entries were the limit until the extras:
      in 7.5% of the opportunities of the fiction one-key dev set the target
      was a dictionary word outside the pool. }
    c_char_lm_completion_limit = 48;
    { The rerank's first call scores the pool's first entries
      (c_char_lm_completion_head), the incumbent, and the entries of the rest
      of the pool that a look without the LM rates best, up to
      c_char_lm_completion_first in all: the engine's n-gram score per
      character, the popularity prior, the corpus score, a prefix anchor and
      the pool rank, weighed as below. A second call scores the rest of the
      pool only when the ranker's best score leads the next by less than
      c_char_lm_completion_wide_gap. Until 2026-11-26 the first call took the
      first 12 entries and the gap was 1.0. With the tree refit on the new
      views (train_one_key_completion_gbdt.py, the same pools and mix), held
      out as its heldout mode judges (each part of the fiction dev set fit on
      the other with the chat pools) 2731 -> 2750 of 3,135 and 6009 -> 6059 of
      7,004, the second call on 7.7% of them instead of 9.1%; the
      official one-key set gave 10561 -> 10594 with a context (+190 / -157)
      and 9520 -> 9583 without one (+206 / -143); run in turns, the final
      display took 3.9 -> 4.4 ms (P95 19.3 -> 22.5 ms) and the key itself the
      same (P95 1.7 ms), and document replay was the same row for row
      (out/onekey_keep_20261126). Adding each candidate's conditional
      log-probability past its best shorter prefix in the group and the best
      continuation log-probability among its longer extensions in the group
      (c_char_lm_completion_no_extension_logp when none is present) at a gap of
      0.90 gave 2750 -> 2759 and 6059 -> 6068 held out at seed 11 (2762 and
      6055 at seed 7; second call 6.6% and 6.4%), 5938.4 -> 5945.2 across five
      seeds on held-out chat, 10594 -> 10599 (+101 / -96) with a context and
      9583 -> 9586 (+97 / -94) without one on the official set; run in turns,
      the final display's P95 went 22.5 / 23.6 -> 21.2 / 22.7 ms with a
      context and 15.3 / 15.5 -> 12.7 / 13.4 ms without one, and document
      replay was the same row for row (out/bench_push_20261126,
      out/evo_review_20261126/final). The trainer's seed is 11 since then. The
      trainer copies these numbers. }
    c_char_lm_completion_head = 8;
    c_char_lm_completion_first = 18;
    c_char_lm_completion_wide_gap = 0.90;
    c_char_lm_completion_pick_popularity = 1.5;
    c_char_lm_completion_pick_corpus = 0.5;
    c_char_lm_completion_pick_anchored = 120.0;
    c_char_lm_completion_pick_rank = 12.0;
    c_char_lm_completion_no_extension_logp = -10.0;

{ Chooses the long-sentence top1 from the final complete pool and the visible
  top1. pool holds the final ranking's candidates in their original order with
  their final ranks and engine evidence. Candidates must cover expected_units
  characters; duplicates keep their first occurrence. The visible top1 goes
  first (and is appended to the pool when missing), then the pool's first
  c_char_lm_long_pool_limit entries by final rank, cut by the node budget.
  A gradient-boosted ranker (nc_long_choice_gbdt) scores each from log P(text |
  context), its pool position and final rank, the earlier score LM - w *
  ln(pool position) + bonus * [is visible] and the engine evidence; ties keep
  the earlier text. Returns True when the candidates were scored: chosen is
  the model's first (it can be the visible top1) and second its runner-up.
  With a context the texts are scored after it, by the same tree (a tree fit
  on such calls did no better, 2026-12-07), and the node budget grows by the
  context's length, so that the texts scored are those scored without one. }
function nc_char_lm_choose_long(const model: IncCharLm; const context: string;
    const pool: TArray<TncCharLmLongCandidate>; const visible: string;
    const expected_units: Integer; out chosen, second: string;
    const word_frequency: TncWordFrequencyLookup = nil): Boolean;

{ Chooses among the first c_char_lm_short_limit distinct texts (the visible
  complete candidates in order) by log P(text | context) - w * ln(position).
  Ties keep the earlier text. Returns False when nothing was scored. }
function nc_char_lm_choose_short_top(const model: IncCharLm; const context: string;
    const texts: TArray<string>; out best_index: Integer): Boolean;

{ Chooses the short-word top with left context among the visible exact
  entries for the input (the first c_char_lm_short_choice_limit, page order)
  by a gradient-boosted ranker over log P(text | context), log P of its first
  one and two characters, log P(text) without context, the dictionary weight,
  the display score and the page position. Without a left context, and when
  the context-free scores alone give a lead of c_char_lm_short_plain_lead,
  the choice is made from those (nc_short_context_gbdt); with the context it
  is made by a ranker fit on choices with a context alone
  (nc_short_with_context_gbdt). Ties keep the earlier candidate. Returns
  False when nothing was scored. }
function nc_char_lm_choose_short(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmShortCandidate>; out best_index: Integer): Boolean; overload;
{ The optional second slot changes only after a first-slot promotion, and
  only when the model's runner-up clearly beats the previous first word.
  -1 means retain the existing second slot. This makes no extra LM call. }
function nc_char_lm_choose_short(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmShortCandidate>;
    out best_index, second_index: Integer): Boolean; overload;

{ Estimates P(the displayed continuation is correct) for each candidate from
  log P(base + suffix | context) - log P(base | context) and each candidate's
  standing in the pool, with a gradient-boosted classifier fit on the Tab dev
  set (nc_tab_continuation_gbdt). The decoded top1/top2 (decoded_texts) are
  always scored; candidates only while the scored texts fit
  c_tab_tail_node_budget, best ranks first, and the rest are ignored. When the
  model implements IncCharLmNext, the LM's next characters after the decoded
  texts and after the best re-read typed tails join the pool, so it works
  without any candidate. Returns False when
  nothing was scored; otherwise chosen is the most probable continuation (ties
  keep the earlier one), best_index its index in candidates (-1 for an LM next
  character) and probability its estimate. }
function nc_char_lm_choose_continuation(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmContinuation>;
    const decoded_texts: TArray<string>; out chosen: TncCharLmContinuation;
    out best_index: Integer; out probability: Double): Boolean;

{ The characters that follow a shown continuation: the LM's greedy
  continuation of text (at most c_char_lm_tab_extend_max_chars), cut before
  the first character below min_probability ('' when the model cannot
  continue). }
function nc_char_lm_extend_continuation(const model: IncCharLm; const context,
    text: string; const min_probability: Double): string;

{ A syllable still being typed after base (the reading of the syllables
  before it; '' at the start of the input, which then needs a context): among
  chars, the characters whose reading begins with the typed letters, the one
  the model rates highest as the next character, and its share of what the
  model gives them all (how sure the choice is, the letters given). Returns
  False when the model cannot be asked. }
function nc_char_lm_choose_partial(const model: IncCharLm; const context, base: string;
    const chars: TArray<string>; out best: Integer; out probability: Double): Boolean; overload;
{ The same, and typed_share: the share of the characters whose syllable (one
  entry of syllables a character) is the typed letters themselves, for the
  trace. }
function nc_char_lm_choose_partial(const model: IncCharLm; const context, base: string;
    const chars, syllables: TArray<string>; const letters: string; out best: Integer;
    out probability, typed_share: Double): Boolean; overload;

{ The model's most probable next character after text and its probability.
  The row of a text the handle has scored costs no run. False when the model
  cannot be asked. }
function nc_char_lm_next_char(const model: IncCharLm; const context, text: string;
    out next_char: string; out probability: Double): Boolean;

{ Development only: the thresholds of the Tab area's hints, read once from
  CASSOTIS_TAB_PARTIAL (minimum share, extension probability, minimum share
  where the letters are a syllable, the minimum share without text before
  the input, the Tab tree's least confidence, a value no longer read (the
  least product of the typed syllable's share and a short input's next
  character until 2026-12-01), the least confidence of the model's own
  character for a completion of the dictionary's to give way to it with
  text before the input, the probabilities that extend a long input's
  continuation after an LM next character and after a dictionary word, the
  least confidence for a completion of the dictionary's to give way without
  text before the input; without the tenth value the seventh sets both). }
function nc_char_lm_partial_min_probability: Double;
function nc_char_lm_partial_extend_probability: Double;
function nc_char_lm_partial_syllable_min_probability: Double;
function nc_char_lm_partial_plain_min_probability: Double;
function nc_char_lm_tab_min_probability: Double;
function nc_char_lm_dictionary_yield_probability: Double;
function nc_char_lm_dictionary_plain_yield_probability: Double;
function nc_char_lm_tab_extend_lm_next_probability: Double;
function nc_char_lm_tab_extend_word_probability: Double;

{ Chooses the one-key completion with a gradient-boosted ranker over
  log P(text | context), dictionary evidence, length and each candidate's
  scores against the incumbent's (nc_one_key_completion_gbdt; since
  2026-12-08 the tree reads neither the group's size, nor the scores against
  the group's best and the rank among them, which an entry a lexicon batch adds
  moves although it does not win, though the engine still computes them):
  first among the leading
  c_char_lm_completion_first pool entries and the incumbent (the established
  ranker's choice), and when that leaves no clear lead, again among all
  c_char_lm_completion_limit entries, which costs a second LM call.
  typed_units is the number of typed syllables. As in the established ranker,
  a candidate accepted fewer times or rejected more often than the incumbent
  never replaces it (nc_char_lm_completion_may_replace). Returns False when the
  model cannot score, leaving the incumbent in place. }
function nc_char_lm_choose_completion(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmCompletionCandidate>; const incumbent_index,
    typed_units: Integer; out best_index: Integer): Boolean;

{ The user's records allow challenger to replace incumbent: accepted at least
  as often and rejected no more often. Three kinds do not replace it whatever
  the LM prefers, as the engine's own ranker holds with a context:
  - a completion without dictionary popularity (a transition stitched from
    two words) whose words do not end where the keys end (落|下的, 落|下来
    for "luoxia", where the keys spell the word 落下) when the incumbent's
    do and the dictionary knows it (是|一个 for "shiyi" is a word of its
    own and may win), unless the user accepted it more often;
  - a cold specialist phrase (layer 3, popularity under 300, accepted less
    than twice) when the incumbent is a general completion with at least its
    popularity and corpus evidence: its shorter text is what makes its LM
    sum larger (落下灰 of 放射性落下灰 above 落霞与孤鹜齐飞);
  - a text that reads the keys only by taking a complete syllable as the
    beginning of a longer one (螺线管, luo xian guan, for "luoxia") when the
    incumbent reads them as typed, unless the user accepted it more often:
    the established ranker's pool holds no such reading, the rerank's extras
    from the dictionary's key range do. }
function nc_char_lm_completion_may_replace(const challenger,
    incumbent: TncCharLmCompletionCandidate): Boolean;

function nc_char_lm_code_point_count(const text: string): Integer;

var
    { Diagnostics only: when set, receives each scored Tab continuation (base,
      suffix, features and probability, tab-separated). }
    nc_char_lm_tab_trace: TProc<string>;
    { Diagnostics only: when set, receives each scored short-word candidate
      (text and features, tab-separated). }
    nc_char_lm_short_trace: TProc<string>;
    { Diagnostics only: when set, receives each scored long-sentence candidate
      (text and features, tab-separated). }
    nc_char_lm_long_trace: TProc<string>;

const
    // nc_conversation_keeps_first: 100 is ten times as often.
    c_conversation_first_lead = 150;
    c_conversation_general_deficit = 40;
    c_conversation_strong_lead = 250;
    c_conversation_strong_general_deficit = 60;
    c_conversation_level_lead = 70;
    c_conversation_level_general_deficit = 10;

{ Without a context the page's first word keeps its place over the short-word
  choice where three of the signals take its side against the general text:
  everyday conversation writes it 30 times as often or more (150 in the
  scores of the conversation frequency table, LCCC), the general text writes
  the choice at most about 2.5 times as often (40), and the dictionary weighs
  it half again as much or more. zhezhou: 这周 7,602 times in LCCC and 褶皱
  229, the general text 2,647 and 5,181, weights 1000 and 546. Where
  conversation writes it 300 times as often or more (250), the general text
  may write the choice up to 4 times as often (60): shuiba, 睡吧 23,315 times
  in LCCC and 水坝 37, the general text 3.1 times as often 水坝, weights 700
  and 408. Where the general text holds the two about level (the choice at
  most about 1.26 times as often, 10), conversation writing the first word 5
  times as often (70) is enough: shibei, 十倍 and 石碑 scored 381 and 385 by
  the general text, 256 and 177 by conversation, weights 454 and 144. LCCC
  filtered sensitive words, so a word it lacks (a score of 0) is no
  evidence. }
function nc_conversation_keeps_first(const first_weight, choice_weight,
    first_frequency, choice_frequency, first_conversation,
    choice_conversation: Integer): Boolean;

implementation

uses System.Generics.Collections, System.Generics.Defaults;

const
    // Tail and next words are scored in rank order while the packed trie of
    // the continuation texts stays within this many nodes beyond the context.
    c_tab_tail_node_budget = 96;
    // LM next characters: this many after each expanded text, for the decoded
    // top1/top2 and the best re-read typed tails by log-probability.
    c_tab_next_k = 5;
    c_tab_reread_prefixes = 3;


function nc_char_lm_code_point_count(const text: string): Integer;
var
    idx: Integer;
begin
    Result := 0;
    idx := 1;
    while idx <= Length(text) do
    begin
        if (Ord(text[idx]) >= $D800) and (Ord(text[idx]) <= $DBFF) and
            (idx < Length(text)) and (Ord(text[idx + 1]) >= $DC00) and
            (Ord(text[idx + 1]) <= $DFFF) then
            Inc(idx);
        Inc(idx);
        Inc(Result);
    end;
end;

function nc_char_lm_choose_continuation(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmContinuation>;
    const decoded_texts: TArray<string>; out chosen: TncCharLmContinuation;
    out best_index: Integer; out probability: Double): Boolean;
type
    // A scored continuation: an input candidate (source >= 0) or an LM next
    // character (source -1).
    TScored = record
        item: TncCharLmContinuation;
        source: Integer;
        lm_rank: Integer;
        lp_full, lp_base, reread_gain: Double;
    end;
    // A text whose next characters are expanded.
    TPrefix = record
        text, base, full_base: string;
        replace_units, base_rank, slot: Integer;
        lp_prefix, lp_base, lp_full_base: Double;
        has_full_base: Boolean;
    end;
var
    texts: TArray<string>;

    function text_index(const value: string): Integer;
    begin
        Result := 0;
        while (Result < Length(texts)) and (texts[Result] <> value) do
            Inc(Result);
        if Result = Length(texts) then
            texts := texts + [value];
    end;

var
    next_model: IncCharLmNext;
    logp, next_logp: TArray<Single>;
    next_chars: TArray<string>;
    base_idx, full_idx, reread_idx, decoded_idx, tail_order, next_texts,
        next_slot: TArray<Integer>;
    scored_items: TArray<TScored>;
    prefixes, rereads: TArray<TPrefix>;
    prefix: TPrefix;
    entry: TScored;
    top_idx: array[0..1] of Integer;
    features: array[0..c_tab_gbdt_feature_count - 1] of Double;
    idx, other, units, required, scored, typed, rank, slot, lp_rank, best: Integer;
    best_base, lm_best, lp_max, suffix_lp, p, logit: Double;
    usable, duplicate: Boolean;
    text, suffix, ch: string;
begin
    Result := False;
    best_index := -1;
    chosen := Default(TncCharLmContinuation);
    probability := 0.0;
    if (model = nil) or (not model.char_lm_ready) or ((Length(candidates) = 0) and
        ((Length(decoded_texts) = 0) or (decoded_texts[0] = ''))) then
        Exit;
    // The decoded top1 and top2 are always scored: the readings every
    // continuation starts from. Candidates follow by rank (more replaced
    // syllables first) with their base, full text, re-read and decoded base
    // while the trie fits the node budget.
    SetLength(base_idx, Length(candidates));
    SetLength(full_idx, Length(candidates));
    SetLength(reread_idx, Length(candidates));
    SetLength(decoded_idx, Length(candidates));
    for idx := 0 to High(candidates) do
    begin
        if (candidates[idx].base_text = '') or (candidates[idx].suffix_text = '') then
            Exit;
        base_idx[idx] := -1;
        full_idx[idx] := -1;
        reread_idx[idx] := -1;
        decoded_idx[idx] := -1;
    end;
    for rank := 0 to 1 do
    begin
        top_idx[rank] := -1;
        if (rank < Length(decoded_texts)) and (decoded_texts[rank] <> '') then
            top_idx[rank] := text_index(decoded_texts[rank]);
    end;
    required := Length(texts);
    SetLength(tail_order, 0);
    for idx := 0 to High(candidates) do
    begin
        // Stable insertion by (tail rank, replaced units descending).
        other := Length(tail_order);
        tail_order := tail_order + [idx];
        while (other > 0) and ((candidates[tail_order[other - 1]].tail_rank >
            candidates[idx].tail_rank) or ((candidates[tail_order[other - 1]].tail_rank =
            candidates[idx].tail_rank) and (candidates[tail_order[other - 1]].replace_units <
            candidates[idx].replace_units))) do
        begin
            tail_order[other] := tail_order[other - 1];
            Dec(other);
        end;
        tail_order[other] := idx;
    end;
    for idx in tail_order do
    begin
        base_idx[idx] := text_index(candidates[idx].base_text);
        full_idx[idx] := text_index(candidates[idx].base_text + candidates[idx].suffix_text);
        if candidates[idx].full_base_text <> '' then
        begin
            reread_idx[idx] := text_index(candidates[idx].base_text +
                Copy(candidates[idx].suffix_text, 1, Max(0, candidates[idx].replace_units)));
            decoded_idx[idx] := text_index(candidates[idx].full_base_text);
        end;
    end;
    // Next characters may follow the decoded texts and the re-read tails.
    SetLength(next_slot, Length(texts));
    for idx := 0 to High(next_slot) do
        next_slot[idx] := -1;
    SetLength(next_texts, 0);
    for rank := 0 to 1 do
        if (top_idx[rank] >= 0) and (next_slot[top_idx[rank]] < 0) then
        begin
            next_slot[top_idx[rank]] := Length(next_texts);
            next_texts := next_texts + [top_idx[rank]];
        end;
    for idx := 0 to High(candidates) do
    begin
        other := -1;
        if (candidates[idx].replace_units > 0) and candidates[idx].exact_reread then
            other := reread_idx[idx];
        if (other >= 0) and (next_slot[other] < 0) then
        begin
            next_slot[other] := Length(next_texts);
            next_texts := next_texts + [other];
        end;
    end;
    // The native budget counts BOS and the context characters as well.
    // Without a decoded text at least the first candidate's base is required.
    required := Max(1, required);
    if (Length(next_texts) > 0) and Supports(model, IncCharLmNext, next_model) then
        scored := next_model.score_texts_next(context, texts, required,
            1 + nc_char_lm_code_point_count(context) + c_tab_tail_node_budget, next_texts,
            c_tab_next_k, logp, next_chars, next_logp)
    else
    begin
        scored := model.score_texts(context, texts, required,
            1 + nc_char_lm_code_point_count(context) + c_tab_tail_node_budget, logp);
        SetLength(next_texts, 0);
    end;
    if (scored < required) or (scored > Length(texts)) or (Length(logp) < scored) or
        (Length(next_chars) < Length(next_texts) * c_tab_next_k) or
        (Length(next_logp) < Length(next_texts) * c_tab_next_k) then
        Exit;

    // The usable input candidates in order.
    SetLength(scored_items, 0);
    typed := 0;
    for idx := 0 to High(candidates) do
    begin
        usable := (base_idx[idx] < scored) and (full_idx[idx] < scored) and
            (reread_idx[idx] < scored) and (decoded_idx[idx] < scored);
        if not usable then
            Continue;
        entry := Default(TScored);
        entry.item := candidates[idx];
        entry.source := idx;
        entry.lp_full := logp[full_idx[idx]];
        entry.lp_base := logp[base_idx[idx]];
        if reread_idx[idx] >= 0 then
            entry.reread_gain := logp[reread_idx[idx]] - logp[decoded_idx[idx]];
        scored_items := scored_items + [entry];
        if candidates[idx].full_base_text <> '' then
            typed := Max(typed, nc_char_lm_code_point_count(candidates[idx].full_base_text));
    end;
    if top_idx[0] >= 0 then
        typed := Max(typed, nc_char_lm_code_point_count(decoded_texts[0]));

    // Texts to expand: the decoded top1 and top2, then the re-read tails with
    // the best log-probability.
    SetLength(prefixes, 0);
    if Length(next_texts) > 0 then
        for rank := 1 to 2 do
            if (top_idx[rank - 1] >= 0) and (top_idx[rank - 1] < scored) and
                (nc_char_lm_code_point_count(decoded_texts[rank - 1]) = typed) then
            begin
                prefix := Default(TPrefix);
                prefix.text := decoded_texts[rank - 1];
                prefix.base := prefix.text;
                prefix.full_base := prefix.text;
                prefix.base_rank := rank;
                prefix.slot := next_slot[top_idx[rank - 1]];
                prefix.lp_prefix := logp[top_idx[rank - 1]];
                prefix.lp_base := prefix.lp_prefix;
                prefix.lp_full_base := prefix.lp_prefix;
                prefix.has_full_base := True;
                prefixes := prefixes + [prefix];
            end;
    SetLength(rereads, 0);
    if Length(next_texts) > 0 then
        for entry in scored_items do
        begin
            if (entry.item.replace_units <= 0) or (not entry.item.exact_reread) or
                (reread_idx[entry.source] < 0) then
                Continue;
            text := entry.item.base_text + Copy(entry.item.suffix_text, 1,
                entry.item.replace_units);
            if nc_char_lm_code_point_count(text) <> typed then
                Continue;
            duplicate := False;
            for other := 0 to High(prefixes) do
                duplicate := duplicate or (prefixes[other].text = text);
            for other := 0 to High(rereads) do
                duplicate := duplicate or (rereads[other].text = text);
            if duplicate then
                Continue;
            prefix := Default(TPrefix);
            prefix.text := text;
            prefix.base := entry.item.base_text;
            prefix.full_base := entry.item.full_base_text;
            prefix.replace_units := entry.item.replace_units;
            prefix.base_rank := 1;
            prefix.slot := next_slot[reread_idx[entry.source]];
            prefix.lp_prefix := logp[reread_idx[entry.source]];
            prefix.lp_base := entry.lp_base;
            prefix.has_full_base := decoded_idx[entry.source] >= 0;
            if prefix.has_full_base then
                prefix.lp_full_base := logp[decoded_idx[entry.source]];
            // Stable insertion by log-probability, best first.
            other := Length(rereads);
            rereads := rereads + [prefix];
            while (other > 0) and (rereads[other - 1].lp_prefix < prefix.lp_prefix) do
            begin
                rereads[other] := rereads[other - 1];
                Dec(other);
            end;
            rereads[other] := prefix;
        end;
    for idx := 0 to Min(c_tab_reread_prefixes, Length(rereads)) - 1 do
        prefixes := prefixes + [rereads[idx]];

    // Each expanded text's next characters, skipping texts already offered.
    for prefix in prefixes do
    begin
        if prefix.slot < 0 then
            Continue;
        for rank := 1 to c_tab_next_k do
        begin
            slot := prefix.slot * c_tab_next_k + rank - 1;
            ch := next_chars[slot];
            if ch = '' then
                Break;
            suffix := Copy(prefix.text, Length(prefix.base) + 1, MaxInt) + ch;
            text := prefix.base + suffix;
            duplicate := False;
            for other := 0 to High(scored_items) do
                duplicate := duplicate or (scored_items[other].item.base_text +
                    scored_items[other].item.suffix_text = text);
            if duplicate then
                Continue;
            entry := Default(TScored);
            entry.item.base_text := prefix.base;
            entry.item.suffix_text := suffix;
            entry.item.full_base_text := prefix.full_base;
            entry.item.base_rank := prefix.base_rank;
            entry.item.replace_units := prefix.replace_units;
            entry.item.tail_rank := rank;
            entry.item.lm_next := True;
            entry.source := -1;
            entry.lm_rank := rank;
            entry.lp_full := prefix.lp_prefix + next_logp[slot];
            entry.lp_base := prefix.lp_base;
            if prefix.has_full_base then
                entry.reread_gain := prefix.lp_prefix - prefix.lp_full_base;
            scored_items := scored_items + [entry];
        end;
    end;
    if Length(scored_items) = 0 then
        Exit;

    best_base := -MaxDouble;
    lm_best := -MaxDouble;
    lp_max := -MaxDouble;
    for entry in scored_items do
    begin
        best_base := Max(best_base, entry.lp_base);
        lm_best := Max(lm_best, entry.lp_full - entry.lp_base);
        lp_max := Max(lp_max, entry.lp_full);
    end;

    best := -1;
    for idx := 0 to High(scored_items) do
    begin
        entry := scored_items[idx];
        suffix_lp := entry.lp_full - entry.lp_base;
        units := Max(1, nc_char_lm_code_point_count(entry.item.suffix_text));
        // Features 0-3, 10 and 11 described the retired local-completion
        // ranker and generator pool; the trained model keeps their slots.
        features[0] := 0.0;
        features[1] := 0.0;
        features[2] := 0.0;
        features[3] := 0.0;
        features[4] := suffix_lp;
        features[5] := suffix_lp / units;
        features[6] := units;
        features[7] := entry.lp_base - best_base;
        features[8] := suffix_lp - lm_best;
        features[9] := Ord(entry.item.base_rank = 2);
        features[10] := 0.0;
        features[11] := 1.0;
        features[12] := entry.item.replace_units;
        features[13] := Ln(Max(1, entry.item.tail_rank));
        features[14] := entry.reread_gain;
        features[15] := Ord(entry.item.replace_units = 0);
        features[16] := 0.0;
        features[17] := 0.0;
        if features[15] > 0 then
        begin
            features[16] := Ord(units = 1);
            features[17] := Ln(Max(1, entry.item.tail_rank));
        end;
        // Standing in the pool: rank by log P(base + suffix), earlier first on ties.
        lp_rank := 0;
        for other := 0 to High(scored_items) do
            if (scored_items[other].lp_full > entry.lp_full) or
                ((scored_items[other].lp_full = entry.lp_full) and (other < idx)) then
                Inc(lp_rank);
        features[18] := lp_rank;
        features[19] := Length(scored_items);
        features[20] := typed;
        features[21] := entry.lp_full - lp_max;
        features[22] := nc_char_lm_code_point_count(entry.item.base_text) - typed;
        features[23] := Ord(entry.item.lm_next);
        features[24] := 0.0;
        if entry.item.lm_next then
            features[24] := Ln(Max(1, entry.lm_rank));
        // Logistic of the logit, written so that Exp cannot overflow.
        logit := nc_tab_gbdt_logit(features);
        if logit >= 0.0 then
            p := 1.0 / (1.0 + Exp(-logit))
        else
            p := Exp(logit) / (1.0 + Exp(logit));
        if Assigned(nc_char_lm_tab_trace) then
        begin
            text := entry.item.base_text + #9 + entry.item.suffix_text + #9 +
                FloatToStr(entry.lp_full, TFormatSettings.Invariant) + #9 +
                FloatToStr(entry.lp_base, TFormatSettings.Invariant);
            for other := 0 to c_tab_gbdt_feature_count - 1 do
                text := text + #9 + FloatToStr(features[other], TFormatSettings.Invariant);
            nc_char_lm_tab_trace(text + #9 + FloatToStr(p, TFormatSettings.Invariant));
        end;
        if (best < 0) or (p > probability) then
        begin
            best := idx;
            probability := p;
        end;
    end;
    chosen := scored_items[best].item;
    best_index := scored_items[best].source;
    Result := True;
end;

var
    g_partial_thresholds_read: Boolean;
    g_partial_min_probability: Double = c_char_lm_partial_min_probability;
    g_partial_extend_probability: Double = c_char_lm_partial_extend_probability;
    g_partial_syllable_min_probability: Double = c_char_lm_partial_syllable_min_probability;
    g_partial_plain_min_probability: Double = c_char_lm_partial_plain_min_probability;
    g_tab_min_probability: Double = c_char_lm_tab_min_probability;
    g_dictionary_yield_probability: Double = c_char_lm_dictionary_yield_probability;
    g_dictionary_plain_yield_probability: Double = c_char_lm_dictionary_plain_yield_probability;
    g_tab_extend_lm_next_probability: Double = c_char_lm_tab_extend_lm_next_probability;
    g_tab_extend_word_probability: Double = c_char_lm_tab_extend_word_probability;

procedure read_partial_thresholds;
var
    parts: TArray<string>;
begin
    if g_partial_thresholds_read then
        Exit;
    g_partial_thresholds_read := True;
    parts := GetEnvironmentVariable('CASSOTIS_TAB_PARTIAL').Split([',']);
    if Length(parts) > 0 then
        g_partial_min_probability := StrToFloatDef(Trim(parts[0]),
            c_char_lm_partial_min_probability, TFormatSettings.Invariant);
    if Length(parts) > 1 then
        g_partial_extend_probability := StrToFloatDef(Trim(parts[1]),
            c_char_lm_partial_extend_probability, TFormatSettings.Invariant);
    if Length(parts) > 2 then
        g_partial_syllable_min_probability := StrToFloatDef(Trim(parts[2]),
            c_char_lm_partial_syllable_min_probability, TFormatSettings.Invariant);
    if Length(parts) > 3 then
        g_partial_plain_min_probability := StrToFloatDef(Trim(parts[3]),
            c_char_lm_partial_plain_min_probability, TFormatSettings.Invariant);
    if Length(parts) > 4 then
        g_tab_min_probability := StrToFloatDef(Trim(parts[4]),
            c_char_lm_tab_min_probability, TFormatSettings.Invariant);
    // The sixth value is no longer read.
    if Length(parts) > 6 then
    begin
        g_dictionary_yield_probability := StrToFloatDef(Trim(parts[6]),
            c_char_lm_dictionary_yield_probability, TFormatSettings.Invariant);
        // Without a tenth value the seventh sets both yields.
        g_dictionary_plain_yield_probability := g_dictionary_yield_probability;
    end;
    if Length(parts) > 7 then
        g_tab_extend_lm_next_probability := StrToFloatDef(Trim(parts[7]),
            c_char_lm_tab_extend_lm_next_probability, TFormatSettings.Invariant);
    if Length(parts) > 8 then
        g_tab_extend_word_probability := StrToFloatDef(Trim(parts[8]),
            c_char_lm_tab_extend_word_probability, TFormatSettings.Invariant);
    if Length(parts) > 9 then
        g_dictionary_plain_yield_probability := StrToFloatDef(Trim(parts[9]),
            c_char_lm_dictionary_plain_yield_probability, TFormatSettings.Invariant);
end;

function nc_char_lm_tab_extend_lm_next_probability: Double;
begin
    read_partial_thresholds;
    Result := g_tab_extend_lm_next_probability;
end;

function nc_char_lm_tab_extend_word_probability: Double;
begin
    read_partial_thresholds;
    Result := g_tab_extend_word_probability;
end;

function nc_char_lm_dictionary_yield_probability: Double;
begin
    read_partial_thresholds;
    Result := g_dictionary_yield_probability;
end;

function nc_char_lm_dictionary_plain_yield_probability: Double;
begin
    read_partial_thresholds;
    Result := g_dictionary_plain_yield_probability;
end;

function nc_char_lm_partial_plain_min_probability: Double;
begin
    read_partial_thresholds;
    Result := g_partial_plain_min_probability;
end;

function nc_char_lm_tab_min_probability: Double;
begin
    read_partial_thresholds;
    Result := g_tab_min_probability;
end;

function nc_char_lm_partial_syllable_min_probability: Double;
begin
    read_partial_thresholds;
    Result := g_partial_syllable_min_probability;
end;

function nc_char_lm_partial_min_probability: Double;
begin
    read_partial_thresholds;
    Result := g_partial_min_probability;
end;

function nc_char_lm_partial_extend_probability: Double;
begin
    read_partial_thresholds;
    Result := g_partial_extend_probability;
end;

function nc_char_lm_choose_partial(const model: IncCharLm; const context, base: string;
    const chars: TArray<string>; out best: Integer; out probability: Double): Boolean;
var
    typed_share: Double;
begin
    Result := nc_char_lm_choose_partial(model, context, base, chars, nil, '', best,
        probability, typed_share);
end;

function nc_char_lm_choose_partial(const model: IncCharLm; const context, base: string;
    const chars, syllables: TArray<string>; const letters: string; out best: Integer;
    out probability, typed_share: Double): Boolean;
var
    query_model: IncCharLmQuery;
    head, tail: string;
    asked: TArray<string>;
    next_texts: TArray<Integer>;
    logp, query_logp: TArray<Single>;
    total, typed, best_lp, value: Double;
    count, first, size, idx, tail_length: Integer;
begin
    Result := False;
    best := -1;
    probability := 0.0;
    typed_share := 0.0;
    typed := 0.0;
    if (model = nil) or (not model.char_lm_ready) or (Length(chars) = 0) or
        (not Supports(model, IncCharLmQuery, query_model)) then
        Exit;
    // The characters follow the base; without one, the context's last
    // character stands for the text they follow.
    head := context;
    tail := base;
    if tail = '' then
    begin
        if head = '' then
            Exit;
        tail_length := 1;
        if (Length(head) >= 2) and (Ord(head[Length(head)]) >= $DC00) and
            (Ord(head[Length(head)]) <= $DFFF) then
            tail_length := 2;
        tail := Copy(head, Length(head) - tail_length + 1, tail_length);
        head := Copy(head, 1, Length(head) - tail_length);
    end;
    count := Min(Length(chars), c_char_lm_partial_max_chars);
    SetLength(next_texts, 1);
    next_texts[0] := 0;
    total := 0.0;
    best_lp := -MaxDouble;
    first := 0;
    while first < count do
    begin
        size := Min(c_char_lm_partial_query_chars, count - first);
        asked := Copy(chars, first, size);
        // The second call finds the text's row kept by the first.
        if (query_model.score_texts_query(head, [tail], 1,
            2 + nc_char_lm_code_point_count(head) + nc_char_lm_code_point_count(tail),
            next_texts, asked, size, logp, query_logp) < 1) or (Length(query_logp) <> size) then
            Exit;
        for idx := 0 to size - 1 do
        begin
            value := query_logp[idx];
            if value <= c_char_lm_no_logp / 2 then
                Continue;
            total := total + Exp(value);
            if (first + idx < Length(syllables)) and (syllables[first + idx] = letters) then
                typed := typed + Exp(value);
            if value > best_lp then
            begin
                best_lp := value;
                best := first + idx;
            end;
        end;
        Inc(first, size);
    end;
    if (best < 0) or (total <= 0.0) then
        Exit;
    probability := Exp(best_lp) / total;
    typed_share := typed / total;
    if Assigned(nc_char_lm_tab_trace) then
    begin
        // partial, base, character, its syllable, the letters, log probability,
        // share, share of the typed syllable's characters.
        head := '';
        if best < Length(syllables) then
            head := syllables[best];
        nc_char_lm_tab_trace('partial' + #9 + base + #9 + chars[best] + #9 + head + #9 +
            letters + #9 + FloatToStr(best_lp, TFormatSettings.Invariant) + #9 +
            FloatToStr(probability, TFormatSettings.Invariant) + #9 +
            FloatToStr(typed_share, TFormatSettings.Invariant));
    end;
    Result := True;
end;

function nc_char_lm_next_char(const model: IncCharLm; const context, text: string;
    out next_char: string; out probability: Double): Boolean;
var
    next_model: IncCharLmNext;
    next_texts: TArray<Integer>;
    logp, next_logp: TArray<Single>;
    next_chars: TArray<string>;
begin
    Result := False;
    next_char := '';
    probability := 0.0;
    if (model = nil) or (text = '') or (not model.char_lm_ready) or
        (not Supports(model, IncCharLmNext, next_model)) then
        Exit;
    SetLength(next_texts, 1);
    next_texts[0] := 0;
    if (next_model.score_texts_next(context, [text], 1,
        2 + nc_char_lm_code_point_count(context) + nc_char_lm_code_point_count(text),
        next_texts, 1, logp, next_chars, next_logp) < 1) or (Length(next_chars) < 1) or
        (Length(next_logp) < 1) or (next_chars[0] = '') then
        Exit;
    next_char := next_chars[0];
    probability := Exp(next_logp[0]);
    if Assigned(nc_char_lm_tab_trace) then
        nc_char_lm_tab_trace('next' + #9 + text + #9 + next_char + #9 +
            FloatToStr(probability, TFormatSettings.Invariant));
    Result := True;
end;

function nc_char_lm_extend_continuation(const model: IncCharLm; const context,
    text: string; const min_probability: Double): string;
var
    continuer: IncCharLmContinue;
    next_model: IncCharLmNext;
    chars, next_chars: TArray<string>;
    logp, next_logp: TArray<Single>;
    next_texts: TArray<Integer>;
    current: string;
    produced, idx: Integer;
begin
    Result := '';
    if (model = nil) or (text = '') or (not model.char_lm_ready) then
        Exit;
    // The most probable next character of a text the handle has scored needs
    // no run of its own (the memo keeps the row), and each character more runs
    // one token. The greedy continuation of the native interface runs the
    // context and the text again from the start: 38 ms after 128 characters
    // of context, on every hint. Both read the same row, so the characters
    // are the same.
    if Supports(model, IncCharLmNext, next_model) then
    begin
        SetLength(next_texts, 1);
        next_texts[0] := 0;
        current := text;
        for idx := 1 to c_char_lm_tab_extend_max_chars do
        begin
            if (next_model.score_texts_next(context, [current], 1,
                2 + nc_char_lm_code_point_count(context) + nc_char_lm_code_point_count(current),
                next_texts, 1, logp, next_chars, next_logp) < 1) or (Length(next_chars) < 1) or
                (Length(next_logp) < 1) or (next_chars[0] = '') or
                (Exp(next_logp[0]) < min_probability) then
                Break;
            Result := Result + next_chars[0];
            current := current + next_chars[0];
        end;
        Exit;
    end;
    if not Supports(model, IncCharLmContinue, continuer) then
        Exit;
    produced := continuer.continue_text(context, text, c_char_lm_tab_extend_max_chars,
        chars, logp);
    for idx := 0 to Min(produced, Min(Length(chars), Length(logp))) - 1 do
    begin
        if (chars[idx] = '') or (Exp(logp[idx]) < min_probability) then
            Break;
        Result := Result + chars[idx];
    end;
end;

function nc_char_lm_choose_completion(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmCompletionCandidate>; const incumbent_index,
    typed_units: Integer; out best_index: Integer): Boolean;
var
    order: TArray<Integer>;
    scored: TArray<Double>;
    has_context, gap, pre_score, best_pre_score: Double;
    idx, pool_cap, first_cap, head_cap, taken, best_cand: Integer;
    selected: TArray<Boolean>;
    more: TArray<Integer>;

    // One LM call for the listed candidates, appended to those scored so far.
    function score_more(const indices: TArray<Integer>): Boolean;
    var
        texts: TArray<string>;
        logp: TArray<Single>;
        at: Integer;
    begin
        Result := False;
        SetLength(texts, Length(indices));
        for at := 0 to High(indices) do
        begin
            texts[at] := candidates[indices[at]].text;
            if texts[at] = '' then
                Exit;
        end;
        if model.score_texts(context, texts, Length(texts), 0, logp) <> Length(texts) then
            Exit;
        for at := 0 to High(indices) do
        begin
            order := order + [indices[at]];
            scored := scored + [logp[at]];
        end;
        Result := True;
    end;

    // The ranker over everything scored so far. gap is the lead of the best
    // score over the next one, the user's records aside.
    procedure choose(out gap: Double);
    var
        features: array[0..c_one_key_gbdt_feature_count - 1] of Double;
        per_char: TArray<Double>;
        units_of: TArray<Integer>;
        at, other, units, candidate, lm_rank: Integer;
        is_incumbent, lm_max, per_char_max, score, best_score, top, next: Double;
        lm_incumbent, per_char_incumbent: Double;
        shorter_max, longer_max, tail_cond_lp, best_ext_lp: Double;
        found, has_shorter, has_longer: Boolean;
    begin
        SetLength(per_char, Length(order));
        SetLength(units_of, Length(order));
        lm_max := -MaxDouble;
        per_char_max := -MaxDouble;
        for at := 0 to High(order) do
        begin
            units_of[at] := Max(1, nc_char_lm_code_point_count(candidates[order[at]].text));
            per_char[at] := scored[at] / units_of[at];
            lm_max := Max(lm_max, scored[at]);
            per_char_max := Max(per_char_max, per_char[at]);
        end;
        // The incumbent's scores, which no entry that does not win moves (the
        // group's best and its size move with every entry a batch adds).
        lm_incumbent := lm_max;
        per_char_incumbent := per_char_max;
        for at := 0 to High(order) do
            if order[at] = incumbent_index then
            begin
                lm_incumbent := scored[at];
                per_char_incumbent := per_char[at];
                Break;
            end;
        best_index := incumbent_index;
        best_score := 0.0;
        found := False;
        top := -MaxDouble;
        next := -MaxDouble;
        for at := 0 to High(order) do
        begin
            candidate := order[at];
            units := units_of[at];
            is_incumbent := Ord(candidate = incumbent_index);
            // Rank by LM within the group, earlier entries first on ties, and
            // conditional log-probabilities along any shorter prefix or longer
            // extension present in the scored group.
            lm_rank := 0;
            has_shorter := False;
            shorter_max := -MaxDouble;
            has_longer := False;
            longer_max := -MaxDouble;
            for other := 0 to High(order) do
            begin
                if (scored[other] > scored[at]) or ((scored[other] = scored[at]) and (other < at)) then
                    Inc(lm_rank);
                if (units_of[other] < units) and
                    candidates[candidate].text.StartsWith(candidates[order[other]].text, False) then
                begin
                    if (not has_shorter) or (scored[other] > shorter_max) then
                        shorter_max := scored[other];
                    has_shorter := True;
                end
                else if (units_of[other] > units) and
                    candidates[order[other]].text.StartsWith(candidates[candidate].text, False) then
                begin
                    if (not has_longer) or (scored[other] - scored[at] > longer_max) then
                        longer_max := scored[other] - scored[at];
                    has_longer := True;
                end;
            end;
            tail_cond_lp := 0.0;
            if has_shorter then
                tail_cond_lp := scored[at] - shorter_max;
            best_ext_lp := c_char_lm_completion_no_extension_logp;
            if has_longer then
                best_ext_lp := longer_max;
            features[0] := scored[at];
            features[1] := per_char[at];
            features[2] := Ln(candidates[candidate].pool_rank);
            features[3] := is_incumbent;
            features[4] := Ln(1 + Max(0, candidates[candidate].weight));
            features[5] := Ln(1 + Max(0, candidates[candidate].popularity_prior));
            features[6] := candidates[candidate].corpus_score / 1000.0;
            features[7] := units;
            features[8] := units - typed_units;
            features[9] := candidates[candidate].engine_lm_score / 1000.0;
            features[10] := Ord(candidates[candidate].prefix_anchored);
            features[11] := Ln(1 + Max(0, candidates[candidate].source_count));
            features[12] := scored[at] * has_context;
            features[13] := is_incumbent * (1.0 - has_context);
            features[14] := scored[at] - lm_max;
            features[15] := per_char[at] - per_char_max;
            features[16] := lm_rank;
            features[17] := has_context;
            features[18] := Length(order);
            features[19] := typed_units;
            features[20] := tail_cond_lp;
            features[21] := best_ext_lp;
            features[22] := scored[at] - lm_incumbent;
            features[23] := per_char[at] - per_char_incumbent;
            score := nc_one_key_gbdt_score(features);
            if score > top then
            begin
                next := top;
                top := score;
            end
            else if score > next then
                next := score;
            if (candidate <> incumbent_index) and (incumbent_index >= 0) and
                (incumbent_index < Length(candidates)) and
                not nc_char_lm_completion_may_replace(candidates[candidate],
                candidates[incumbent_index]) then
                Continue;
            if (not found) or (score > best_score) then
            begin
                found := True;
                best_index := candidate;
                best_score := score;
            end;
        end;
        gap := MaxDouble;
        if Length(order) > 1 then
            gap := top - next;
    end;

begin
    Result := False;
    best_index := incumbent_index;
    if (model = nil) or (Length(candidates) < 2) or (not model.char_lm_ready) then
        Exit;
    has_context := Ord(Trim(context) <> '');
    // First the leading pool entries, the incumbent, and the entries of the
    // rest that the look without the LM rates best, the earlier one on a tie.
    pool_cap := Min(c_char_lm_completion_limit, Length(candidates));
    first_cap := Min(c_char_lm_completion_first, pool_cap);
    head_cap := Min(c_char_lm_completion_head, first_cap);
    SetLength(selected, Length(candidates));
    for idx := 0 to head_cap - 1 do
        selected[idx] := True;
    taken := head_cap;
    if (incumbent_index >= head_cap) and (incumbent_index < Length(candidates)) then
    begin
        selected[incumbent_index] := True;
        if incumbent_index < pool_cap then
            Inc(taken);
    end;
    while taken < first_cap do
    begin
        best_cand := -1;
        best_pre_score := -MaxDouble;
        for idx := head_cap to pool_cap - 1 do
        begin
            if selected[idx] then
                Continue;
            pre_score := (candidates[idx].engine_lm_score /
                Max(1, nc_char_lm_code_point_count(candidates[idx].text))) +
                c_char_lm_completion_pick_popularity * Max(0, candidates[idx].popularity_prior) +
                c_char_lm_completion_pick_corpus * Max(0, candidates[idx].corpus_score) +
                c_char_lm_completion_pick_anchored * Ord(candidates[idx].prefix_anchored) -
                c_char_lm_completion_pick_rank * Ln(Max(1, candidates[idx].pool_rank));
            if (best_cand < 0) or (pre_score > best_pre_score) then
            begin
                best_cand := idx;
                best_pre_score := pre_score;
            end;
        end;
        if best_cand < 0 then
            Break;
        selected[best_cand] := True;
        Inc(taken);
    end;
    SetLength(more, 0);
    for idx := 0 to High(candidates) do
        if selected[idx] then
            more := more + [idx];
    if not score_more(more) then
        Exit;
    choose(gap);
    Result := True;
    // A clear lead ends it there. Otherwise the rest of the pool and the
    // rerank-only extras are scored, and the choice is made again over all.
    if gap >= c_char_lm_completion_wide_gap then
        Exit;
    SetLength(more, 0);
    for idx := 0 to pool_cap - 1 do
        if not selected[idx] then
            more := more + [idx];
    if (Length(more) = 0) or not score_more(more) then
        Exit;
    choose(gap);
end;

function nc_char_lm_completion_may_replace(const challenger,
    incumbent: TncCharLmCompletionCandidate): Boolean;
begin
    Result := (challenger.feedback_count >= incumbent.feedback_count) and
        (challenger.feedback_reject_count <= incumbent.feedback_reject_count) and
        (challenger.prefix_anchored or (challenger.popularity_prior > 0) or
        not incumbent.prefix_anchored or (incumbent.popularity_prior <= 0) or
        (challenger.feedback_count > incumbent.feedback_count)) and
        not ((challenger.vertical_layer_kind = 3) and (challenger.popularity_prior < 300) and
        (challenger.feedback_count < 2) and (incumbent.vertical_layer_kind = 0) and
        (incumbent.popularity_prior >= challenger.popularity_prior) and
        (incumbent.corpus_score >= challenger.corpus_score)) and
        (not challenger.misreads_typed_keys or incumbent.misreads_typed_keys or
        (challenger.feedback_count > incumbent.feedback_count));
end;

function nc_char_lm_choose_short_top(const model: IncCharLm; const context: string;
    const texts: TArray<string>; out best_index: Integer): Boolean;
var
    logp: TArray<Single>;
    count, idx: Integer;
    score, best_score: Double;
begin
    Result := False;
    best_index := 0;
    count := Min(Length(texts), c_char_lm_short_limit);
    if (model = nil) or (count < 2) or (not model.char_lm_ready) then
        Exit;
    if model.score_texts(context, Copy(texts, 0, count), count, 0, logp) <> count then
        Exit;
    best_score := 0.0;
    for idx := 0 to count - 1 do
    begin
        score := logp[idx] - c_char_lm_short_rank_weight * Ln(idx + 1);
        if (idx = 0) or (score > best_score) then
        begin
            best_index := idx;
            best_score := score;
        end;
    end;
    Result := True;
end;

function code_points(const text: string): TArray<string>;
var
    idx, width: Integer;
begin
    Result := nil;
    idx := 1;
    while idx <= Length(text) do
    begin
        width := 1;
        if (Ord(text[idx]) >= $D800) and (Ord(text[idx]) <= $DBFF) and
            (idx < Length(text)) and (Ord(text[idx + 1]) >= $DC00) and
            (Ord(text[idx + 1]) <= $DFFF) then
            width := 2;
        Result := Result + [Copy(text, idx, width)];
        Inc(idx, width);
    end;
end;

function nc_char_lm_choose_short(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmShortCandidate>; out best_index: Integer): Boolean;
var
    second_index: Integer;
begin
    Result := nc_char_lm_choose_short(model, context, candidates, best_index, second_index);
end;

function nc_char_lm_choose_short(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmShortCandidate>;
    out best_index, second_index: Integer): Boolean;
const
    // Frozen on independent calibration halves, then checked on their held-out halves.
    c_second_slot_lead = 0.25;
var
    count, idx, other, part: Integer;
    chars: TArray<string>;
    texts: TArray<string>;
    slots: array of array[0..2] of Integer;
    slot_of: TDictionary<string, Integer>;
    logp: TArray<Single>;
    sorted_texts: TArray<string>;
    plain, plain1, plain2, log_weight, log_display: TArray<Double>;
    prefix: string;
    plain_lead: Double;

    // The ranker over the group: from the scores after the context in logp
    // (with_context), or from the context-free scores alone, as for input
    // without a left context. lead is the best score's margin over the next.
    function choose(const with_context: Boolean; out lead: Double): Integer;
    var
        lp, lp1, lp2: TArray<Double>;
        original_scores, detail_scores: TArray<Double>;
        features: array[0..c_short_gbdt_feature_count - 1] of Double;
        detail: array[0..c_short_context_detail_feature_count - 1] of Double;
        own_chars, first_chars: TArray<string>;
        at, against, units, shared, lp_rank, context_units: Integer;
        lp_max, lp1_max, gain_max, score, best_score, next_score: Double;
        first_gain_max, two_gain_max, tail_gain_max, joint_score, joint_best: Double;
        detail_best: Integer;
        line: string;
    begin
        SetLength(lp, count);
        SetLength(lp1, count);
        SetLength(lp2, count);
        SetLength(original_scores, count);
        SetLength(detail_scores, count);
        lp_max := -MaxDouble;
        lp1_max := -MaxDouble;
        gain_max := -MaxDouble;
        first_gain_max := -MaxDouble;
        two_gain_max := -MaxDouble;
        tail_gain_max := -MaxDouble;
        for at := 0 to count - 1 do
        begin
            if with_context then
            begin
                lp[at] := logp[slots[at][0]];
                lp1[at] := logp[slots[at][1]];
                lp2[at] := logp[slots[at][2]];
            end
            else
            begin
                lp[at] := plain[at];
                lp1[at] := plain1[at];
                lp2[at] := plain2[at];
            end;
            lp_max := Max(lp_max, lp[at]);
            lp1_max := Max(lp1_max, lp1[at]);
            gain_max := Max(gain_max, lp[at] - plain[at]);
            first_gain_max := Max(first_gain_max, lp1[at] - plain1[at]);
            two_gain_max := Max(two_gain_max, lp2[at] - plain2[at]);
            tail_gain_max := Max(tail_gain_max,
                (lp[at] - lp1[at]) - (plain[at] - plain1[at]));
        end;
        context_units := 0;
        if with_context then
            context_units := nc_char_lm_code_point_count(context);
        first_chars := code_points(candidates[0].text);
        Result := 0;
        best_score := 0.0;
        next_score := -MaxDouble;
        for at := 0 to count - 1 do
        begin
            own_chars := code_points(candidates[at].text);
            units := Max(1, Length(own_chars));
            shared := 0;
            while (shared < Length(own_chars)) and (shared < Length(first_chars)) and
                (own_chars[shared] = first_chars[shared]) do
                Inc(shared);
            // Standing in the group by log P, earlier first on ties.
            lp_rank := 0;
            for against := 0 to count - 1 do
                if (lp[against] > lp[at]) or ((lp[against] = lp[at]) and (against < at)) then
                    Inc(lp_rank);
            features[0] := lp[at];
            features[1] := lp[at] / units;
            features[2] := lp[at] - lp_max;
            features[3] := lp[at] - lp[0];
            features[4] := lp_rank;
            features[5] := Ln(1.0 + Max(0, candidates[at].position));
            features[6] := at;
            features[7] := units;
            features[8] := count;
            features[9] := log_weight[at];
            features[10] := Ord(candidates[at].has_dict_weight);
            features[11] := log_weight[at] - log_weight[0];
            features[12] := log_display[at];
            features[13] := log_display[at] - log_display[0];
            features[14] := Ord(candidates[at].user);
            features[15] := lp1[at];
            features[16] := lp2[at];
            features[17] := lp[at] - lp1[at];
            features[18] := lp1[at] - lp1_max;
            features[19] := Min(context_units, 32);
            features[20] := shared;
            // The dictionary's character n-gram score, the evidence of the
            // promotion table's residual, which the runtime no longer asks
            // (section 29); its own and against the page's first word's, as
            // every feature the trees read: a word that does not win changes
            // no other word's features.
            features[21] := candidates[at].char_ngram;
            features[22] := plain[at];
            features[23] := lp[at] - plain[at];
            features[24] := lp[at] - plain[at] - gain_max;
            // The general text's evidence, which neither the model's score
            // nor the dictionary weight carries: fit on fiction and chat
            // without it, the choice took words of the novel (视线 above 实现).
            features[25] := candidates[at].word_frequency;
            features[26] := candidates[at].word_frequency - candidates[0].word_frequency;
            features[27] := candidates[at].char_ngram - candidates[0].char_ngram;
            // A view without a context is scored by the tree of both kinds,
            // one with a context by the tree fit on such choices alone: fit
            // on both, a tree chose worse after a context.
            if with_context then
                score := nc_short_with_context_score(features)
            else
                score := nc_short_gbdt_score(features);
            original_scores[at] := score;
            for against := 0 to High(features) do
                detail[against] := features[against];
            detail[28] := plain1[at];
            detail[29] := plain2[at];
            detail[30] := lp1[at] - plain1[at];
            detail[31] := lp2[at] - plain2[at];
            detail[32] := (lp[at] - lp1[at]) - (plain[at] - plain1[at]);
            detail[33] := detail[30] - first_gain_max;
            detail[34] := detail[31] - two_gain_max;
            detail[35] := detail[32] - tail_gain_max;
            if with_context then
                detail_scores[at] := nc_short_context_detail_score(detail);
            // The trace holds the view the call is decided on with its context.
            if Assigned(nc_char_lm_short_trace) and (with_context = (context <> '')) then
            begin
                line := candidates[at].text;
                for against := 0 to High(detail) do
                    line := line + #9 + FloatToStr(detail[against], TFormatSettings.Invariant);
                nc_char_lm_short_trace(line + #9 + FloatToStr(score, TFormatSettings.Invariant));
            end;
            if at = 0 then
                best_score := score
            else if score > best_score then
            begin
                next_score := best_score;
                best_score := score;
                Result := at;
            end
            else if score > next_score then
                next_score := score;
        end;
        lead := best_score - next_score;
        if with_context then
        begin
            // Keep the established choice unless the paired evidence gives
            // the joint ranker a clear lead. No extra neural inference.
            detail_best := 0;
            joint_best := 0.5 * (original_scores[0] + detail_scores[0]);
            for at := 1 to count - 1 do
            begin
                joint_score := 0.5 * (original_scores[at] + detail_scores[at]);
                if joint_score > joint_best then
                begin
                    joint_best := joint_score;
                    detail_best := at;
                end;
            end;
            if joint_best - 0.5 * (original_scores[Result] + detail_scores[Result]) >= 0.25 then
            begin
                Result := detail_best;
                for at := 0 to count - 1 do
                    original_scores[at] := 0.5 * (original_scores[at] + detail_scores[at]);
            end;
        end;
        second_index := -1;
        if (Result = 0) or (count < 3) then
            Exit;
        for at := 0 to count - 1 do
            if candidates[at].user then
                Exit;
        for at := 0 to count - 1 do
            if (at <> Result) and ((second_index < 0) or
                (original_scores[at] > original_scores[second_index])) then
                second_index := at;
        if (second_index <= 0) or
            (original_scores[second_index] - original_scores[0] < c_second_slot_lead) then
            second_index := -1;
    end;

begin
    Result := False;
    best_index := 0;
    second_index := -1;
    count := Min(Length(candidates), c_char_lm_short_choice_limit);
    if (model = nil) or (count < 2) or (not model.char_lm_ready) then
        Exit;
    // Each text and its first one and two characters, scored once each.
    SetLength(slots, count);
    slot_of := TDictionary<string, Integer>.Create;
    try
        for idx := 0 to count - 1 do
        begin
            chars := code_points(candidates[idx].text);
            for part := 0 to 2 do
            begin
                if part = 0 then
                    prefix := candidates[idx].text
                else
                    prefix := string.Join('', Copy(chars, 0, part));
                if not slot_of.TryGetValue(prefix, other) then
                begin
                    other := Length(texts);
                    texts := texts + [prefix];
                    slot_of.Add(prefix, other);
                end;
                slots[idx][part] := other;
            end;
        end;
    finally
        slot_of.Free;
    end;
    // Canonical request order lets the host reuse the group's cached plain
    // scores regardless of the order its candidates appear on the page.
    sorted_texts := Copy(texts);
    TArray.Sort<string>(sorted_texts, TStringComparer.Ordinal);
    if model.score_texts('', sorted_texts, Length(sorted_texts), 0, logp) <>
        Length(sorted_texts) then
        Exit;
    SetLength(plain, count);
    SetLength(plain1, count);
    SetLength(plain2, count);
    for idx := 0 to count - 1 do
    begin
        for part := 0 to 2 do
        begin
            TArray.BinarySearch<string>(sorted_texts, texts[slots[idx][part]], other,
                TStringComparer.Ordinal);
            case part of
                0: plain[idx] := logp[other];
                1: plain1[idx] := logp[other];
            else
                plain2[idx] := logp[other];
            end;
        end;
    end;
    SetLength(log_weight, count);
    SetLength(log_display, count);
    for idx := 0 to count - 1 do
    begin
        log_weight[idx] := 0.0;
        if candidates[idx].has_dict_weight then
            log_weight[idx] := Ln(1.0 + Max(0, candidates[idx].dict_weight));
        log_display[idx] := Ln(1.0 + Max(0, candidates[idx].display_score));
    end;
    best_index := choose(False, plain_lead);
    // A trace always takes the call with the context: it is what the ranker
    // is fit on.
    if (context = '') or ((plain_lead >= c_char_lm_short_plain_lead) and
        not Assigned(nc_char_lm_short_trace)) then
        Exit(True);
    best_index := 0;
    second_index := -1;
    if model.score_texts(context, texts, Length(texts), 0, logp) <> Length(texts) then
        Exit;
    best_index := choose(True, plain_lead);
    Result := True;
end;

function nc_char_lm_choose_long(const model: IncCharLm; const context: string;
    const pool: TArray<TncCharLmLongCandidate>; const visible: string;
    const expected_units: Integer; out chosen, second: string;
    const word_frequency: TncWordFrequencyLookup): Boolean;
var
    complete: TArray<TncCharLmLongCandidate>;
    item: TncCharLmLongCandidate;
    order: TArray<Integer>;
    texts: TArray<string>;
    logp: TArray<Single>;
    formulas: TArray<Double>;
    features: array[0..c_long_gbdt_feature_count - 1] of Double;
    frequency_evidence: TncWordFrequencyEvidence;
    text, visible_text, line: string;
    idx, other, count, visible_index, scored, best, runner_up, lp_rank: Integer;
    lp_max, lp_visible, formula_max, score, best_score, runner_up_score: Double;
begin
    Result := False;
    chosen := '';
    second := '';
    if (model = nil) or (expected_units < c_char_lm_long_min_units) or
        (not model.char_lm_ready) then
        Exit;

    // Complete, distinct texts in original order, then stably by final rank.
    count := 0;
    SetLength(complete, Length(pool) + 1);
    for idx := 0 to High(pool) do
    begin
        text := Trim(pool[idx].text);
        if (text = '') or (nc_char_lm_code_point_count(text) <> expected_units) then
            Continue;
        other := 0;
        while (other < count) and (complete[other].text <> text) do
            Inc(other);
        if other < count then
            Continue;
        complete[count] := pool[idx];
        complete[count].text := text;
        Inc(count);
    end;
    for idx := 1 to count - 1 do
    begin
        item := complete[idx];
        best := idx - 1;
        while (best >= 0) and (complete[best].rank > item.rank) do
        begin
            complete[best + 1] := complete[best];
            Dec(best);
        end;
        complete[best + 1] := item;
    end;

    visible_text := Trim(visible);
    visible_index := -1;
    if (visible_text <> '') and
        (nc_char_lm_code_point_count(visible_text) = expected_units) then
    begin
        visible_index := 0;
        while (visible_index < count) and (complete[visible_index].text <> visible_text) do
            Inc(visible_index);
        if visible_index = count then
        begin
            complete[count] := Default(TncCharLmLongCandidate);
            complete[count].text := visible_text;
            Inc(count);
        end;
    end;

    SetLength(order, 0);
    if visible_index >= 0 then
        order := [visible_index];
    for idx := 0 to Min(c_char_lm_long_pool_limit, count) - 1 do
        if idx <> visible_index then
            order := order + [idx];
    if Length(order) < c_char_lm_long_min_count then
        Exit;

    SetLength(texts, Length(order));
    for idx := 0 to High(order) do
        texts[idx] := complete[order[idx]].text;
    scored := model.score_texts(context, texts, c_char_lm_long_min_count,
        c_char_lm_long_max_nodes + nc_char_lm_code_point_count(context), logp);
    if (scored < c_char_lm_long_min_count) or (scored > Length(order)) or
        (Length(logp) < scored) then
        Exit;

    // The earlier score: LM - w * ln(pool position) + bonus * [is visible].
    SetLength(formulas, scored);
    lp_max := -MaxDouble;
    formula_max := -MaxDouble;
    for idx := 0 to scored - 1 do
    begin
        formulas[idx] := logp[idx] - c_char_lm_long_rank_weight * Ln(order[idx] + 1);
        if order[idx] = visible_index then
            formulas[idx] := formulas[idx] + c_char_lm_long_visible_bonus;
        lp_max := Max(lp_max, logp[idx]);
        formula_max := Max(formula_max, formulas[idx]);
    end;
    lp_visible := 0.0;
    if visible_index >= 0 then
        lp_visible := logp[0];

    best := -1;
    best_score := 0.0;
    runner_up := -1;
    runner_up_score := 0.0;
    for idx := 0 to scored - 1 do
    begin
        item := complete[order[idx]];
        lp_rank := 0;
        for other := 0 to scored - 1 do
            if (logp[other] > logp[idx]) or ((logp[other] = logp[idx]) and (other < idx)) then
                Inc(lp_rank);
        features[0] := logp[idx];
        features[1] := logp[idx] / expected_units;
        features[2] := logp[idx] - lp_max;
        features[3] := 0.0;
        if visible_index >= 0 then
            features[3] := logp[idx] - lp_visible;
        features[4] := lp_rank;
        features[5] := idx;
        features[6] := Ln(1.0 + Max(0, item.rank));
        features[7] := Ord(order[idx] = visible_index);
        features[8] := scored;
        features[9] := Min(nc_char_lm_code_point_count(context), 32);
        features[10] := Ord(item.has_evidence);
        features[11] := formulas[idx];
        features[12] := formulas[idx] - formula_max;
        for other := 0 to c_long_gbdt_evidence_count - 1 do
            features[13 + other] := item.evidence[other];
        frequency_evidence := nc_build_word_frequency_evidence(
            item.text, word_frequency);
        for other := 0 to High(frequency_evidence) do
            features[13 + c_long_gbdt_evidence_count + other] := frequency_evidence[other];
        score := nc_long_gbdt_score(features);
        if Assigned(nc_char_lm_long_trace) then
        begin
            line := item.text;
            for other := 0 to c_long_gbdt_feature_count - 1 do
                line := line + #9 + FloatToStr(features[other], TFormatSettings.Invariant);
            nc_char_lm_long_trace(line + #9 + FloatToStr(score, TFormatSettings.Invariant));
        end;
        if (best < 0) or (score > best_score) then
        begin
            runner_up := best;
            runner_up_score := best_score;
            best := order[idx];
            best_score := score;
        end
        else if (runner_up < 0) or (score > runner_up_score) then
        begin
            runner_up := order[idx];
            runner_up_score := score;
        end;
    end;
    chosen := complete[best].text;
    if runner_up >= 0 then
        second := complete[runner_up].text;
    Result := True;
end;

function nc_conversation_keeps_first(const first_weight, choice_weight,
    first_frequency, choice_frequency, first_conversation,
    choice_conversation: Integer): Boolean;
var
    lead, deficit: Integer;
begin
    lead := first_conversation - choice_conversation;
    deficit := choice_frequency - first_frequency;
    Result := (first_conversation > 0) and (choice_conversation > 0) and
        (((lead >= c_conversation_first_lead) and (deficit <= c_conversation_general_deficit)) or
        ((lead >= c_conversation_strong_lead) and (deficit <= c_conversation_strong_general_deficit)) or
        ((lead >= c_conversation_level_lead) and (deficit <= c_conversation_level_general_deficit))) and
        (Int64(Max(0, first_weight)) * 2 >= Int64(Max(1, choice_weight)) * 3);
end;

end.
