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

    { Optional: texts scored without a context and after one in a single run
      (a graph run costs about 4.7 ms however small: Language Model Calls).
      cached_plain_scores answers the context-free scores only where every
      text is already known without the model; score_texts_plain_and_context
      scores both views of every text or none (False: make the two calls).
      The scores are those score_texts gives for each view. }
    IncCharLmPlainAndContext = interface
        ['{4CD2E16D-8794-4807-85ED-152437A660C0}']
        function cached_plain_scores(const texts: TArray<string>;
            out logp: TArray<Single>): Boolean;
        function score_texts_plain_and_context(const context: string;
            const texts: TArray<string>; out plain_logp, context_logp: TArray<Single>): Boolean;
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
        word_frequency, conversation_frequency: Integer;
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
        // A dictionary word of c_char_lm_completion_tail_weight or less (a word
        // a lexicon batch keeps at the bottom of its key), never the incumbent:
        // it stands behind the other entries, and it moves none of their
        // features, nor the first call or the lead (prepare_one_key_rerank).
        tail: Boolean;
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
    { Until 2026-12-10 (the ablation short_context_always) the choice looked
      at the context-free scores first, which the host keeps, and when the
      ranker's best candidate led the next by at least this on those alone,
      the call with the context was left out (a fifth of the calls); since
      2026-12-12 a context always makes the call (nc_char_lm_choose_short).
      The tree that reads the general text's word frequencies leads
      by more without a context: with it the context overturned a lead of 5
      to 6 in 25 cases of the judged sets (fiction, general text, chat and the
      official set), every one to the right word, and a lead of 6 to 7 in 5,
      3 of them right (out/ctx_transition_20261029, overturn.py). At 5 the
      tree before it was overturned in 2 of 30,000 held-out fiction cases. }
    c_char_lm_short_plain_lead = 6.0;
    { With a context the call is left out where the context-free view puts
      the page's first word first, leading the next word by at least this
      (2026-12-17; ablation short_context_skip): the page's first word stays.
      Replayed on the traces of the firstword batch's dictionaries
      (tools/short_tree_replay.py, SHORT_RULE=freeskip<L>), first choices with
      a context against the call for every group: at 8 the official set (the
      benchmark's and typing's contexts), held-out general text and LCCC the
      same, 6.4 to 13% of the groups without the call; at 7 -2 / -2 / 0 / 0,
      at 6 -6 / -9 / -1 / -2 (29% of the groups). The scores without the
      context come from the host's cache of earlier calls. }
    c_char_lm_short_skip_lead = 8.0;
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
    { Since 2026-12-18 what follows such a character is taken by the letters
      the hint saves (nc_char_lm_extend_continuation with saved_letters; the
      letters of a character's syllable from nc_char_syllable_letters.inc).
      A hint is taken when it saves two keys beyond the key that takes it.
      While it saves fewer it has nothing to lose, and the next character is
      added at c_char_lm_tab_extend_low_probability; from there on a wrong
      character more loses the keys the hint saves (net) where a right one
      saves about two more than taking the hint and going on would, so it
      needs net / (net + c_char_lm_tab_extend_cost). The one probability for
      every character (0.4) had cut hints that were worth nothing yet (的
      saves one key, and what follows it rarely reaches 0.4) and made hints
      already worth taking into longer ones that were wrong as a whole. Tab
      typing on the tuning subsets (300 held-out sentences with their text,
      750 official short words after their clause; keys saved, hints right):
      as before 2231 / 15.32% and 3370 / 25.62%; the low probability 0.4,
      0.25 and 0.15 at a cost of 2: 2295 / 16.35% and 3375 / 26.52%, 2359 /
      15.24% and 3451 / 24.86%, 2409 / 13.51% and 3481 / 23.38%; a cost of
      1.5 and of 3 at 0.25: 2362 / 15.54% and 3450 / 25.23%, 2347 / 14.73%
      and 3471 / 24.44%. Section 35 of tools/MODEL_CONSOLIDATION_EXECUTION.md.
      Ablation tab_extend_by_gain. }
    c_char_lm_tab_extend_low_probability = 0.25;
    c_char_lm_tab_extend_cost = 1.5;
    { The Tab worker's own reading of the typed syllables
      (nc_char_lm_extend_readings; nc_local_completion_host): the syllables
      it reads at most, the readings it keeps a syllable, and how much more
      the page's first reading weighs than the model's probability gives it
      (exp of the prior). Three syllables: below the four from which the
      long continuation's tree answers. Read up to six, typing gained little
      more (the tuning sentences 2425 -> 2439 keys saved, hints right 17.03%
      -> 16.86%), and a hint asked once behind four to six syllables with
      nothing before the sentence, as the cut benchmark asks, lost: 2,000
      held-out sentences 451 -> 394 hits and 1069 -> 1022 saved keys, where
      the worker's reading without a context is no better than the decoded
      page (a right typed part made wrong 33 times, a wrong one right 14)
      and the tree's continuation of a right one is. Ablation
      tab_own_reading. }
    c_char_lm_reading_syllables = 3;
    c_char_lm_reading_width = 3;
    c_char_lm_reading_prior = 1.0;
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
    { One-key completion rerank: the dictionary pool and the rerank-only
      extras (lookup_one_key_completion_extras), of which it takes the
      incumbent and the entries whose own evidence looks best
      (nc_char_lm_completion_own_order), this many in all. Twelve pool entries
      were the limit until the extras (in 7.5% of the opportunities of the
      fiction one-key dev set the target was a dictionary word outside the
      pool), 48 until 2026-12-12: a word a lexicon batch weighs anew may look
      better than the 48th entry and take its place, and that entry may have
      been the choice (the imports batch: one case of 12,796 with a context).
      The pools hold up to 76 entries; on the batch's official pools 48, 56,
      64 and 80 gave 0 / 1, 0 / 0, 0 / 0 and 0 / 0 choices that went to
      a third entry and 9458 / 10560, 9461 / 10566, 9461 / 10570 and 9461 /
      10570 hits without / with a context, 17.3 to 18.7 entries scored a group
      on average. The trainer's LTR_K is the same number. }
    c_char_lm_completion_limit = 64;
    c_char_lm_completion_pick_popularity = 1.5;
    c_char_lm_completion_pick_corpus = 0.5;
    c_char_lm_completion_pick_anchored = 120.0;
    { The features the one-key rerank computes (nc_char_lm_choose_completion);
      its tree reads the first c_one_key_gbdt_feature_count of them. }
    c_char_lm_completion_features = 26;
    { A dictionary entry of this weight or less is a tail entry (TncCharLmCompletionCandidate.tail;
      -1 for none). A lexicon batch adds words at the bottom of their key at a weight of 1 or 2,
      and 44% of the entries of weight 10 or less stood ahead of a weighted one in the pool, by
      their popularity: their place moved the pool positions of the others, they took places of
      the first call and they shortened the lead that sends the rerank to its second call. The
      trainer's TAIL_WEIGHT is the same number. }
    c_char_lm_completion_tail_weight = 20;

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
  the display score and the page position. Without a left context the choice
  is made from the context-free scores (nc_short_context_gbdt); with one it is
  made by the average of a ranker fit on choices with a context alone
  (nc_short_with_context_gbdt) and the detail ranker
  (nc_short_context_detail_gbdt) over every word. Ties keep the earlier
  candidate. Returns False when nothing was scored. }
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
    text: string; const min_probability: Double;
    const saved_letters: Integer = -1): string;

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

type
    { A reading of typed syllables and log P(reading | context). }
    TncCharLmReading = record
        text: string;
        logp: Double;
    end;

{ One syllable more of the typed syllables read by the model after context:
  each of the readings so far (previous; nothing for the first syllable)
  followed by each of the syllable's characters (chars, the dictionary's),
  the width most probable kept, best first. The characters' probabilities
  come from the rows after the readings (IncCharLmQuery), which the handle
  keeps, so a step runs only what it has not scored. False when the model
  cannot be asked or reads none of the characters. }
function nc_char_lm_extend_readings(const model: IncCharLm; const context: string;
    const previous: TArray<TncCharLmReading>; const chars: TArray<string>;
    const width: Integer; out readings: TArray<TncCharLmReading>): Boolean;

{ log P of each of chars as the next character after each of texts (a text
  '' stands for the end of the context, which then has to hold a character),
  and log P(text | context) of each text; c_char_lm_no_logp where the model
  has no answer. False when the model cannot be asked. }
function nc_char_lm_query_after(const model: IncCharLm; const context: string;
    const texts, chars: TArray<string>; out text_logp: TArray<Double>;
    out char_logp: TArray<TArray<Double>>): Boolean;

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
{ Development only: values of the Tab area's and the long repair's rules for
  a tuning run, read once from CASSOTIS_TAB_RULES as name=value pairs
  separated by commas (ext_low, ext_cost, ext_syllable, read, read_prior,
  read_longer, long_second); without the variable every rule has its
  constant. }
function nc_char_lm_tab_rule(const name: string; const default_value: Double): Double;
{ The syllables of an input the Tab worker reads itself (0: none). }
function nc_char_lm_reading_syllables: Integer;
{ The letters a typist types for text: the letters of each character's
  syllable by its heaviest reading (nc_char_syllable_letters.inc), three for
  a character the table lacks. }
function nc_char_lm_syllable_letters(const text: string): Integer;

{ Chooses the one-key completion with a gradient-boosted ranker
  (nc_one_key_completion_gbdt) that reads each entry by itself: log P(text |
  context), its dictionary evidence, general and conversation frequencies,
  length, the cost of its last character and of its untyped part, and the gain
  the context gives the entry and its typed part. The LM scores come from
  one call over the entries and their prefixes, and one more without the
  context where there is one. No feature reads another entry, so an entry that
  does not win changes no other entry's score (since 2026-12-12; before, the
  scores against the incumbent's and the entry's prefixes and extensions in the
  pool, and a lexicon batch's word that became the incumbent and lost could
  hand the choice to a third entry). The choice is the best score of the best
  tier (nc_char_lm_completion_tier) among the incumbent and the entries whose
  own evidence looks best (nc_char_lm_completion_own_order), ties to the
  earlier. typed_units is the number of typed syllables. Returns False when the
  model cannot score, leaving the incumbent in place. }
function nc_char_lm_choose_completion(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmCompletionCandidate>; const incumbent_index,
    typed_units: Integer; out best_index: Integer): Boolean;

{ The look without the LM at a completion's own evidence: the engine's n-gram
  score a character, its popularity, its corpus evidence and whether its first
  characters are a word of the typed syllables. }
function nc_char_lm_completion_pre_score(const candidate: TncCharLmCompletionCandidate): Double;

{ The entries of a rerank pool in the order the rerank takes them: the
  incumbent first, then the others by their own look
  (nc_char_lm_completion_pre_score), the tail entries behind them, the text on a
  tie. The pool is cut at c_char_lm_completion_limit of them. No entry's place
  depends on where the pool put it, so an entry that joins with a weaker look
  than the others moves no other entry out (since 2026-12-11). }
function nc_char_lm_completion_own_order(const candidates: TArray<TncCharLmCompletionCandidate>;
    const incumbent_index: Integer): TArray<Integer>;

{ The tier of a rerank entry, the lower the better; the rerank chooses within
  the best tier present. 0: the user accepted the completion more often than
  rejected it; 1: an entry the evidence leaves free; 2: a completion neither
  anchored (its first characters a word of the typed syllables) nor popular,
  a transition stitched from two words whose words need not end where the keys
  end (落|下的 for "luoxia", where the keys spell 落下); 3: a text that reads the
  keys only by taking a complete syllable as the beginning of a longer one
  (螺线管, luo xian guan, for "luoxia": the established ranker's pool holds no
  such reading, the rerank's extras from the dictionary's key range do); 4:
  rejected more often than accepted. Until 2026-12-12 these held a challenger
  back against the incumbent alone (accepted less often or rejected more often
  than the incumbent, misreading keys it reads, neither anchored nor popular
  against an anchored popular incumbent), and with them a cold specialist
  phrase against a general incumbent: against the incumbent they read the
  pool, so that a batch's word that became the incumbent changed what the
  others could win. As tiers of the entry alone (simulated over the rerank's
  choices on the official pools, seed 7, without / with a context) the
  misreading cost nothing (9539 / 10556, as with no tier), the completion
  neither anchored nor popular 7 / 3 and the cold specialist phrase 84 / 107
  cases, which went (the lexicon's vertical penalty still lowers such a
  phrase's popularity); the pairwise rules had moved -2 / +1. Tier 2 stays for
  "luoxia": the tree alone puts 落下的 (luo xia de, more often la xia de)
  above 落下帷幕 and 落霞与孤鹜齐飞 there, as tier 3 keeps 想清楚 (xiang qing)
  off "xiangqin" and 项目经理 off "xiangmujin". }
function nc_char_lm_completion_tier(const candidate: TncCharLmCompletionCandidate): Integer;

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
    { Diagnostics only: when set, receives each entry the one-key rerank
      scores (text, tier, score and features, tab-separated). }
    nc_char_lm_completion_trace: TProc<string>;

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

uses System.Generics.Collections, System.Generics.Defaults, nc_long_ablation;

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

{$I nc_char_syllable_letters.inc}

function nc_char_lm_syllable_letters(const text: string): Integer;
const
    c_unknown_letters = 3;
var
    idx, first, last, middle, code: Integer;
    found: Boolean;
begin
    Result := 0;
    for idx := 1 to Length(text) do
    begin
        code := Ord(text[idx]);
        // The second half of a pair counts with the first.
        if (code >= $DC00) and (code <= $DFFF) then
            Continue;
        first := 0;
        last := High(c_char_syllable_codes);
        found := False;
        while first <= last do
        begin
            middle := (first + last) shr 1;
            if c_char_syllable_codes[middle] = code then
            begin
                Inc(Result, c_char_syllable_letters[middle]);
                found := True;
                Break;
            end;
            if c_char_syllable_codes[middle] < code then
                first := middle + 1
            else
                last := middle - 1;
        end;
        if not found then
            Inc(Result, c_unknown_letters);
    end;
end;

var
    g_tab_rules_read: Boolean;
    g_tab_rule_names: TArray<string>;
    g_tab_rule_values: TArray<Double>;

function nc_char_lm_tab_rule(const name: string; const default_value: Double): Double;
var
    part: string;
    at, idx: Integer;
begin
    if not g_tab_rules_read then
    begin
        g_tab_rules_read := True;
        for part in GetEnvironmentVariable('CASSOTIS_TAB_RULES').Split([',']) do
        begin
            at := Pos('=', part);
            if at < 2 then
                Continue;
            g_tab_rule_names := g_tab_rule_names + [LowerCase(Trim(Copy(part, 1, at - 1)))];
            g_tab_rule_values := g_tab_rule_values + [StrToFloatDef(Trim(Copy(part, at + 1,
                MaxInt)), 0.0, TFormatSettings.Invariant)];
        end;
    end;
    Result := default_value;
    for idx := 0 to High(g_tab_rule_names) do
        if g_tab_rule_names[idx] = name then
            Exit(g_tab_rule_values[idx]);
end;

function nc_char_lm_reading_syllables: Integer;
begin
    if nc_long_ablated(la_tab_own_reading) then
        Exit(0);
    Result := Round(nc_char_lm_tab_rule('read', c_char_lm_reading_syllables));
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

function nc_char_lm_query_after(const model: IncCharLm; const context: string;
    const texts, chars: TArray<string>; out text_logp: TArray<Double>;
    out char_logp: TArray<TArray<Double>>): Boolean;
var
    query_model: IncCharLmQuery;
    head, tail: string;
    asked, query_chars, scored_texts: TArray<string>;
    next_texts: TArray<Integer>;
    logp, query_logp: TArray<Single>;
    first, size, idx, at, tail_length, budget: Integer;
    from_context: Boolean;
begin
    Result := False;
    SetLength(text_logp, Length(texts));
    SetLength(char_logp, Length(texts));
    if (model = nil) or (not model.char_lm_ready) or (Length(texts) = 0) or (Length(chars) = 0) or
        (not Supports(model, IncCharLmQuery, query_model)) then
        Exit;
    for idx := 0 to High(texts) do
        SetLength(char_logp[idx], Length(chars));
    // Without a text the characters follow the context's last character.
    from_context := (Length(texts) = 1) and (texts[0] = '');
    head := context;
    scored_texts := texts;
    if from_context then
    begin
        if head = '' then
            Exit;
        tail_length := 1;
        if (Length(head) >= 2) and (Ord(head[Length(head)]) >= $DC00) and
            (Ord(head[Length(head)]) <= $DFFF) then
            tail_length := 2;
        tail := Copy(head, Length(head) - tail_length + 1, tail_length);
        head := Copy(head, 1, Length(head) - tail_length);
        scored_texts := [tail];
    end
    else
        for idx := 0 to High(texts) do
            if texts[idx] = '' then
                Exit;
    budget := 2 + nc_char_lm_code_point_count(head);
    for idx := 0 to High(scored_texts) do
        Inc(budget, nc_char_lm_code_point_count(scored_texts[idx]));
    SetLength(next_texts, Length(scored_texts));
    for idx := 0 to High(next_texts) do
        next_texts[idx] := idx;
    first := 0;
    while first < Length(chars) do
    begin
        size := Min(c_char_lm_partial_query_chars, Length(chars) - first);
        asked := Copy(chars, first, size);
        SetLength(query_chars, size * Length(scored_texts));
        for idx := 0 to High(scored_texts) do
            for at := 0 to size - 1 do
                query_chars[idx * size + at] := asked[at];
        if (query_model.score_texts_query(head, scored_texts, Length(scored_texts), budget,
            next_texts, query_chars, size, logp, query_logp) < Length(scored_texts)) or
            (Length(query_logp) <> size * Length(scored_texts)) or
            (Length(logp) < Length(scored_texts)) then
            Exit;
        for idx := 0 to High(scored_texts) do
        begin
            if from_context then
                text_logp[idx] := 0.0
            else
                text_logp[idx] := logp[idx];
            for at := 0 to size - 1 do
                char_logp[idx][first + at] := query_logp[idx * size + at];
        end;
        Inc(first, size);
    end;
    Result := True;
end;

function nc_char_lm_extend_readings(const model: IncCharLm; const context: string;
    const previous: TArray<TncCharLmReading>; const chars: TArray<string>;
    const width: Integer; out readings: TArray<TncCharLmReading>): Boolean;
var
    texts: TArray<string>;
    text_logp: TArray<Double>;
    char_logp: TArray<TArray<Double>>;
    plain: TArray<Single>;
    found: TArray<TncCharLmReading>;
    item: TncCharLmReading;
    idx, at, place: Integer;
    base: Double;
begin
    Result := False;
    SetLength(readings, 0);
    if (model = nil) or (not model.char_lm_ready) or (Length(chars) = 0) or (width < 1) then
        Exit;
    SetLength(found, 0);
    if (Length(previous) = 0) and (context = '') then
    begin
        // The first syllable of a text: the characters themselves.
        if (model.score_texts('', chars, Length(chars), 2 + Length(chars), plain) < Length(chars)) or
            (Length(plain) < Length(chars)) then
            Exit;
        for at := 0 to High(chars) do
            if plain[at] > c_char_lm_no_logp / 2 then
            begin
                item.text := chars[at];
                item.logp := plain[at];
                found := found + [item];
            end;
    end
    else
    begin
        if Length(previous) = 0 then
            texts := ['']
        else
        begin
            SetLength(texts, Length(previous));
            for idx := 0 to High(previous) do
                texts[idx] := previous[idx].text;
        end;
        if not nc_char_lm_query_after(model, context, texts, chars, text_logp, char_logp) then
            Exit;
        for idx := 0 to High(texts) do
        begin
            base := 0.0;
            if Length(previous) > 0 then
                base := previous[idx].logp;
            for at := 0 to High(chars) do
                if char_logp[idx][at] > c_char_lm_no_logp / 2 then
                begin
                    item.text := texts[idx] + chars[at];
                    item.logp := base + char_logp[idx][at];
                    found := found + [item];
                end;
        end;
    end;
    // The width best, best first; equal ones keep their order.
    for idx := 0 to High(found) do
    begin
        place := Length(readings);
        while (place > 0) and (readings[place - 1].logp < found[idx].logp) do
            Dec(place);
        if place >= width then
            Continue;
        Insert(found[idx], readings, place);
        if Length(readings) > width then
            SetLength(readings, width);
    end;
    Result := Length(readings) > 0;
end;

function nc_char_lm_extend_continuation(const model: IncCharLm; const context,
    text: string; const min_probability: Double; const saved_letters: Integer): string;
const
    // A hint is taken when it saves this many keys beyond the key that takes it.
    c_worth_net = 2;
var
    continuer: IncCharLmContinue;
    next_model: IncCharLmNext;
    chars, next_chars: TArray<string>;
    logp, next_logp: TArray<Single>;
    next_texts: TArray<Integer>;
    current: string;
    produced, idx, saved, max_chars: Integer;
    low, cost: Double;

    // What the next character needs: while the hint is not worth taking it
    // has nothing to lose; from there on a character more risks the keys
    // the hint saves for the keys of one character.
    function least: Double;
    var
        net: Double;
    begin
        Result := min_probability;
        if (saved < 0) or (low < 0.0) then
            Exit;
        net := saved - 1;
        if net < c_worth_net then
            Result := low
        else
            Result := Max(low, net / (net + cost));
    end;
begin
    Result := '';
    if (model = nil) or (text = '') or (not model.char_lm_ready) then
        Exit;
    saved := saved_letters;
    low := nc_char_lm_tab_rule('ext_low', c_char_lm_tab_extend_low_probability);
    cost := nc_char_lm_tab_rule('ext_cost', c_char_lm_tab_extend_cost);
    if nc_long_ablated(la_tab_extend_by_gain) then
        low := -1.0;
    max_chars := c_char_lm_tab_extend_max_chars;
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
        for idx := 1 to max_chars do
        begin
            if (next_model.score_texts_next(context, [current], 1,
                2 + nc_char_lm_code_point_count(context) + nc_char_lm_code_point_count(current),
                next_texts, 1, logp, next_chars, next_logp) < 1) or (Length(next_chars) < 1) or
                (Length(next_logp) < 1) or (next_chars[0] = '') or
                (Exp(next_logp[0]) < least) then
                Break;
            Result := Result + next_chars[0];
            current := current + next_chars[0];
            if saved >= 0 then
                Inc(saved, nc_char_lm_syllable_letters(next_chars[0]));
        end;
        Exit;
    end;
    if not Supports(model, IncCharLmContinue, continuer) then
        Exit;
    produced := continuer.continue_text(context, text, max_chars, chars, logp);
    for idx := 0 to Min(produced, Min(Length(chars), Length(logp))) - 1 do
    begin
        if (chars[idx] = '') or (Exp(logp[idx]) < least) then
            Break;
        Result := Result + chars[idx];
        if saved >= 0 then
            Inc(saved, nc_char_lm_syllable_letters(chars[idx]));
    end;
end;

// The first count code points of text (all of it when it has fewer).
function code_point_head(const text: string; const count: Integer): string;
var
    idx, taken: Integer;
begin
    idx := 1;
    taken := 0;
    while (idx <= Length(text)) and (taken < count) do
    begin
        if (Ord(text[idx]) >= $D800) and (Ord(text[idx]) <= $DBFF) and
            (idx < Length(text)) and (Ord(text[idx + 1]) >= $DC00) and
            (Ord(text[idx + 1]) <= $DFFF) then
            Inc(idx);
        Inc(idx);
        Inc(taken);
    end;
    Result := Copy(text, 1, idx - 1);
end;

function nc_char_lm_choose_completion(const model: IncCharLm; const context: string;
    const candidates: TArray<TncCharLmCompletionCandidate>; const incumbent_index,
    typed_units: Integer; out best_index: Integer): Boolean;
var
    own: TArray<Integer>;
    text_at, pre_at, head_at, plain_at, plain_head_at, units_of: TArray<Integer>;
    texts, plain_texts: TArray<string>;
    logp, plain_logp: TArray<Single>;
    at_text, at_plain: TDictionary<string, Integer>;
    features: array[0..c_char_lm_completion_features - 1] of Double;
    has_context, l, pre, head, plain, head_plain, score, best_score: Double;
    count, at, k, units, candidate, tier, best_tier: Integer;
    text: string;
    found: Boolean;

    // The index of value in list (appended when new); -1 for an empty text.
    function add(const dict: TDictionary<string, Integer>; var list: TArray<string>;
        const value: string): Integer;
    begin
        if value = '' then
            Exit(-1);
        if not dict.TryGetValue(value, Result) then
        begin
            Result := Length(list);
            list := list + [value];
            dict.Add(value, Result);
        end;
    end;

    // The score of a text by its index; an empty text scores 0.
    function score_at(const values: TArray<Single>; const index: Integer): Double;
    begin
        if index < 0 then
            Result := 0.0
        else
            Result := values[index];
    end;

begin
    Result := False;
    best_index := incumbent_index;
    if (model = nil) or (Length(candidates) < 2) or (not model.char_lm_ready) then
        Exit;
    has_context := Ord(Trim(context) <> '');
    own := nc_char_lm_completion_own_order(candidates, incumbent_index);
    count := Min(c_char_lm_completion_limit, Length(own));
    // The tier precedes the score unconditionally. Filter *after* the
    // original cut, without filling vacancies or changing the tie order.
    // Training traces still need the features of every entry.
    if (count > 0) and not Assigned(nc_char_lm_completion_trace) then
    begin
        best_tier := MaxInt;
        k := 0;
        for at := 0 to count - 1 do
        begin
            candidate := own[at];
            if candidates[candidate].text = '' then
                Exit;
            tier := nc_char_lm_completion_tier(candidates[candidate]);
            if tier < best_tier then
            begin
                best_tier := tier;
                k := 0;
            end;
            if tier = best_tier then
            begin
                own[k] := candidate;
                Inc(k);
            end;
        end;
        count := k;
        if count = 1 then
        begin
            best_index := own[0];
            Exit(True);
        end;
    end;
    SetLength(text_at, count);
    SetLength(pre_at, count);
    SetLength(head_at, count);
    SetLength(plain_at, count);
    SetLength(plain_head_at, count);
    SetLength(units_of, count);
    at_text := TDictionary<string, Integer>.Create;
    at_plain := TDictionary<string, Integer>.Create;
    try
        // The entries, then their prefixes: the prefixes' tokens are the
        // entries' own, so the call runs no more of them.
        for at := 0 to count - 1 do
        begin
            text := candidates[own[at]].text;
            if text = '' then
                Exit;
            units_of[at] := Max(1, nc_char_lm_code_point_count(text));
            text_at[at] := add(at_text, texts, text);
        end;
        for at := 0 to count - 1 do
        begin
            text := candidates[own[at]].text;
            pre_at[at] := add(at_text, texts, code_point_head(text, units_of[at] - 1));
            head_at[at] := add(at_text, texts, code_point_head(text, typed_units));
        end;
        if model.score_texts(context, texts, Length(texts), 0, logp) <> Length(texts) then
            Exit;
        // Without the context: the entries and their typed parts, for the gain
        // the context gives them.
        if has_context > 0 then
        begin
            for at := 0 to count - 1 do
            begin
                text := candidates[own[at]].text;
                plain_at[at] := add(at_plain, plain_texts, text);
                plain_head_at[at] := add(at_plain, plain_texts, code_point_head(text, typed_units));
            end;
            if model.score_texts('', plain_texts, Length(plain_texts), 0, plain_logp) <>
                Length(plain_texts) then
                Exit;
        end;
        found := False;
        best_score := 0.0;
        best_tier := 0;
        for at := 0 to count - 1 do
        begin
            candidate := own[at];
            units := units_of[at];
            l := score_at(logp, text_at[at]);
            pre := score_at(logp, pre_at[at]);
            head := score_at(logp, head_at[at]);
            plain := l;
            head_plain := head;
            if has_context > 0 then
            begin
                plain := score_at(plain_logp, plain_at[at]);
                head_plain := score_at(plain_logp, plain_head_at[at]);
            end;
            features[0] := l;
            features[1] := l / units;
            features[2] := l - head;
            features[3] := candidates[candidate].word_frequency / 100.0;
            features[4] := Ln(1 + Max(0, candidates[candidate].weight));
            features[5] := Ln(1 + Max(0, candidates[candidate].popularity_prior));
            features[6] := candidates[candidate].corpus_score / 1000.0;
            features[7] := units;
            features[8] := units - typed_units;
            features[9] := candidates[candidate].engine_lm_score / 1000.0;
            features[10] := Ord(candidates[candidate].prefix_anchored);
            features[11] := Ln(1 + Max(0, candidates[candidate].source_count));
            features[12] := l * has_context;
            features[13] := candidates[candidate].conversation_frequency / 100.0;
            features[14] := 0.0;
            features[15] := (l - plain) * has_context;
            features[16] := (l - plain) / units * has_context;
            features[17] := has_context;
            features[18] := (head - head_plain) * has_context;
            features[19] := typed_units;
            features[20] := l - pre;
            features[21] := 0.0;
            features[22] := head;
            if units > typed_units then
                features[23] := (l - head) / (units - typed_units)
            else
                features[23] := 0.0;
            features[24] := plain;
            features[25] := plain - head_plain;
            score := nc_one_key_gbdt_score(features);
            tier := nc_char_lm_completion_tier(candidates[candidate]);
            if Assigned(nc_char_lm_completion_trace) then
            begin
                text := candidates[candidate].text + #9 + IntToStr(tier) + #9 +
                    FloatToStr(score, TFormatSettings.Invariant);
                for k := 0 to High(features) do
                    text := text + #9 + FloatToStr(features[k], TFormatSettings.Invariant);
                nc_char_lm_completion_trace(text);
            end;
            if (not found) or (tier < best_tier) or ((tier = best_tier) and (score > best_score)) then
            begin
                found := True;
                best_index := candidate;
                best_score := score;
                best_tier := tier;
            end;
        end;
        Result := found;
    finally
        at_text.Free;
        at_plain.Free;
    end;
end;

function nc_char_lm_completion_pre_score(const candidate: TncCharLmCompletionCandidate): Double;
begin
    Result := (candidate.engine_lm_score / Max(1, nc_char_lm_code_point_count(candidate.text))) +
        c_char_lm_completion_pick_popularity * Max(0, candidate.popularity_prior) +
        c_char_lm_completion_pick_corpus * Max(0, candidate.corpus_score) +
        c_char_lm_completion_pick_anchored * Ord(candidate.prefix_anchored);
end;

function nc_char_lm_completion_own_order(const candidates: TArray<TncCharLmCompletionCandidate>;
    const incumbent_index: Integer): TArray<Integer>;
var
    looks: TArray<Double>;
    idx, at, count, first: Integer;

    // a goes before b: not a tail entry before a tail entry, then the better
    // look, then the text.
    function before(const a, b: Integer): Boolean;
    begin
        if candidates[a].tail <> candidates[b].tail then
            Exit(candidates[b].tail);
        if looks[a] <> looks[b] then
            Exit(looks[a] > looks[b]);
        Result := CompareStr(candidates[a].text, candidates[b].text) < 0;
    end;

begin
    SetLength(Result, Length(candidates));
    SetLength(looks, Length(candidates));
    count := 0;
    if (incumbent_index >= 0) and (incumbent_index < Length(candidates)) then
    begin
        Result[0] := incumbent_index;
        count := 1;
    end;
    first := count;
    for idx := 0 to High(candidates) do
        looks[idx] := nc_char_lm_completion_pre_score(candidates[idx]);
    for idx := 0 to High(candidates) do
    begin
        if idx = incumbent_index then
            Continue;
        at := count;
        while (at > first) and before(idx, Result[at - 1]) do
        begin
            Result[at] := Result[at - 1];
            Dec(at);
        end;
        Result[at] := idx;
        Inc(count);
    end;
    SetLength(Result, count);
end;

function nc_char_lm_completion_tier(const candidate: TncCharLmCompletionCandidate): Integer;
begin
    if candidate.feedback_count > candidate.feedback_reject_count then
        Result := 0
    else if candidate.feedback_reject_count > candidate.feedback_count then
        Result := 4
    else if candidate.misreads_typed_keys then
        Result := 3
    else if (not candidate.prefix_anchored) and (candidate.popularity_prior <= 0) then
        Result := 2
    else
        Result := 1;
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
    plain, plain1, plain2, log_weight, log_display: TArray<Double>;
    prefix: string;
    plain_lead: Double;
    // The choice with the context by the average of the context tree and the
    // detail tree over every word (the call made for every group).
    use_joint: Boolean;
    skip: Boolean;
    both: IncCharLmPlainAndContext;
    have_plain, have_context: Boolean;
    context_logp: TArray<Single>;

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
        detail_best, incumbent_second: Integer;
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
        Result := -1;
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
            if (Result < 0) or (score > best_score) then
            begin
                if Result >= 0 then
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
            // The average of the context tree and the detail tree decides
            // (2026-12-12): no switch, whose margin was measured against the
            // context tree's own choice, so that a word that does not win
            // moves no other word's standing. Else (ablated) keep
            // the established choice unless the paired evidence gives the
            // joint ranker a clear lead. No extra neural inference.
            detail_best := -1;
            joint_best := -MaxDouble;
            for at := 0 to count - 1 do
            begin
                joint_score := 0.5 * (original_scores[at] + detail_scores[at]);
                if (detail_best < 0) or (joint_score > joint_best) then
                begin
                    joint_best := joint_score;
                    detail_best := at;
                end;
            end;
            if use_joint or
                (joint_best - 0.5 * (original_scores[Result] + detail_scores[Result]) >= 0.25) then
            begin
                Result := detail_best;
                for at := 0 to count - 1 do
                    original_scores[at] := 0.5 * (original_scores[at] + detail_scores[at]);
            end;
        end;
        second_index := -1;
        if count < 3 then
            Exit;
        for at := 0 to count - 1 do
            if candidates[at].user then
                Exit;
        for at := 0 to count - 1 do
            if (at <> Result) and ((second_index < 0) or
                (original_scores[at] > original_scores[second_index])) then
                second_index := at;
        // Promoting another winner leaves the old leader in slot two.
        // If the leader stays, the incumbent of that slot is entry one.
        incumbent_second := 0;
        if Result = 0 then
            incumbent_second := 1;
        if (second_index <= 0) or
            (original_scores[second_index] - original_scores[incumbent_second] < c_second_slot_lead) then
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
    // A trace observes the same decision as typing, including the runner-up.
    use_joint := (context <> '') and not nc_long_ablated(la_short_context_always);
    // The context-free scores: known already, or computed in the run that
    // scores the texts after the context as well, where the model can (one
    // graph run instead of two, the same scores; 2026-12-17).
    have_plain := False;
    have_context := False;
    if use_joint and Supports(model, IncCharLmPlainAndContext, both) then
    begin
        if both.cached_plain_scores(texts, logp) and (Length(logp) = Length(texts)) then
            have_plain := True
        else if both.score_texts_plain_and_context(context, texts, logp, context_logp) and
            (Length(logp) = Length(texts)) and (Length(context_logp) = Length(texts)) then
        begin
            have_plain := True;
            have_context := True;
        end;
    end;
    if not have_plain and (model.score_texts('', texts, Length(texts), 0, logp) <> Length(texts)) then
        Exit;
    SetLength(plain, count);
    SetLength(plain1, count);
    SetLength(plain2, count);
    for idx := 0 to count - 1 do
    begin
        plain[idx] := logp[slots[idx][0]];
        plain1[idx] := logp[slots[idx][1]];
        plain2[idx] := logp[slots[idx][2]];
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
    if not use_joint then
        best_index := choose(False, plain_lead);
    // With a context the call is made for every group, and the average of the
    // context tree and the detail tree chooses among all of its words
    // (2026-12-12). Every feature the trees read is a word's own or against
    // the page's first word, so a word that does not win moves no other
    // word's standing. Until 2026-12-10 the context-free view decided at a
    // lead of c_char_lm_short_plain_lead over the next word and saved the
    // call: a word added below the others that came within that lead sent the
    // choice to the call, where a third word could win (the insertion test of
    // tools/short_tree_replay.py, 7 and 5 official groups). From 2026-12-10
    // the call was made among the words within that lead of the view's best
    // alone; that kept the context from choosing a word further behind, and
    // the official short set lost 28 of its first two with a context
    // (MODEL_CONSOLIDATION_EXECUTION.md section 30.2).
    if context = '' then
        Exit(True);
    if not use_joint and (plain_lead >= c_char_lm_short_plain_lead) then
        Exit(True);
    // The page's first word without the call where the context-free view
    // leads with it by c_char_lm_short_skip_lead. A trace still makes the
    // call, so that it holds every group, and keeps the same choice.
    skip := use_joint and not nc_long_ablated(la_short_context_skip) and
        (choose(False, plain_lead) = 0) and (plain_lead >= c_char_lm_short_skip_lead);
    best_index := 0;
    second_index := -1;
    if skip and not Assigned(nc_char_lm_short_trace) then
        Exit(True);
    if have_context then
        logp := context_logp
    else if model.score_texts(context, texts, Length(texts), 0, logp) <> Length(texts) then
        Exit;
    best_index := choose(True, plain_lead);
    if skip then
    begin
        best_index := 0;
        second_index := -1;
    end;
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
