unit nc_types;

interface

const
    c_markdown_punctuation_ascii_symbols = '-#*+_=`~[]<>|@';
    c_default_candidate_font_name = 'Microsoft YaHei UI';
    c_min_candidate_font_size = 7;
    c_default_candidate_font_size = 12;
    c_max_candidate_font_size = 18;
    c_candidate_font_layout_reference_size = 10;
    c_candidate_font_size_level_count = 11;
    c_default_candidate_font_size_level = 5;
    // Preserve every legacy 7..13 value while extending the top end by four steps.
    c_candidate_font_size_levels: array[0..c_candidate_font_size_level_count - 1]
        of Integer = (7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18);
    c_default_candidate_page_size = 9;
    c_min_candidate_page_size = 3;
    c_max_candidate_page_size = 9;
    c_default_candidate_color_scheme = 0;
    c_min_candidate_color_scheme = 0;
    c_max_candidate_color_scheme = 10;
    // Catalogue coverage is selectable by exact input, not predictive evidence.
    c_completion_layer_exact_only_specialist = 4;

type
    TncFuzzyPinyinRule = (
        fpr_z_zh,
        fpr_c_ch,
        fpr_s_sh,
        fpr_l_n,
        fpr_f_h,
        fpr_r_l,
        fpr_an_ang,
        fpr_en_eng,
        fpr_in_ing,
        fpr_ian_iang,
        fpr_uan_uang
    );
    TncFuzzyPinyinRules = set of TncFuzzyPinyinRule;

    // cs_wubi: an entry of the Wubi 86 code table (the Wubi/pinyin mixed
    // scheme); it commits as typed and teaches nothing. cs_emoji: an emoji
    // after its word (nc_emoji), the same; the window draws it in colour.
    TncCandidateSource = (cs_rule, cs_user, cs_quick_input, cs_wubi, cs_emoji,
        cs_custom_phrase);
    TncCandidateDisplayKind = (cdk_default, cdk_lm_compound, cdk_sentence_prefix);
    TncLogLevel = (ll_debug, ll_info, ll_warn, ll_error);

    TncCandidate = record
        text: string;
        comment: string;
        score: Integer;
        source: TncCandidateSource;
        has_dict_weight: Boolean;
        dict_weight: Integer;
        fuzzy_cost: Integer;
        fuzzy_rules: TncFuzzyPinyinRules;
        display_kind: TncCandidateDisplayKind;
    end;

    TncCandidateList = array of TncCandidate;

    // Where the text before the input that ranks the candidates comes from
    // (shown in debug mode): a prefix of this input already chosen, the text
    // before the caret that the application reports, or text this session
    // committed.
    TncLeftContextSource = (
        lcs_none,
        lcs_segment,
        lcs_document,
        lcs_session
    );

    TncOneKeyCompletionSource = (
        okcs_none,
        okcs_user_exact,
        okcs_base_exact,
        okcs_transition,
        okcs_long_transition,
        okcs_long_neural,
        okcs_document_copy,
        okcs_exact_tail_fallback,
        okcs_custom_phrase,
        // A word of the Wubi table whose code goes on from the keys typed
        // (the Wubi/pinyin mixed scheme). Appended last.
        okcs_wubi,
        // An address being typed completed with a common mail domain or host
        // suffix (nc_address_input). Appended last.
        okcs_address,
        // What the user typed before goes on from the text typed
        // (nc_typed_memory). Appended last.
        okcs_typed_memory,
        // A syllable still being typed: the character the language model
        // takes its letters for, and what follows it. Appended last.
        okcs_syllable_completion,
        // The Tab area of u mode opening the symbol picker (an action, no text).
        // Appended last; name it in tests/nc_tab_typing_runner.dpr as well.
        okcs_symbol_panel
    );

    TncOneKeyCompletion = record
        text: string;
        full_pinyin: string;
        path_text: string;
        weight: Integer;
        popularity_prior: Integer;
        corpus_score: Integer;
        document_score: Integer;
        source_count: Integer;
        path_score: Integer;
        vertical_penalty: Integer;
        vertical_layer_kind: Integer;
        has_popularity_prior: Boolean;
        feedback_count: Integer;
        feedback_reject_count: Integer;
        prefix_anchored: Boolean;
        anchor_text: string;
        suffix_text: string;
        anchor_path: string;
        source: TncOneKeyCompletionSource;
        // A Tab answer that goes on from a phrase the short-phrase gate kept
        // off the page: it gives way to a word of the dictionary's.
        pieced: Boolean;
    end;

    TncOneKeyCompletionList = array of TncOneKeyCompletion;

    TncLongOneKeyCompletion = record
        anchor_text: string;
        anchor_path: string;
        suffix_pinyin: string;
        suffix_text: string;
        suffix_path: string;
        evidence: Integer;
        source_count: Integer;
        feedback_count: Integer;
        feedback_reject_count: Integer;
    end;

    TncLongOneKeyCompletionList = array of TncLongOneKeyCompletion;

    TncExactTextPath = record
        valid: Boolean;
        text: string;
        full_pinyin: string;
        path_text: string;
        weight: Integer;
        segment_count: Integer;
        unit_count: Integer;
    end;

    TncOneKeyCompletionCompetitionEvidence = record
        context_width: Integer;
        text: string;
        full_pinyin: string;
        evidence_score: Integer;
        occurrence_count: Integer;
        source_count: Integer;
    end;

    TncOneKeyCompletionCompetitionEvidenceList =
        array of TncOneKeyCompletionCompetitionEvidence;

    TncOneKeyCompletionPairAudit = record
        available: Boolean;
        context_width: Integer;
        decision: Integer;
        keep_count: Integer;
        switch_count: Integer;
        confidence_milli: Integer;
    end;

    TncPairPathEvidence = record
        encoded_path: string;
        query_path_weight: Integer;
        lm_transition_weight: Integer;
    end;

    TncPairPathEvidenceList = array of TncPairPathEvidence;

    TncLogConfig = record
        enabled: Boolean;
        level: TncLogLevel;
        max_size_kb: Integer;
        log_path: string;
    end;

    TncKeyState = record
        shift_down: Boolean;
        ctrl_down: Boolean;
        alt_down: Boolean;
        caps_lock: Boolean;
    end;

    TncInputMode = (im_chinese, im_english);
    TncPinyinInputScheme = (
        pis_full_pinyin,
        pis_microsoft_shuangpin,
        pis_xiaohe_shuangpin,
        pis_ziranma_shuangpin,
        pis_sogou_shuangpin,
        pis_ziguang_shuangpin,
        pis_pinyinjiajia_shuangpin,
        pis_zhinengabc_shuangpin
    );
    TncDictionaryVariant = (dv_simplified, dv_traditional);
    // A new scheme is appended last.
    TncCandidatePageKeyScheme = (
        cpks_minus_plus,
        cpks_brackets,
        cpks_comma_period,
        cpks_shift_tab,
        cpks_semicolon_quote
    );
    TncOneKeyCompletionKey = (
        ock_tab,
        ock_backtick
    );
    // Keys that pick the second and third candidate of the page beside the
    // digits 2 and 3 (issue #34). A new scheme is appended last.
    TncSecondThirdCandidateKeys = (
        stck_none,
        stck_semicolon_quote,
        stck_minus_plus,
        stck_brackets,
        stck_comma_period
    );
    // Keys that commit the first and the last character of the selected
    // candidate instead of the whole word. A new scheme is appended last.
    TncSelectCharacterKeys = (
        sck_none,
        sck_brackets,
        sck_minus_plus,
        sck_comma_period,
        sck_semicolon_quote
    );
    // The four pairs of keys that paging, the second and third candidate and
    // a character of the candidate share out: - =, [ ], , . and ; '. Paging
    // chooses first, the second and third candidate among the pairs it left,
    // a character of the candidate among the rest.
    TncCandidateKeyPair = (
        ckp_none,
        ckp_minus_plus,
        ckp_brackets,
        ckp_comma_period,
        ckp_semicolon_quote
    );

    TncShortcutAction = (
        sa_input_mode_toggle,
        sa_punctuation_toggle,
        sa_dictionary_variant_toggle,
        sa_full_width_toggle,
        sa_open_settings
    );

    TncShortcut = record
        key_code: Word;
        shift_down: Boolean;
        ctrl_down: Boolean;
        alt_down: Boolean;
        disabled: Boolean;
    end;

    TncShortcutConfig = record
        signature: Cardinal;
        input_mode_toggle: TncShortcut;
        punctuation_toggle: TncShortcut;
        dictionary_variant_toggle: TncShortcut;
        full_width_toggle: TncShortcut;
        open_settings: TncShortcut;
    end;

    TncCustomPhrase = record
        shortcut: string;
        text: string;
        as_candidate: Boolean;
    end;
    TncCustomPhraseList = TArray<TncCustomPhrase>;

    TncEngineConfig = record
        input_mode: TncInputMode;
        pinyin_input_scheme: TncPinyinInputScheme;
        fuzzy_pinyin_enabled: Boolean;
        fuzzy_pinyin_rules: TncFuzzyPinyinRules;
        max_candidates: Integer;
        enable_ctrl_space_toggle: Boolean;
        enable_shift_space_full_width_toggle: Boolean;
        enable_ctrl_period_punct_toggle: Boolean;
        full_width_mode: Boolean;
        punctuation_full_width: Boolean;
        decimal_period_after_digit: Boolean;
        punctuation_ascii_symbols: string;
        auto_english: Boolean;
        custom_phrases: TncCustomPhraseList;
        enable_segment_candidates: Boolean;
        segment_head_only_multi_syllable: Boolean;
        candidate_font_name: string;
        candidate_font_size: Integer;
        candidate_page_size: Integer;
        candidate_expand_on_paging: Boolean;
        // One candidate a line, the current page only; no expansion on paging.
        candidate_vertical: Boolean;
        // The pinyin beside a single character the keys do not spell: a rare
        // character of a Wubi code, a character fuzzy pinyin matched.
        candidate_reading_hint: Boolean;
        candidate_page_key_scheme: TncCandidatePageKeyScheme;
        one_key_completion_key: TncOneKeyCompletionKey;
        second_third_candidate_keys: TncSecondThirdCandidateKeys;
        select_character_keys: TncSelectCharacterKeys;
        candidate_color_scheme: Integer;
        // A label beside the caret: the new mode on a switch, and English
        // when a field takes the focus.
        input_mode_hint: Boolean;
        // The candidate window stays at the start of the text being typed for
        // the whole input, instead of following the caret behind it.
        candidate_at_input_start: Boolean;
        shuangpin_full_pinyin: Boolean;
        debug_mode: Boolean;
        dictionary_variant: TncDictionaryVariant;
        shortcuts: TncShortcutConfig;
        // The Wubi/pinyin mixed scheme (Wubi 86 with full pinyin). The pinyin
        // side is full pinyin and the variant simplified while it is on.
        wubi_mixed: Boolean;
        // In that scheme, a code's entries are ordered by the text before the
        // input; off keeps the table's order.
        wubi_context_order: Boolean;
        // In that scheme, a unique code of four keys commits itself and the
        // key after four keys commits the code's entry. Off, a code waits for
        // Space, a digit or a mark, and the keys go on in the composition, so
        // that an English word typed in Chinese mode (bitcoin, whose bitc is a
        // code of one character) reaches the English letters.
        wubi_auto_commit: Boolean;
        // The Tab area continues with what the user typed before: what was
        // typed twice is kept and counted in the user dictionary, what went
        // on the same way three times is offered (nc_typed_memory). Off,
        // nothing is kept and nothing kept is used.
        tab_memory: Boolean;
        // Emoji after the words that have one (nc_emoji): two on a page at
        // most.
        emoji_candidates: Boolean;
        // Programs that get English when they take the focus, the mode before
        // them coming back when it leaves (nc_program_mode; `[programs]
        // english`, names separated by commas), and whether each program keeps
        // its own mode (`[programs] remember_mode`).
        english_programs: string;
        remember_program_mode: Boolean;
    end;

implementation

end.
