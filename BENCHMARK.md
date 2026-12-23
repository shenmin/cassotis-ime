# Cassotis Corpus Benchmarks

Cassotis publishes four fixed corpus benchmarks: the Long Sentence Benchmark-16300, the Short-word Context Benchmark-65000, the One-key Completion Context Benchmark-12831, and the Long-sentence One-key Completion Benchmark-16300. They track decoding quality and engine performance across releases as reproducible measurements instead of relying only on hand-picked examples.

## Shared Corpus Source

All four benchmarks are derived from the developer's own novel, [**Elegance in Timelessness**](https://www.qidian.com/book/1037259117/) (Chinese title: [**永恒的舞动**](https://www.qidian.com/book/1037259117/)).

Benchmark-16300 fixes 16,300 eligible sentences, while Benchmark-65000 fixes 65,000 short-word occurrences. The short-word completion benchmark derives 12,831 incremental completion opportunities from the same short-word cases. The long-sentence completion benchmark reuses the long-sentence corpus to derive 16,300 near-tail opportunities. Benchmark cases are kept separate from the corresponding model-training data.

From `v2.2.0`, 43 case readings in which the generated Pinyin took the wrong reading of a polyphonic character are corrected: 38 long-sentence cases (for example 重新编译 had been typed as `zhongxin`, 似曾相识 as `shiceng`, 一模一样 as `yimo`) and 5 short-word cases, which the two completion benchmarks reuse. Earlier versions were measured on the uncorrected cases.

After `v2.2.0`, a second correction reads every case word by its meaning in its context, against the lexicon's readings: 217 short-word cases (the adverbial 地 typed `di` is now `de`, as in 轻轻地 and 耐心地; 看似 had been typed as `kanshi`, 微调 as `weidiao`, 重置 as `zhongzhi`, 长的 in 相当长的 as `zhangde`) and 51 long-sentence cases (了解 as `lejie`, 重新 as `zhongxin`, 喜怒哀乐 as `xinuaiyue`, 出差 as `chucha`). `v2.2.0` and earlier versions were measured before it; the README tables give `v2.2.0` both ways, re-measured on the corrected cases (regular values) and as published (italic values).

After `v2.10.0`, a third correction reads 一行 by its meaning: 一行人, a party, is `yixing`, and a line, as in 每一行, is `yihang`. Five long-sentence cases and four short-word cases change, and the contested subset keeps its 11,685 cases. `v2.10.0` and earlier versions were measured before it.

After `v2.12.0`, a fourth correction types the erhua 儿 as `er`, as standard Pinyin writes it (那会儿 as `nahuier`), instead of the bare `r` with which the lexicon keys erhua words (`nahuir`): 19 long-sentence cases, which the long completion benchmark reuses, and one document-replay case change. `v2.12.0` and earlier versions were measured before it.

## Shared Accuracy Equivalence Rule

The following rule applies to visible-candidate accuracy metrics in the long-sentence and short-word context suites, including `Top1`, `Top2`, other reported `TopN` values, and the short-word `Contested` metrics. Starting with `v1.30.0`, it also applies to the Long-sentence One-key Completion Benchmark-16300 hit, whole-sentence hit, and visible-prefix metrics:

- `他` and `她` are treated as equivalent only when they occur at the same character positions, because the benchmark Pinyin query cannot distinguish them.
- `它`, all other homophones, missing or additional characters, and every other textual difference remain distinct.
- The rule changes only offline pass/fail scoring. It does not rewrite candidate text or alter candidate generation, ranking, latency, or user-dictionary behavior.
- Raw-pool and Oracle recall scoring retains strict character equality so that the target label cannot influence search behavior. It is therefore not directly comparable with equivalence-aware visible `TopN` metrics.

This equivalence rule applies to benchmark results starting with `v1.11.0`. Results for `v1.10.0` and earlier releases used strict character equality and should be rescored before direct comparison with `v1.11.0` or later results.

For the Long-sentence One-key Completion Benchmark-16300, the rule starts with `v1.30.0`, recorded as completion scope `predictive_continuations_v2`. Results for `v1.29.0` and earlier used strict equality (`predictive_continuations_v1`). Scoring does not affect which completion is displayed, so saved result rows can be rescored exactly with `tools/rescore_long_completion_predictions.py`.

## Shared Model Configuration

Starting with `v1.30.0`, all four suites load the same models that the Host deploys, so the results match the input method users actually run. What that set contains has changed:

- `v1.29.0` and earlier: the Short-word Context Benchmark loaded only the short-word context reranker, and the One-key Completion Context Benchmark loaded no neural model.
- `v1.30.0` and `v1.31.0`: the shared character-level language model, together with the long-sentence models of the time (the Pinyin-conditioned candidate generator, the local-repair models, the Pinyin-conditioned scorer that reranked complete candidates, and the constrained local-completion ranker and generator). The language model reranks long-sentence and short-word candidates and takes part in choosing long-sentence one-key continuations; `v1.31.0` also uses it to choose short-word one-key completions and, in long-sentence one-key completion, to score candidates that complete the word cut by the end of the input, to propose next characters, and to choose the tail word of the exact-tail fallback. The short-word context reranker is no longer shipped from `v1.30.0`.
- From `v2.0.0`: one character-level language model and no other neural model. It scores complete long-sentence candidates and rewrites the settled long-sentence result against the typed syllables, chooses among short-word candidates with and without left context, reranks short-word one-key completions, and weighs long-sentence one-key continuations on its own, extending the chosen continuation by up to three characters while it is confident. The candidate generator, the local-repair models, the Pinyin-conditioned scorer and the local-completion models are no longer shipped. The dictionary snapshot carries the tables built with it, among them the short-word promotion table.

Keep these changes in mind when comparing across versions.

## Long Sentence Benchmark-16300

### Corpus Scale and Case Construction

Benchmark-16300 contains 16,300 eligible sentences extracted from the novel in a fixed order. Its cases are constructed as follows:

- Split the novel text by punctuation and line breaks.
- Ignore sentences containing English letters.
- Ignore sentences shorter than the configured minimum CJK length.
- Convert each complete sentence to Pinyin with the benchmark reverse-Pinyin builder.
- Feed the complete Pinyin query to the engine and dictionary version under test.

### Accuracy Scoring

- A case is a `Top1` pass when the first complete candidate matches the original sentence under the shared scoring rule above.
- A case is a `Top2` pass when either of the first two complete candidates matches the original sentence under the shared scoring rule above.

### Accuracy and Latency Modes

- Accuracy runs use deterministic-work mode: normal search paths do not stop on wall-clock time and remain bounded by fixed beam, state, edge, candidate, and work limits. Changes in machine load therefore do not change normal candidate generation.
- Latency runs use production mode: fixed work limits are the primary boundary, with wider emergency wall-clock ceilings retained to prevent unacceptable stalls on malformed long Pinyin or slower machines.
- Both modes load the same deployed models as the Host (from `v2.0.0`, the one character-level language model). A missing or incomplete runtime is an error rather than a silent fallback; disabling it is reserved for explicitly labelled diagnostic runs.
- The two measurements are run separately. Earlier releases could use an eight-slice runner to accelerate accuracy evaluation, never for latency. From `v2.0.0` every suite runs as a single process on an otherwise idle machine: a language-model call keeps the Host's 100 ms deadline and a result that arrives late is dropped, so runners working side by side change results as well as timings.

### Latency Protocol

Long-sentence latency values measure engine-only full-query decoding:

- Process the fixed 16,300 cases serially in one runner process and in corpus order.
- Use a snapshot of the simplified base dictionary selected for the tested release and disable the user dictionary by default.
- Reset the engine composition state before each case while retaining the same dictionary connection and runtime caches for the complete run.
- Assign the complete Pinyin query in one operation, then generate and read the candidate list.
- Measure from immediately before query assignment until candidate retrieval finishes.
- Exclude process startup, dictionary opening, reverse-Pinyin conversion, report writing, TSF integration, candidate-window rendering, real keystrokes, and inter-key timing.

## Short-word Context Benchmark-65000

### Corpus Scale and Case Construction

Benchmark-65000 measures word-by-word input with preceding text and uses the same novel text as the long-sentence benchmark as its source:

- Deterministically segment each sentence and normalize the result into two- to four-character units that represent ordinary short-word input habits.
- Admit only manually reviewed lexical units and exclude novel-specific proper nouns, so the benchmark measures general input behavior rather than memorization of story-specific names.
- Treat each eligible occurrence as one case and preserve the sentence prefix that a user would already have committed before typing that unit.
- Convert the target unit to Pinyin independently, with reviewed overrides for ambiguous readings.
- Keep cases in source-text order and freeze the first 65,000 eligible occurrences as Benchmark-65000.
- Evaluate with a snapshot of the selected simplified dictionary; user-dictionary ranking is disabled by default.

The frozen set contains 55,712 cases with usable left context and 9,288 sentence-initial cases without left context.

### Accuracy and Contested Scoring

- A case is a `Top1` pass when the first exact candidate matches the target unit under the shared scoring rule above.
- A case is a `Top2` pass when either of the first two exact candidates matches the target unit under the shared scoring rule above.
- `Contested` is the 11,685-case subset (11,728 before the second correction) in which the same Pinyin query maps to at least two target words in the corpus. `Contested Top1` and `Contested Top2` isolate the cases where left context is most useful for disambiguation.
- Short-word results use the context-enabled benchmark.

### Latency Protocol

Short-word latency values measure engine-only candidate retrieval for the context-enabled track:

- Process all 65,000 cases serially in one runner process and in fixed corpus order.
- Reset the engine before each query while retaining the same dictionary connection and runtime caches.
- Install the already committed sentence prefix before timing, assign the complete target Pinyin query, and stop timing after candidate retrieval.
- Exclude corpus segmentation, Pinyin generation, process startup, dictionary opening, report writing, TSF integration, candidate-window rendering, real keystrokes, and inter-key timing.

## One-key Completion Context Benchmark-12831

### Case Construction and Scoring

The completion benchmark reuses the frozen Benchmark-65000 cases and their left context to measure one-key continuation before the target word has been fully typed:

- Evaluate only targets containing at least three complete Pinyin syllables.
- Starting after two syllables, advance one syllable at a time and stop before the complete Pinyin. Each intermediate state is one completion opportunity.
- For example, the target `往常一样` is queried at both `wangchang` and `wangchangyi`.
- The complete 65,000-source corpus deterministically produces 12,831 opportunities, hence the name One-key Completion Context Benchmark-12831.
- Use the simplified base-dictionary snapshot for the tested release, disable the user dictionary, and enable left context.
- Read only the single completion that the UI would display. It is a hit only when it strictly equals the corpus target; the `他`/`她` equivalence rule is not applied.

The benchmark records five metrics that are straightforward to interpret across releases:

- `Completion Hit`: correct completions divided by all 12,831 opportunities; this is the primary quality metric.
- `Avg Keys Saved`: average net keystrokes saved by each correct completion, after charging one keystroke for accepting it.
- `Stability`: when the previous completion remains compatible after another syllable is typed, the proportion for which the displayed completion remains unchanged.
- `Keystroke P95`: 95% of keystrokes return their completion within this many milliseconds; this is what typing waits for.
- `Final P95`: 95% of opportunities show their final completion within this many milliseconds, including an asynchronous language-model rerank that changes the displayed completion.

Because each corpus position has only one reference target, a different but linguistically valid completion is still scored as a miss.

### Latency Protocol

Latency covers dictionary lookup, context/language-model scoring, completion selection, and hysteresis only. It excludes process and dictionary cold start, TSF/host communication, candidate-window rendering, real inter-key timing, and learning writes after acceptance. The engine is reset before each source case; adjacent prefixes of the same target are processed consecutively, while the dictionary connection and runtime caches remain open for the complete run.

From `v1.31.0`, the language-model rerank of the completion runs asynchronously in the Host, off the keystroke path: the completion chosen by dictionary ranking is shown on the keystroke, and the rerank may replace it shortly afterwards. `Keystroke P95` excludes the rerank. `Final P95` adds the rerank time to an opportunity only when the rerank changes the displayed completion. Releases before `v1.31.0` have no asynchronous rerank, so both values are the same.

## Long-sentence One-key Completion Benchmark-16300

### Case Construction and Scoring

This benchmark measures whether one-key completion can extend a partially decoded long sentence, instead of inferring completion quality from the unrelated long-sentence candidate-ranking score:

- Reuse all 16,300 fixed long-sentence cases and their reviewed full Pinyin queries.
- Leave the final four complete Pinyin syllables untyped while retaining at least the first four syllables as the visible composition prefix.
- Decode that prefix in deterministic-work mode with the same models used by the Host.
- Run the same asynchronous continuation as the Host when the static layer requests refinement (the constrained local-completion models up to `v1.31.0`, the character-level language model from `v2.0.0`), apply the same confidence, timeout, and exact-path validation, then read only the single settled completion that the UI would display.
- Count a local-continuation hit when the displayed result extends the intended typed prefix and the whole displayed text remains a prefix of the reference sentence, both under the shared `他`/`她` rule from `v1.30.0`. The completion may stop after the next one to three local words; it does not have to reproduce the rest of the sentence in one step.
- Disable the user dictionary and external document context, and use a snapshot of the simplified base dictionary selected for the tested release.
- Query the immediately preceding syllable boundary before the scored query to measure whether a compatible completion remains stable as typing continues.

The public report uses four metrics suited to direct cross-version comparison under the current protocol:

- `Local Completion Hit`: correct local continuations divided by all 16,300 opportunities.
- `Predictive Prompt Coverage`: opportunities where a predictive completion was displayed, divided by all opportunities. Exact-word joins that only convert already typed Pinyin are excluded from prediction coverage and prediction misses.
- `Total Keys Saved`: net keys saved across all correct local-continuation hits after charging one key for each acceptance.
- `P95`: 95% of visible completion queries finish within this many milliseconds.

The detailed report additionally retains average keys saved per hit, incremental stability, wrong-prompt counts, whole-sentence hits, and internal-pool Oracle ranks for attribution. Oracle ranks keep strict character equality. Incremental stability is not published as a primary comparison because its eligible denominator depends on the prompts produced by each version and can be very small. Because the corpus supplies one reference, a plausible continuation with different wording still counts as a miss.

This benchmark asks once, at a complete syllable and with nothing before the sentence, and a wrong prompt costs it nothing. After `v2.10.0`, where the typed letters are a syllable that also begins longer ones (`xi` of `xin` and `xing`), the completion area may show the character of a longer syllable when the language model expects the syllable to go on; at the complete syllables where this benchmark asks, such a prompt is always a miss. This shows here as a slightly lower `Local Completion Hit` and `Total Keys Saved`. Typed key by key, half of the keys at such letters are inside a longer syllable; what the prompt does to typing is measured by the Tab Typing Benchmark-1018 below.

### Latency Protocol

The dictionary and runtime models are loaded and warmed before scored cases begin. Latency starts immediately before assigning the scored Pinyin prefix and includes long-sentence decoding, exact/transition lookup, language-model scoring, hysteresis, local correction during final candidate readback, and accepted continuation-model refinement. Continuation-model work that abstains or times out is asynchronous and does not delay the visible static result, so it is not added to visible latency. The measurement excludes process and model cold start, the preceding stability probe, report output, TSF-to-Host IPC, rendering, real inter-key timing, and learning writes. The engine is reset before every source sentence while dictionary connections, model sessions, and runtime caches remain open for the complete run.

## Tab Typing Benchmark-1018

### Case Construction and Scoring

The two one-key completion benchmarks ask for one hint at one place: after whole syllables, and without the text before the sentence. Typing shows a hint after every key, two keys in three inside a syllable, with the document's text before the input, and the input begins again behind every commit. This benchmark types sentences key by key and uses the completion area as a typist would:

- The cases are every sixteenth of the 16,300 fixed long sentences from the eighth on, 1,018 sentences, each with the novel's own text before it: up to 1,024 characters, as the text service reports the text before a composition.
- Each letter of a sentence's reviewed full Pinyin is one key through the engine's key path. After every key the completion area is settled as the Host settles it: the immediate hint, the asynchronous one-key rerank and the asynchronous continuation, with the same models.
- A hint is right when the displayed text is a beginning of the sentence, under the shared `他`/`她` rule, and goes beyond the characters whose syllables are typed in full; inside a syllable it has to give at least the character being typed.
- The typist takes a right hint with the completion key when that saves two keys or more beyond the key itself. The key commits the hint, the text before the input then ends with it, and the rest of the sentence is typed as a new composition. What is left at the end of a sentence is committed with one more key.
- The user dictionary is disabled, so nothing typed earlier is remembered; the search runs in deterministic-work mode and no asynchronous result is dropped for being late. A snapshot of the simplified base dictionary of the tested release is used.

The public report uses five columns:

- `Keys Saved`: the keys of typing every letter and one commit key a sentence, less the keys the typist needed, divided by the former.
- `Hints Right`: the right hints divided by the hints shown, over the keys before a sentence's last one (what follows a sentence cannot be judged). Exact-word joins that only convert typed Pinyin are no hints here either.
- `Tabs`: how often the typist took a hint.
- `Key P95` and `Hint P95`: see the latency protocol.

A typist who takes every right hint that pays and never a wrong one is the upper end of what the hints are worth; `Hints Right` says how much noise comes with them. The two have to be read together. Nor is `Keys Saved` typing speed: the time to read a hint, to pass over a wrong one and to correct a slip is not counted.

Diagnostic modes are not part of the official table: one gives the run a fresh user dictionary and types the text between two cases as well (not measured), which amounts to writing the whole novel in order and measures what the engine remembers of typed text; another lets the typist take a hint's first word where the whole hint is wrong and that word is right.

### Latency Protocol

Both latencies start immediately before a key is handed to the engine. `Key` ends when the page of candidates has been read; `Hint` ends when the completion area is settled, which includes the asynchronous work that the Host runs off the keystroke path. Model loading, report output, TSF-to-Host IPC, rendering and real inter-key timing are excluded. The engine is reset before every sentence while dictionary connections, model sessions and runtime caches stay open.

## Fuzzy Pinyin and Typo Variants

Two variants measure input typed otherwise than the reviewed Pinyin. They reuse the cases, runners, scoring and latency protocols of the long-sentence and short-word benchmarks above; only the Pinyin of a case changes, and a case is still judged against the original text.

- **Fuzzy Pinyin** (`Long Sentence Benchmark-16300 Fuzzy`, `Short-word Context Benchmark-65000 Fuzzy`): someone who turns fuzzy Pinyin on does not tell some sounds apart and types either spelling. A case's characters are aligned to its Pinyin, and each syllable that one of the seven most commonly enabled rules reaches (`z`/`zh`, `c`/`ch`, `s`/`sh`, `l`/`n`, `an`/`ang`, `en`/`eng`, `in`/`ing`) takes the other spelling with probability 0.3, decided by a hash of the case's text, the syllable's place and the rule, so the same file comes out every time. A respelled syllable has to be one that some character reads, and a respelling that would let the letters around it read as syllables in more ways is not made. The engine runs with the same seven rules enabled. 14.0% of the long sentences' syllables are respelled (12,716 of 16,300 sentences hold one) and 14.6% of the short words' (18,099 of 65,000 cases).
- **Typo** (`Long Sentence Benchmark-16300 Typo`): each sentence gets one typo of a typist, its kind and place decided by a hash of the sentence: a key next to the right one on a QWERTY keyboard instead of it, a key left out, a neighbouring key typed before or after the right one, or two neighbouring different letters typed the other way round (4,077, 4,117, 4,139 and 3,967 sentences). Fuzzy Pinyin stays off. About 30% of these typos still leave letters that read as syllables (a key left out of `xian` gives `xia`); no input method can tell such a typo from what was meant, and those cases measure what the language model makes of the other reading.

The case files are `tests/cases/fuzzy_pinyin/` and `tests/cases/typo/`, made from the cases of the fourth reading correction. Their results are not part of the README's results tables: a variant's run is compared with a regular run of the same version and dictionary, which is the reference for what the variant costs.

## Latency Statistics

Latency columns are reported in milliseconds:

- `Mean`: arithmetic mean of all per-query decode times.
- `P50`: nearest-rank median; 50% of measured queries complete at or below this value.
- `P95`: nearest-rank 95th percentile; 95% of measured queries complete at or below this value.
- `Max`: largest per-query decode time in the run.

Except for the Tab typing benchmark, these values quantify complete-query engine performance and long-tail cost and are not incremental keystroke-to-display latency; the two latencies of the Tab typing benchmark are taken per key, on the engine's side only. None of them may be presented as end-to-end typing latency. Comparisons are meaningful only when the machine, operating system, power profile, release build settings, corpus order, and dictionary snapshot are controlled. From `v2.0.0` the language model runs on one thread per processor core (at least four, at most eight), so latency also depends on the number of cores.

## Result Publication

Version-specific results for the five benchmarks appear in [README.md](README.md). The short-word completion benchmark begins with `v1.15.0`, the Tab typing benchmark with `v2.10.0` as its baseline. Long-sentence completion results through `v1.17.0` used the legacy whole-sentence exact criterion; the local-continuation criterion starts with the next formally evaluated release and is not backfilled. This document defines their shared source, case construction, accuracy scoring, and latency protocols.

## Notes

The benchmarks are expected to evolve with the IME. Future benchmark variants may use larger or differently distributed corpora, but their names should include the case count or another clear suffix. Every published result should record the engine and dictionary versions, runner behavior, latency mode, and scoring method so comparisons remain interpretable.
