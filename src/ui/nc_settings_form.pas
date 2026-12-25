unit nc_settings_form;

interface

uses
    System.SysUtils,
    System.Classes,
    System.IOUtils,
    System.Math,
    System.Types,
    System.UITypes,
    Winapi.Windows,
    Winapi.Messages,
    Winapi.MultiMon,
    Winapi.ShellAPI,
    Vcl.Forms,
    Vcl.Controls,
    Vcl.StdCtrls,
    Vcl.ComCtrls,
    Vcl.Grids,
    Vcl.ExtCtrls,
    Vcl.Graphics,
    Vcl.Dialogs,
    Vcl.FileCtrl,
    nc_types,
    nc_shortcut,
    nc_dpi_scale,
    nc_version_info,
    nc_config,
    nc_program_mode,
    nc_custom_phrases,
    nc_candidate_theme,
    nc_candidate_window,
    nc_user_word_import,
    nc_log;

type
    TncModernButtonKind = (
        mbkPrimary,
        mbkSecondary,
        mbkSubtle,
        mbkGhost
    );

    TncModernButton = class(TCustomControl)
    private
        m_kind: TncModernButtonKind;
        m_caption: string;
        m_hot: Boolean;
        m_pressed: Boolean;
        m_default_button: Boolean;
        m_cancel_button: Boolean;
        m_focusable: Boolean;
        m_ghost_color_scheme: Integer;
        procedure set_caption(const value: string);
        procedure set_kind(const value: TncModernButtonKind);
        procedure set_ghost_color_scheme(const value: Integer);
        procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
        procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
        procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    protected
        procedure Paint; override;
        procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer); override;
        procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer); override;
        procedure KeyDown(var Key: Word; Shift: TShiftState); override;
        procedure KeyUp(var Key: Word; Shift: TShiftState); override;
        procedure DoEnter; override;
        procedure DoExit; override;
    public
        constructor Create(AOwner: TComponent); override;
    published
        property Caption: string read m_caption write set_caption;
        property Default: Boolean read m_default_button write m_default_button default False;
        property Cancel: Boolean read m_cancel_button write m_cancel_button default False;
        property Focusable: Boolean read m_focusable write m_focusable default True;
        property VisualKind: TncModernButtonKind read m_kind write set_kind;
        property GhostColorScheme: Integer read m_ghost_color_scheme write set_ghost_color_scheme default c_default_candidate_color_scheme;
        property Align;
        property Anchors;
        property Enabled;
        property Font;
        property ParentFont;
        property ParentShowHint;
        property ShowHint;
        property Hint;
        property Cursor;
        property TabOrder;
        property TabStop;
        property Visible;
        property OnClick;
        property OnMouseDown;
        property OnMouseMove;
        property OnMouseUp;
        property OnMouseEnter;
        property OnMouseLeave;
    end;

    TncModernCheckBox = class(TCustomControl)
    private
        m_caption: string;
        m_checked: Boolean;
        m_hot: Boolean;
        m_pressed: Boolean;
        procedure set_caption(const value: string);
        procedure set_checked(const value: Boolean);
        procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
        procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
        procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    protected
        procedure Paint; override;
        procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer); override;
        procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer); override;
        procedure KeyDown(var Key: Word; Shift: TShiftState); override;
        procedure DoEnter; override;
        procedure DoExit; override;
    public
        constructor Create(AOwner: TComponent); override;
    published
        property Caption: string read m_caption write set_caption;
        property Checked: Boolean read m_checked write set_checked default False;
        property Align;
        property Anchors;
        property Enabled;
        property Font;
        property ParentFont;
        property ParentShowHint;
        property ShowHint;
        property Hint;
        property Cursor;
        property TabOrder;
        property TabStop;
        property Visible;
        property OnClick;
        property OnMouseDown;
        property OnMouseMove;
        property OnMouseUp;
        property OnMouseEnter;
        property OnMouseLeave;
    end;

    TncFlatPageControl = class(TPageControl)
    protected
        procedure CreateParams(var Params: TCreateParams); override;
    end;

    // The list of pages on the left of the dialog. It shows the pages of a
    // page control whose own tabs are hidden, and switches between them.
    TncNavBar = class(TCustomControl)
    private
        m_pages: TPageControl;
        m_glyphs: string;
        m_title: string;
        m_subtitle: string;
        m_hot: Integer;
        m_on_change: TNotifyEvent;
        procedure set_title(const value: string);
        procedure set_subtitle(const value: string);
        function get_selected: Integer;
        procedure select_page(const index: Integer);
        procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
        procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
    protected
        procedure Paint; override;
        procedure MouseMove(Shift: TShiftState; X: Integer; Y: Integer); override;
        procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer); override;
        procedure KeyDown(var Key: Word; Shift: TShiftState); override;
        procedure DoEnter; override;
        procedure DoExit; override;
    public
        constructor Create(AOwner: TComponent); override;
        function item_rect(const index: Integer): TRect;
        function item_at(const X: Integer; const Y: Integer): Integer;
        property Pages: TPageControl read m_pages write m_pages;
        // One icon character of Segoe MDL2 Assets for each page, in order.
        property Glyphs: string read m_glyphs write m_glyphs;
        property Title: string read m_title write set_title;
        property Subtitle: string read m_subtitle write set_subtitle;
        property Selected: Integer read get_selected;
        property OnChange: TNotifyEvent read m_on_change write m_on_change;
    end;

    // A group of settings: a white card with a thin border and round corners.
    TncSectionCard = class(TPanel)
    protected
        procedure Paint; override;
    public
        constructor Create(AOwner: TComponent); override;
    end;

    // A key drawn as a key cap, beside the scheme that assigns it.
    TncKeyCap = class(TCustomControl)
    private
        m_caption: string;
        procedure set_caption(const value: string);
        procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    protected
        procedure Paint; override;
    public
        constructor Create(AOwner: TComponent); override;
        property Caption: string read m_caption write set_caption;
    end;

    TncApplySettingsProc = reference to procedure(const engine_config: TncEngineConfig;
        const log_config: TncLogConfig; const status_widget_visible: Boolean;
        const status_widget_transparency: Integer);
    TncPreviewStatusWidgetProc = reference to procedure(const transparency, color_scheme: Integer;
        const preview_visible: Boolean);
    TncClearUserDictionaryProc = reference to function: Boolean;
    TncImportUserWordsProc = reference to function(const path: string;
        out entries, imported: Integer): Boolean;
    TncExportUserWordsProc = reference to function(const path: string;
        out exported: Integer): Boolean;
    TncForgetUserWordsProc = reference to function(const entries: TncUserWordImportEntries;
        out removed: Integer): Boolean;

    TncSettingsForm = class(TForm)
    private
        m_scaled_dpi: Integer;
        m_nav: TncNavBar;
        m_content_host: TPanel;
        m_page_control: TncFlatPageControl;
        m_tab_general: TTabSheet;
        m_tab_appearance: TTabSheet;
        m_tab_fuzzy_pinyin: TTabSheet;
        m_tab_keys: TTabSheet;
        m_tab_shortcuts: TTabSheet;
        m_tab_custom_phrases: TTabSheet;
        m_tab_advanced: TTabSheet;
        m_scroll_general: TScrollBox;
        m_scroll_appearance: TScrollBox;
        m_scroll_fuzzy_pinyin: TScrollBox;
        m_scroll_keys: TScrollBox;
        m_scroll_shortcuts: TScrollBox;
        m_scroll_custom_phrases: TScrollBox;
        m_scroll_advanced: TScrollBox;
        m_label_website: TLabel;
        m_btn_reset: TncModernButton;
        m_btn_apply: TncModernButton;
        m_btn_ok: TncModernButton;
        m_btn_cancel: TncModernButton;
        m_combo_input_mode: TComboBox;
        m_combo_pinyin_input_scheme: TComboBox;
        m_chk_fuzzy_pinyin_enabled: TncModernCheckBox;
        m_chk_fuzzy_pinyin_rules:
            array[TncFuzzyPinyinRule] of TncModernCheckBox;
        m_combo_punctuation_mode: TComboBox;
        m_chk_decimal_period_after_digit: TncModernCheckBox;
        m_edit_punctuation_ascii_symbols: TEdit;
        m_edit_english_programs: TEdit;
        m_chk_remember_program_mode: TncModernCheckBox;
        m_btn_punctuation_markdown: TncModernButton;
        m_btn_punctuation_standard: TncModernButton;
        m_chk_full_width_mode: TncModernCheckBox;
        m_chk_auto_english: TncModernCheckBox;
        m_chk_wubi_context_order: TncModernCheckBox;
        m_chk_shuangpin_full_pinyin: TncModernCheckBox;
        m_chk_tab_memory: TncModernCheckBox;
        m_chk_emoji_candidates: TncModernCheckBox;
        m_chk_reading_hint: TncModernCheckBox;
        m_chk_show_status_widget: TncModernCheckBox;
        m_chk_input_mode_hint: TncModernCheckBox;
        m_track_status_widget_transparency: TTrackBar;
        m_label_status_widget_transparency: TLabel;
        m_combo_candidate_font: TComboBox;
        m_track_candidate_font_size: TTrackBar;
        m_candidate_font_size_labels:
            array[0..c_candidate_font_size_level_count - 1] of TLabel;
        m_combo_candidate_page_size: TComboBox;
        m_combo_candidate_layout: TComboBox;
        m_chk_candidate_at_input_start: TncModernCheckBox;
        m_combo_candidate_color_scheme: TComboBox;
        m_candidate_preview: TPaintBox;
        m_candidate_preview_window: TncCandidateWindow;
        m_combo_shortcut_modifiers: array[TncShortcutAction] of TComboBox;
        m_chk_shortcut_enabled: array[TncShortcutAction] of TncModernCheckBox;
        m_combo_shortcut_keys: array[TncShortcutAction] of TComboBox;
        m_combo_candidate_page_keys: TComboBox;
        m_combo_one_key_completion_key: TComboBox;
        m_panel_candidate_page_previous_key: TncKeyCap;
        m_panel_candidate_page_next_key: TncKeyCap;
        m_combo_second_third_candidate_keys: TComboBox;
        m_panel_second_candidate_key: TncKeyCap;
        m_panel_third_candidate_key: TncKeyCap;
        m_combo_select_character_keys: TComboBox;
        m_panel_first_character_key: TncKeyCap;
        m_panel_last_character_key: TncKeyCap;
        m_label_select_character_note: TLabel;
        m_chk_wubi_auto_commit: TncModernCheckBox;
        m_label_wubi_auto_commit_note: TLabel;
        m_label_candidate_page_note: TLabel;
        m_label_second_third_note: TLabel;
        m_label_candidate_page_previous: TLabel;
        m_label_candidate_page_next: TLabel;
        m_custom_phrase_grid: TStringGrid;
        m_custom_phrase_notice: TLabel;
        m_loading_custom_phrases: Boolean;
        m_chk_log_enabled: TncModernCheckBox;
        m_combo_log_level: TComboBox;
        m_edit_log_max_size_kb: TEdit;
        m_edit_log_path: TEdit;
        m_btn_log_path: TncModernButton;
        m_btn_open_log_folder: TncModernButton;
        m_btn_log_defaults: TncModernButton;
        m_chk_debug_mode: TncModernCheckBox;
        m_btn_clear_user_dictionary: TncModernButton;
        m_btn_import_user_words: TncModernButton;
        m_btn_export_user_words: TncModernButton;
        m_btn_manage_user_words: TncModernButton;
        m_btn_open_config_folder: TncModernButton;
        m_btn_open_config_file: TncModernButton;
        m_hint_user_dictionary: TLabel;
        m_engine_config: TncEngineConfig;
        m_log_config: TncLogConfig;
        m_status_widget_visible: Boolean;
        m_status_widget_transparency: Integer;
        m_loading_controls: Boolean;
        m_preview_status_widget_proc: TncPreviewStatusWidgetProc;
        m_apply_proc: TncApplySettingsProc;
        m_clear_user_dictionary_proc: TncClearUserDictionaryProc;
        m_import_user_words_proc: TncImportUserWordsProc;
        m_export_user_words_proc: TncExportUserWordsProc;
        m_forget_user_words_proc: TncForgetUserWordsProc;
        m_dirty: Boolean;
        m_applied: Boolean;
        procedure configure_form;
        procedure configure_tabs;
        procedure configure_buttons;
        procedure update_website_link_layout;
        procedure on_tabs_resize(Sender: TObject);
        procedure on_nav_change(Sender: TObject);
        procedure normalize_dialog_client_width_for_dpi(const dpi: Integer);
        procedure update_dialog_height_for_content;
        procedure fit_section_groups_to_pages;
        procedure add_general_controls;
        procedure add_appearance_controls;
        procedure add_fuzzy_pinyin_controls;
        procedure add_key_controls;
        procedure add_shortcut_controls;
        procedure add_custom_phrase_controls;
        procedure load_custom_phrase_controls(const phrases: TncCustomPhraseList);
        function read_custom_phrase_controls(out phrases: TncCustomPhraseList;
            out error_text: string): Boolean;
        procedure update_custom_phrase_notice;
        procedure on_custom_phrase_edit(Sender: TObject; ACol, ARow: Longint;
            const Value: string);
        procedure on_custom_phrase_resize(Sender: TObject);
        procedure on_custom_phrase_add(Sender: TObject);
        procedure on_custom_phrase_delete(Sender: TObject);
        procedure on_custom_phrase_move(Sender: TObject);
        procedure on_custom_phrase_import(Sender: TObject);
        procedure on_custom_phrase_export(Sender: TObject);
        function add_logging_controls(const start_top: Integer): Integer;
        procedure add_advanced_controls;
        procedure update_scaled_control_metrics;
        procedure mark_dirty(Sender: TObject);
        procedure on_input_scheme_change(Sender: TObject);
        procedure on_input_mode_change(Sender: TObject);
        procedure on_status_widget_transparency_change(Sender: TObject);
        procedure on_page_change(Sender: TObject);
        procedure preview_status_widget;
        procedure update_apply_button;
        procedure update_logging_controls;
        procedure update_punctuation_controls;
        procedure update_scheme_controls;
        procedure update_fuzzy_pinyin_controls;
        procedure on_fuzzy_pinyin_enabled_click(Sender: TObject);
        procedure load_from_config;
        procedure populate_candidate_font_combo;
        procedure populate_candidate_page_size_combo;
        procedure populate_candidate_color_scheme_combo;
        procedure populate_shortcut_modifier_combo(const combo: TComboBox);
        procedure populate_shortcut_key_combo(const combo: TComboBox);
        procedure populate_candidate_page_key_scheme_combo;
        procedure populate_one_key_completion_key_combo;
        procedure update_candidate_page_key_scheme_preview;
        procedure candidate_page_key_scheme_changed(Sender: TObject);
        procedure one_key_completion_key_changed(Sender: TObject);
        procedure populate_second_third_candidate_keys_combo;
        procedure update_second_third_candidate_keys_preview;
        procedure second_third_candidate_keys_changed(Sender: TObject);
        procedure refresh_lower_key_combos;
        procedure set_key_hint(const hint: TLabel; const caption: string);
        procedure populate_select_character_keys_combo;
        procedure update_select_character_keys_controls;
        procedure select_character_keys_changed(Sender: TObject);
        function get_selected_select_character_keys: TncSelectCharacterKeys;
        procedure set_select_character_keys_combo(const keys: TncSelectCharacterKeys);
        function shortcut_action_caption(const action: TncShortcutAction): string;
        function shortcut_from_controls(const action: TncShortcutAction): TncShortcut;
        procedure set_shortcut_controls(const action: TncShortcutAction; const shortcut: TncShortcut);
        procedure load_shortcut_controls(const config: TncShortcutConfig);
        procedure shortcut_enabled_changed(Sender: TObject);
        function get_candidate_font_size_from_slider: Integer;
        procedure set_candidate_font_size_slider(const font_size: Integer);
        function get_selected_candidate_font_name: string;
        function get_selected_candidate_page_size: Integer;
        procedure set_candidate_page_size_combo(const page_size: Integer);
        function get_selected_candidate_page_key_scheme: TncCandidatePageKeyScheme;
        procedure set_candidate_page_key_scheme_combo(
            const scheme: TncCandidatePageKeyScheme);
        function get_selected_one_key_completion_key: TncOneKeyCompletionKey;
        procedure set_one_key_completion_key_combo(
            const completion_key: TncOneKeyCompletionKey);
        function get_selected_second_third_candidate_keys: TncSecondThirdCandidateKeys;
        procedure set_second_third_candidate_keys_combo(
            const keys: TncSecondThirdCandidateKeys);
        function get_selected_candidate_color_scheme: Integer;
        procedure set_candidate_color_scheme_combo(const color_scheme: Integer);
        procedure update_candidate_preview;
        procedure on_candidate_appearance_change(Sender: TObject);
        procedure on_candidate_preview_paint(Sender: TObject);
        function browse_for_save_file(const title: string; const filter: string; const default_ext: string;
            var path: string): Boolean;
        procedure assign_path_edit(const edit: TEdit; const path: string);
        procedure configure_numeric_edit(const edit: TEdit; const hint: string);
        procedure configure_path_edit(const edit: TEdit; const hint: string);
        function open_folder_for_path(const path_text: string; const caption: string): Boolean;
        function read_integer_setting(const edit: TEdit; const default_value: Integer;
            const min_value: Integer; const max_value: Integer; const setting_name: string;
            out value: Integer; out error_text: string): Boolean;
        function build_config_from_controls(out next_config: TncEngineConfig; out next_log_config: TncLogConfig;
            out next_status_widget_visible: Boolean; out error_text: string): Boolean;
        procedure on_browse_log_path(Sender: TObject);
        procedure on_open_log_folder(Sender: TObject);
        procedure on_log_defaults_click(Sender: TObject);
        procedure on_punctuation_markdown_click(Sender: TObject);
        procedure on_punctuation_standard_click(Sender: TObject);
        procedure on_clear_user_dictionary_click(Sender: TObject);
        procedure on_import_user_words_click(Sender: TObject);
        procedure on_export_user_words_click(Sender: TObject);
        procedure on_manage_user_words_click(Sender: TObject);
        procedure on_open_config_folder(Sender: TObject);
        procedure on_open_config_file(Sender: TObject);
        procedure on_website_link_click(Sender: TObject);
        procedure on_reset_click(Sender: TObject);
        procedure apply_changes;
        procedure on_apply_click(Sender: TObject);
        procedure on_ok_click(Sender: TObject);
        procedure on_cancel_click(Sender: TObject);
        procedure CMDialogKey(var Message: TCMDialogKey); message CM_DIALOGKEY;
    protected
        procedure restore_current_page_defaults;
        function try_apply_changes(out error_text: string): Boolean;
        procedure CreateParams(var Params: TCreateParams); override;
        procedure DoShow; override;
        procedure WMDpiChanged(var Message: TMessage); message WM_DPICHANGED;
    public
        constructor Create(AOwner: TComponent); override;
        destructor Destroy; override;
        class function ExecuteDialog(const owner: TComponent; var config: TncEngineConfig; var log_config: TncLogConfig;
            var status_widget_visible: Boolean; var status_widget_transparency: Integer;
            const on_apply: TncApplySettingsProc;
            const on_clear_user_dictionary: TncClearUserDictionaryProc;
            const on_preview_status_widget: TncPreviewStatusWidgetProc;
            const on_import_user_words: TncImportUserWordsProc = nil;
            const on_export_user_words: TncExportUserWordsProc = nil;
            const on_forget_user_words: TncForgetUserWordsProc = nil): Boolean; static;
    end;

// The list of learned words that 管理学到的词 opens (the tests and a render
// probe make it without the host).
function nc_create_user_words_form(const owner: TComponent; const entries: TncUserWordImportEntries;
    const forget_proc: TncForgetUserWordsProc): TForm;

implementation

uses
    Vcl.Themes,
    nc_status_widget_appearance;

type
    TncCustomPhraseGrid = class(TStringGrid)
    private
        procedure toggle_candidate(const ARow: Integer);
    protected
        function CanEditShow: Boolean; override;
        procedure DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState); override;
        procedure KeyPress(var Key: Char); override;
        procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    published
        property OnResize;
    end;

    { The learned words of the user dictionary: a list to search, and the
      selected words to forget. The words come from the export. }
    TncUserWordsForm = class(TForm)
    private
        m_entries: TncUserWordImportEntries;
        m_shown: TArray<Integer>;
        m_search: TEdit;
        m_count_label: TLabel;
        m_list: TListView;
        m_btn_delete: TncModernButton;
        m_btn_close: TncModernButton;
        m_forget_proc: TncForgetUserWordsProc;
        procedure apply_filter;
        procedure update_buttons;
        procedure on_search_change(Sender: TObject);
        procedure on_list_data(Sender: TObject; Item: TListItem);
        procedure on_list_change(Sender: TObject; Item: TListItem; Change: TItemChange);
        procedure on_list_key_down(Sender: TObject; var Key: Word; Shift: TShiftState);
        procedure on_delete_click(Sender: TObject);
        procedure on_close_click(Sender: TObject);
        procedure on_form_key_down(Sender: TObject; var Key: Word; Shift: TShiftState);
    public
        constructor CreateWith(const owner: TComponent; const entries: TncUserWordImportEntries;
            const forget_proc: TncForgetUserWordsProc);
    end;

const
    // The scheme list's item of 五笔混输, after every pinyin scheme.
    c_wubi_mixed_scheme_item = Ord(High(TncPinyinInputScheme)) + 1;
    c_dialog_width = 780;
    c_dialog_height = 560;
    c_nav_width = 176;
    c_footer_height = 60;
    c_section_left = 24;
    c_section_width = c_dialog_width - c_nav_width - (c_section_left * 2);
    c_section_gap = 14;
    c_first_section_top = 20;
    c_section_title_top = 16;
    c_section_inner_top = 48;
    c_untitled_section_inner_top = 18;
    c_section_bottom_padding = 16;
    c_label_left = 20;
    c_control_left = 150;
    c_key_cap_width = 30;
    c_key_cap_height = 24;
    c_no_key_caption = '—';
    c_check_row_pitch = 32;
    c_key_row_gap = 14;
    c_key_label_slot = 40;
    c_shortcut_key_offset = 156;
    c_row_height = 30;
    c_row_gap = 10;
    c_edit_width = 120;
    c_log_size_edit_width = 80;
    c_combo_width = 172;
    c_path_edit_width = 248;
    c_browse_button_gap = 8;
    c_browse_button_width = 60;
    c_action_button_width = 104;
    c_button_height = 26;
    c_footer_button_height = 30;
    c_check_width = c_section_width - c_label_left - 20;
    c_hint_width = c_section_width - (c_label_left * 2);
    c_general_row_gap = 8;
    c_candidate_preview_height = 152;
    c_tbm_get_channel_rect = WM_USER + 26;
    c_official_website_url = 'https://www.yanquan.org';

resourcestring
    SSettingsTitle = '言泉输入法 - 设置';
    SProductName = '言泉输入法';
    SNavSubtitleVersion = '设置 · v%s';
    STabGeneral = '常规';
    STabAppearance = '外观';
    STabFuzzyPinyin = '模糊拼音';
    STabShortcuts = '快捷键';
    STabCustomPhrases = '自定义短语';
    SCustomPhraseHint = '快捷码为 1–32 个英文字母，不区分大小写。输入完整后，按一键补全键（默认 Tab）上屏。'#13#10'不超过 %d 个字符的单行短语可勾选“作为首选”，按空格上屏。';
    SCustomPhraseOrder = '快捷码重复时，只显示列表中的第一条；可用“上移 / 下移”调整顺序。';
    SCustomPhraseDuplicate = '快捷码“%s”重复：只显示列表中的第一条。';
    SCustomPhraseInvalidKey = '第 %d 行：快捷码只能使用 1–32 个英文字母。';
    SCustomPhraseInvalidText = '第 %d 行：请填写短语内容，最多 4096 个字符，不能包含控制字符（换行和制表符除外）。';
    SCustomPhraseTooMany = '最多可保存 1024 条自定义短语。';
    SCustomPhraseInvalidFile = '无法读取自定义短语文件。请选择由本页导出的 JSON 文件，并检查快捷码和短语内容。';
    SCustomPhraseFileFilter = '自定义短语 (*.json)|*.json';
    STabAdvanced = '高级';
    STabKeys = '按键';
    SNavSubtitle = '设置';
    SWebsiteLinkText = 'www.yanquan.org';
    SWebsiteLinkShort = '官网';
    SButtonBrowse = '浏览';
    SButtonDefaults = '恢复默认';
    SButtonApply = '应用';
    SButtonOK = '确定';
    SButtonCancel = '取消';
    SGroupDefaultBehavior = '输入';
    SGroupPunctuation = '标点';
    SGroupStatusHints = '状态提示';
    SGroupCandidateWindow = '候选窗口';
    SGroupUserDictionary = '用户词库';
    SGroupDebugLogging = '调试与日志';
    SLabelInputOptions = '选项';
    SLabelStatusDisplay = '显示';
    SGroupLogging = '日志';
    SGroupDebug = '调试';
    SGroupDictionaryPaths = '词库路径';
    SGroupConfigTools = '配置工具';
    SLabelInputMode = '语言';
    SOptionChinese = '中文';
    SOptionEnglish = '英文';
    SOptionSimplifiedChineseInput = '简体中文输入';
    SOptionTraditionalChineseInput = '繁体中文输入';
    SOptionEnglishInput = '英文输入';
    SLabelPinyinInputScheme = '输入方案';
    SOptionFullPinyin = '全拼';
    SOptionMicrosoftShuangpin = '微软双拼';
    SOptionXiaoheShuangpin = '小鹤双拼';
    SOptionZiranmaShuangpin = '自然码双拼';
    SOptionSogouShuangpin = '搜狗双拼';
    SOptionZiguangShuangpin = '紫光双拼';
    SOptionPinyinJiajiaShuangpin = '拼音加加';
    SOptionZhinengabcShuangpin = '智能ABC双拼';
    // Wubi 86 with full pinyin beside it (simplified Chinese only).
    SOptionWubiMixed = '五笔混输（86）';
    SCheckEnableFuzzyPinyin = '启用模糊拼音';
    SLabelPunctuationMode = '中英文标点';
    SCheckDecimalPeriodAfterDigit = '连续输入数字后面的“。”转为“.”';
    SLabelPunctuationAsciiSymbols = '保持半角的符号';
    SPunctuationAsciiHint = '仅在中文标点、半角输入时生效；移除 # 可恢复输入 ＃。';
    SPunctuationAsciiEmpty = '留空使用标准中文标点';
    SPunctuationAsciiInvalid = '“保持半角的符号”只能填写 ASCII 标点符号，不能包含文字或数字。';
    SButtonPunctuationMarkdown = 'Markdown 预设';
    SButtonPunctuationStandard = '标准中文标点';
    SCheckFullWidthMode = '使用全角输入';
    SCheckAutoEnglish = '识别英文单词，空格直接上屏';
    SAutoEnglishHint = '全拼、半角输入时生效；中文候选的数字编号保持不变。';
    SGroupPrograms = '按程序切换';
    SLabelEnglishPrograms = '英文程序';
    SEnglishProgramsEmpty = '留空则不按程序切换';
    SEnglishProgramsHint = '程序的文件名，用逗号分隔；Windows 终端是 windowsterminal.exe。';
    SEnglishProgramsNote = '进入这些程序时切换到英文，离开时恢复。' +
        '命令提示符和 PowerShell 的窗口是 conhost.exe。';
    SCheckRememberProgramMode = '每个程序分别记住中/英文';
    SRememberProgramModeHint = '离开一个程序时记住它的中英文状态，回到它时恢复（言泉运行期间有效）；' +
        '没有记住的程序，列表中的用英文，其他程序用共同的状态。';
    SCheckEmojiCandidates = '候选中显示 Emoji 表情';
    SCheckReadingHint = '生僻字后显示拼音';
    SReadingHintHint = '五笔编码打出的生僻字、模糊音匹配到的字，在候选后面以浅色显示它的拼音。';
    SEmojiCandidatesHint = '有对应表情（emoji）的词，后面跟着显示表情，每页最多两个；' +
        '选中表情只上屏表情本身。';
    SCheckWubiContextOrder = '重码按上下文排序';
    SCheckShuangpinFullPinyin = '双拼显示全拼音节';
    SShuangpinFullPinyinHint = '在候选窗中显示完整拼音，例如小鹤双拼 svji 显示为 sui ji。回车仍上屏原始编码。';
    SWubiContextOrderHint = '五笔混输时生效：有前文时，语言模型把最合前文的重码排到首位，' +
        '其余保持码表顺序；不选则始终按码表顺序。';
    SFuzzyPinyinHint = '勾选的每组读音可以互相代替，例如勾选 z / zh 后，输入 zi 也能找到“知”。';
    SCheckShowStatusWidget = '显示状态浮窗';
    SCheckInputModeHint = '光标旁提示中英文状态';
    SInputModeHintHint = '切换中英文或从其他输入法切换到言泉时显示当前状态；进入输入框时，处于英文状态才提醒。';
    SLabelStatusWidgetTransparency = '浮窗透明度';
    SLabelCandidateFont = '候选字体';
    SLabelCandidateSize = '大小';
    SLabelCandidatePageSize = '每页候选';
    SLabelCandidateLayout = '排列';
    SOptionCandidateLayoutHorizontal = '横排';
    SOptionCandidateLayoutExpanding = '横排，翻页时展开多行';
    SOptionCandidateLayoutVertical = '竖排';
    SLabelCandidatePosition = '候选位置';
    SCheckCandidateAtInputStart = '对齐输入的起点，打字时不随光标左右移动';
    SCandidateAtInputStartHint = '候选窗口的左边对齐正在输入的文字的开头，一次输入中位置不变；关闭后候选窗口跟随光标。';
    SCandidatePageSizeItem = '%d 项';
    SLabelCandidateColorScheme = '主题';
    SLabelCandidatePreview = '预览';
    SLabelShortcutAction = '功能';
    SLabelShortcutModifier = '修饰键';
    SLabelShortcutKey = '按键';
    SShortcutInputMode = '中英文状态切换';
    SShortcutPunctuation = '中英文标点切换';
    SShortcutDictionaryVariant = '简繁体切换';
    SShortcutFullWidth = '全角/半角切换';
    SShortcutOpenSettings = '打开设置';
    SShortcutNoModifier = '无';
    SGroupCandidateKeys = '候选按键';
    SLabelCandidatePageKeys = '候选翻页';
    SLabelCandidatePagePrevious = '向上翻';
    SLabelCandidatePageNext = '向下翻';
    SPageKeysMinusPlus = '减号等号';
    SPageKeysBrackets = '左右中括号';
    SPageKeysCommaPeriod = '逗号句号';
    SPageKeysSemicolonQuote = '分号单引号';
    SPageKeysShiftTab = 'Shift+Tab / Tab';
    SKeyPairNone = '不使用';
    SCandidatePageKeysHint = '仅在候选窗口打开时生效；翻页用掉的按键，下面两项不再列出。';
    SKeyPairCommaPeriodNote = '输入拼音时，逗号句号不再随首选上屏标点。';
    SKeyPairSemicolonQuoteNote = '单引号不再分隔音节；微软、搜狗、紫光双拼中，声母后的分号仍是韵母 ing。';
    SGroupOneKeyCompletion = '一键补全';
    SLabelOneKeyCompletionKey = '触发按键';
    SOneKeyCompletionHint = '输入时候选窗的补全区给出补全和续写提示，按触发键整条上屏；' +
        '按住 Shift 再按触发键，只上屏提示里的第一个词。';
    SCheckTabMemory = '记住打过的话';
    STabMemoryHint = '打过两次的片段记入用户词库；同样的前文后面三次都接同一个字，' +
        '以后打到这里就提示它。只打过一次的内容不写入磁盘；清空用户词库时一并清除。';
    SLabelSecondThirdCandidateKeys = '二三候选';
    SLabelSecondCandidate = '第二个';
    SLabelThirdCandidate = '第三个';
    SSecondThirdCandidateKeysHint = '输入拼音时选第二、第三个候选，数字键照常可用；这里用掉的按键，以词定字不再列出。';
    SLabelSelectCharacterKeys = '以词定字';
    SLabelFirstCharacter = '首字';
    SLabelLastCharacter = '末字';
    SSelectCharacterKeysHint = '输入拼音时上屏当前候选词的第一个或最后一个字，如输入 ciku 按首字键得到“词”。';
    SLabelWubiAutoCommit = '五笔上屏';
    SCheckWubiAutoCommit = '四码唯一时自动上屏，第五码顶字上屏';
    SWubiAutoCommitHint = '五笔混输时生效。不选时编码不会自动上屏，按空格、数字或标点上屏；' +
        '超过四个字母时接着输入，中英混打可以直接打出英文单词，如 bitcoin。';
    SShortcutMissingKey = '“%s”尚未选择按键。';
    SShortcutInvalidModifierKey = '“%s”的快捷键无效：单独的修饰键仅支持 Shift，且不能再叠加其他修饰键。';
    SShortcutNeedsModifier = '“%s”不能使用未带修饰键的 %s，因为这会占用正常输入。请添加 Ctrl、Shift 或 Alt；无修饰键时仅支持 Shift 或 F1-F24。';
    SShortcutInvalid = '“%s”的快捷键无效，请选择其他组合。';
    SShortcutConflict = '“%s”和“%s”都使用了 %s。每个功能必须使用不同的快捷键。';
    SSizeMinimum = '最小';
    SSizeDefault = '默认';
    SSizeMaximum = '最大';
    SCheckEnableLogging = '启用日志';
    SLabelLogLevel = '日志级别';
    SOptionLogDebug = '调试';
    SOptionLogInfo = '信息';
    SOptionLogWarn = '警告';
    SOptionLogError = '错误';
    SLabelMaxLogSize = '大小上限（KB）';
    SLabelLogPath = '日志路径';
    SButtonOpenLogFolder = '打开日志目录';
    SButtonUseDefaultLogging = '恢复默认日志';
    SCheckEnableDebugMode = '启用调试模式';
    SHintDebugMode = '开启后，候选栏中的候选词和单字将显示权重信息，仅用于调试和问题排查。';
    SButtonClearUserDictionary = '清空用户词库';
    SConfirmClearUserDictionary = '确定要清空用户词库吗？此操作将删除此前记住的本地用户词和相关学习记录' +
        '（包括导入的输入频次），且无法撤销。';
    SClearUserDictionarySucceeded = '用户词库已清空，并已立即生效。';
    SClearUserDictionaryFailed = '清空用户词库失败，请稍后重试。';
    SButtonImportUserWords = '导入输入频次';
    SDialogSelectUserWordsFile = '选择词频文件';
    SFilterUserWordsFiles = '文本文件|*.txt;*.csv;*.tsv|所有文件|*.*';
    SConfirmImportUserWords = '把文件里的词按使用次数记入用户词库，当作你自己的选词习惯，只影响本机。' + #13#10#13#10 +
        '文件是文本文件（.txt 或 .csv，UTF-8 或 GBK 编码），每行一个词：词、拼音、次数，' +
        '用逗号或 Tab 分隔，次数可以省略。例如：' + #13#10#13#10 +
        '知识,zhishi,120' + #13#10 +
        '哪些,naxie,86' + #13#10 +
        '输入法,shurufa' + #13#10#13#10 +
        '请注意，批量导入也可能带来负面效果：文件里的人名、昵称、打错的词或已经不再用的旧词，' +
        '会按导出的次数排到同音的常用词前面。例如导入了常打的某个名字后，输入同样的拼音时，' +
        '原本排第一的常用词可能被它挤到后面。' + #13#10#13#10 +
        '导入的词保存在用户词库中，不能单独撤销：在设置中点击“清空用户词库”时，' +
        '它们会和平时打字积累的学习记录一起被清除。' + #13#10#13#10 +
        '继续并选择要导入的文件吗？';
    SImportUserWordsSucceeded = '已导入 %d 个词（文件中共 %d 个），并已立即生效。';
    SImportUserWordsFailed = '导入失败：文件中没有可识别的词，或输入法服务暂时不可用。';
    SButtonExportUserWords = '导出用户词库';
    SDialogExportUserWordsFile = '导出用户词库';
    SFilterExportUserWordsFiles = 'CSV 文件|*.csv|文本文件|*.txt';
    SExportUserWordsFileName = '言泉用户词库_%s.csv';
    SExportUserWordsSucceeded = '已导出 %d 个词。' + #13#10#13#10 +
        '文件里是学到的词和选用次数（两个字以上的词），每行“词,拼音,次数”。' +
        '换电脑或重装后，在设置中点击“导入输入频次”选这个文件，就能原样导回去。' + #13#10#13#10 +
        '上下文里的选词习惯和删除过的词不在其中。';
    SExportUserWordsEmpty = '用户词库里还没有学到的词（两个字以上的词），没有可导出的内容。';
    SExportUserWordsFailed = '导出失败：无法写入所选的文件，或输入法服务暂时不可用。';
    SButtonManageUserWords = '管理学到的词';
    SUserWordsTitle = '学到的词';
    SUserWordsSearchHint = '搜索词或拼音';
    SUserWordsCount = '共 %d 个词';
    SUserWordsFilteredCount = '%d 个词（共 %d 个）';
    SUserWordsColumnText = '词';
    SUserWordsColumnPinyin = '拼音';
    SUserWordsColumnCount = '选用次数';
    SButtonDeleteUserWords = '删除所选';
    SButtonCloseUserWords = '关闭';
    SConfirmDeleteUserWords = '确定删除所选的 %d 个词吗？' + #13#10#13#10 +
        '删除后，输入法忘记这些词和它们的选用记录：词库里有的词回到词库原来的位置，' +
        '词库里没有的词不再出现在候选中。此操作无法撤销。';
    SDeleteUserWordsFailed = '删除失败，输入法服务暂时不可用，请稍后重试。';
    SLoadUserWordsFailed = '读取用户词库失败，输入法服务暂时不可用，请稍后重试。';
    SLabelSimplifiedDictionary = '简体词库';
    SLabelTraditionalDictionary = '繁体词库';
    SLabelUserDictionary = '用户词库';
    SButtonUseDefaultDictionaries = '恢复默认词库路径';
    SButtonOpenDictionaryFolder = '打开词库目录';
    SButtonOpenConfigFolder = '打开配置目录';
    SButtonOpenConfigFile = '打开配置文件';
    SHintUserDictionary = '查看和删除学到的词；导出用户词库，换电脑或重装后再导入；' +
        '导入其他输入法导出的输入频次；或清空本机打字积累的学习记录。';
    SPathEditHint = '留空表示使用内置默认路径。';
    SPathEmpty = '%s为空。';
    SPathMissing = '%s不存在。';
    SConfigFolderMissing = '配置目录不存在。';
    SConfigFileMissing = '配置文件尚不存在。';
    SConfirmRestoreDefaults = '要恢复“%s”页的默认设置吗？';
    SSettingMaxLogSize = '日志大小上限';
    SErrorValueTooSmall = '%s不能小于 %d。';
    SErrorValueTooLarge = '%s不能大于 %d。';
    SDialogSelectLogFile = '选择日志文件';
    SDialogSelectSimplifiedDictionary = '选择简体词库';
    SDialogSelectTraditionalDictionary = '选择繁体词库';
    SDialogSelectUserDictionary = '选择用户词库文件';
    SFilterLogFiles = '日志文件|*.log;*.txt|所有文件|*.*';
    SFilterDictionaryFiles = '词库文件|*.db;*.sqlite|所有文件|*.*';
    SFilterDatabaseFiles = '数据库文件|*.db;*.sqlite|所有文件|*.*';
    SCurrentLogFolder = '当前日志目录';
    SCurrentDictionaryPath = '当前词库路径';

type
    TGetDpiForWindow = function(hwnd: HWND): UINT; stdcall;
    TGetDpiForMonitor = function(hmonitor: HMONITOR; dpiType: Integer;
        out dpiX: UINT; out dpiY: UINT): HRESULT; stdcall;

var
    g_get_dpi_for_window: TGetDpiForWindow = nil;
    g_get_dpi_for_window_ready: Boolean = False;
    g_get_dpi_for_monitor: TGetDpiForMonitor = nil;
    g_get_dpi_for_monitor_ready: Boolean = False;

function try_get_dpi_for_window(const wnd: HWND; out dpi: Integer): Boolean;
var
    module: HMODULE;
begin
    if not g_get_dpi_for_window_ready then
    begin
        module := GetModuleHandle('user32.dll');
        if module = 0 then
        begin
            module := LoadLibrary('user32.dll');
        end;
        if module <> 0 then
        begin
            g_get_dpi_for_window := TGetDpiForWindow(GetProcAddress(module, 'GetDpiForWindow'));
        end;
        g_get_dpi_for_window_ready := True;
    end;

    dpi := 0;
    Result := Assigned(g_get_dpi_for_window) and (wnd <> 0);
    if Result then
    begin
        dpi := Integer(g_get_dpi_for_window(wnd));
        Result := dpi > 0;
    end;
end;

function try_get_dpi_for_monitor(const monitor: HMONITOR; out dpi: Integer): Boolean;
const
    MDT_EFFECTIVE_DPI = 0;
var
    module: HMODULE;
    dpi_x: UINT;
    dpi_y: UINT;
begin
    if not g_get_dpi_for_monitor_ready then
    begin
        module := GetModuleHandle('shcore.dll');
        if module = 0 then
        begin
            module := LoadLibrary('shcore.dll');
        end;
        if module <> 0 then
        begin
            g_get_dpi_for_monitor := TGetDpiForMonitor(GetProcAddress(module, 'GetDpiForMonitor'));
        end;
        g_get_dpi_for_monitor_ready := True;
    end;

    dpi := 0;
    Result := Assigned(g_get_dpi_for_monitor) and (monitor <> 0);
    if Result then
    begin
        dpi_x := 0;
        dpi_y := 0;
        Result := Succeeded(g_get_dpi_for_monitor(monitor, MDT_EFFECTIVE_DPI, dpi_x, dpi_y));
        if Result then
        begin
            dpi := Integer(dpi_x);
            Result := dpi > 0;
        end;
    end;
end;

function try_get_monitor_dpi_for_window(const wnd: HWND; out dpi: Integer): Boolean;
var
    monitor: HMONITOR;
begin
    dpi := 0;
    if wnd = 0 then
    begin
        Exit(False);
    end;
    monitor := MonitorFromWindow(wnd, MONITOR_DEFAULTTONEAREST);
    Result := try_get_dpi_for_monitor(monitor, dpi);
end;

function get_ui_scale_dpi: Integer; forward;
function scale_ui(const value: Integer): Integer; forward;
function measure_font_height(const font: TFont): Integer; forward;
function calculate_checkbox_height(const font: TFont): Integer; forward;
function get_window_dpi(const wnd: HWND): Integer; forward;
function get_control_scale_dpi(const control: TControl): Integer; forward;
function scale_ui_for_dpi(const value: Integer; const dpi: Integer): Integer; forward;
function calculate_checkbox_height_for_dpi(const font: TFont; const dpi: Integer): Integer; forward;

constructor TncModernButton.Create(AOwner: TComponent);
begin
    inherited Create(AOwner);
    ControlStyle := ControlStyle - [csClickEvents];
    m_kind := mbkSecondary;
    m_caption := '';
    m_focusable := True;
    m_ghost_color_scheme := c_default_candidate_color_scheme;
    ParentFont := True;
    Font.Name := 'Microsoft YaHei UI';
    Font.Size := 9;
    Height := c_button_height;
    Width := 80;
    TabStop := True;
    DoubleBuffered := True;
end;

procedure TncModernButton.set_caption(const value: string);
begin
    if m_caption = value then
    begin
        Exit;
    end;
    m_caption := value;
    Invalidate;
end;

procedure TncModernButton.set_kind(const value: TncModernButtonKind);
begin
    if m_kind = value then
    begin
        Exit;
    end;
    m_kind := value;
    Invalidate;
end;

procedure TncModernButton.set_ghost_color_scheme(const value: Integer);
begin
    if m_ghost_color_scheme = value then
    begin
        Exit;
    end;
    m_ghost_color_scheme := value;
    if m_kind = mbkGhost then
    begin
        Invalidate;
    end;
end;

procedure TncModernButton.CMMouseEnter(var Message: TMessage);
begin
    inherited;
    m_hot := True;
    Invalidate;
end;

procedure TncModernButton.CMMouseLeave(var Message: TMessage);
begin
    inherited;
    m_hot := False;
    Invalidate;
end;

procedure TncModernButton.CMEnabledChanged(var Message: TMessage);
begin
    inherited;
    Invalidate;
end;

procedure TncModernButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer);
begin
    inherited;
    if Button = mbLeft then
    begin
        if m_focusable then
        begin
            SetFocus;
        end;
        m_pressed := True;
    end;
    Invalidate;
end;

procedure TncModernButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer);
begin
    inherited;
    if Button = mbLeft then
    begin
        m_pressed := False;
        if PtInRect(ClientRect, Point(X, Y)) and Enabled then
        begin
            Click;
        end;
    end;
    Invalidate;
end;

procedure TncModernButton.KeyDown(var Key: Word; Shift: TShiftState);
begin
    inherited;
    if (Key = VK_SPACE) or (Key = VK_RETURN) then
    begin
        m_pressed := True;
        Invalidate;
    end;
end;

procedure TncModernButton.KeyUp(var Key: Word; Shift: TShiftState);
begin
    inherited;
    if ((Key = VK_SPACE) or (Key = VK_RETURN)) and Enabled then
    begin
        m_pressed := False;
        Invalidate;
        Click;
    end;
end;

procedure TncModernButton.DoEnter;
begin
    inherited;
    Invalidate;
end;

procedure TncModernButton.DoExit;
begin
    inherited;
    m_pressed := False;
    Invalidate;
end;

procedure TncModernButton.Paint;
var
    theme: TncCandidateColorTheme;
    draw_rect: TRect;
    text_rect: TRect;
    background_color: TColor;
    border_color: TColor;
    text_color: TColor;
    border_width: Integer;
    is_disabled: Boolean;
    corner_size: Integer;
begin
    is_disabled := not Enabled;

    case m_kind of
        mbkPrimary:
            begin
                background_color := RGB(50, 118, 255);
                border_color := RGB(50, 118, 255);
                text_color := clWhite;
                if m_hot then
                begin
                    background_color := RGB(35, 104, 245);
                    border_color := background_color;
                end;
                if m_pressed then
                begin
                    background_color := RGB(28, 93, 224);
                    border_color := background_color;
                end;
                if is_disabled then
                begin
                    background_color := RGB(202, 216, 241);
                    border_color := RGB(202, 216, 241);
                    text_color := RGB(244, 247, 253);
                end;
            end;
        mbkSubtle:
            begin
                background_color := RGB(245, 247, 250);
                border_color := RGB(220, 225, 232);
                text_color := RGB(70, 78, 90);
                if m_hot then
                begin
                    background_color := RGB(236, 241, 249);
                    border_color := RGB(200, 210, 224);
                end;
                if m_pressed then
                begin
                    background_color := RGB(226, 232, 242);
                    border_color := RGB(184, 195, 211);
                end;
                if is_disabled then
                begin
                    background_color := RGB(248, 249, 251);
                    border_color := RGB(230, 234, 239);
                    text_color := RGB(180, 186, 194);
                end;
            end;
        mbkGhost:
            begin
                theme := nc_candidate_color_theme(m_ghost_color_scheme);
                background_color := theme.background_color;
                Canvas.Brush.Style := bsSolid;
                Canvas.Brush.Color := background_color;
                Canvas.FillRect(ClientRect);
                text_color := theme.text_color;
                if is_disabled then
                    text_color := theme.muted_text_color
                else if m_hot or m_pressed then
                begin
                    text_color := theme.selected_lm_compound_text_color;
                    if m_pressed then
                        background_color := theme.selected_background_color
                    else
                        background_color := theme.active_row_background_color;
                end;
                border_color := background_color;
            end;
    else
        begin
            background_color := clWhite;
            border_color := RGB(208, 215, 226);
            text_color := RGB(48, 55, 66);
            if m_hot then
            begin
                background_color := RGB(244, 248, 255);
                border_color := RGB(120, 159, 232);
                text_color := RGB(32, 80, 168);
            end;
            if m_pressed then
            begin
                background_color := RGB(232, 240, 254);
                border_color := RGB(92, 136, 219);
                text_color := RGB(24, 72, 156);
            end;
            if is_disabled then
            begin
                background_color := RGB(250, 251, 252);
                border_color := RGB(228, 232, 238);
                text_color := RGB(186, 191, 198);
            end;
        end;
    end;

    border_width := 1;
    corner_size := 10;
    if m_default_button and (not is_disabled) then
    begin
        border_width := 2;
    end;

    draw_rect := ClientRect;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := background_color;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Color := border_color;
    Canvas.Pen.Width := border_width;
    Canvas.RoundRect(draw_rect.Left, draw_rect.Top, draw_rect.Right, draw_rect.Bottom, corner_size, corner_size);

    text_rect := draw_rect;
    if m_pressed then
    begin
        OffsetRect(text_rect, 0, 1);
    end;

    Canvas.Brush.Style := bsClear;
    Canvas.Font.Assign(Font);
    Canvas.Font.Color := text_color;
    DrawText(
        Canvas.Handle,
        PChar(m_caption),
        Length(m_caption),
        text_rect,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX
    );

    if m_focusable and Focused and (not is_disabled) then
    begin
        InflateRect(draw_rect, -4, -4);
        Canvas.Brush.Style := bsClear;
        Canvas.Pen.Style := psDot;
        Canvas.Pen.Width := 1;
        Canvas.Pen.Color := RGB(132, 146, 166);
        Canvas.RoundRect(draw_rect.Left, draw_rect.Top, draw_rect.Right, draw_rect.Bottom, 6, 6);
    end;
end;

constructor TncModernCheckBox.Create(AOwner: TComponent);
begin
    inherited Create(AOwner);
    ControlStyle := ControlStyle - [csClickEvents];
    m_caption := '';
    m_checked := False;
    ParentFont := True;
    Font.Name := 'Microsoft YaHei UI';
    Font.Size := 9;
    Width := c_check_width;
    Height := 24;
    TabStop := True;
    DoubleBuffered := True;
    Cursor := crHandPoint;
end;

procedure TncModernCheckBox.set_caption(const value: string);
begin
    if m_caption = value then
    begin
        Exit;
    end;
    m_caption := value;
    Invalidate;
end;

procedure TncModernCheckBox.set_checked(const value: Boolean);
begin
    if m_checked = value then
    begin
        Exit;
    end;
    m_checked := value;
    Invalidate;
end;

procedure TncModernCheckBox.CMMouseEnter(var Message: TMessage);
begin
    inherited;
    m_hot := True;
    Invalidate;
end;

procedure TncModernCheckBox.CMMouseLeave(var Message: TMessage);
begin
    inherited;
    m_hot := False;
    Invalidate;
end;

procedure TncModernCheckBox.CMEnabledChanged(var Message: TMessage);
begin
    inherited;
    Invalidate;
end;

procedure TncModernCheckBox.MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer);
begin
    inherited;
    if Button = mbLeft then
    begin
        SetFocus;
        m_pressed := True;
        Invalidate;
    end;
end;

procedure TncModernCheckBox.MouseUp(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer);
begin
    inherited;
    if Button = mbLeft then
    begin
        if m_pressed and PtInRect(ClientRect, Point(X, Y)) and Enabled then
        begin
            m_checked := not m_checked;
            Click;
        end;
        m_pressed := False;
        Invalidate;
    end;
end;

procedure TncModernCheckBox.KeyDown(var Key: Word; Shift: TShiftState);
begin
    inherited;
    if (Key = VK_SPACE) and Enabled then
    begin
        m_checked := not m_checked;
        Click;
        Invalidate;
        Key := 0;
    end;
end;

procedure TncModernCheckBox.DoEnter;
begin
    inherited;
    Invalidate;
end;

procedure TncModernCheckBox.DoExit;
begin
    inherited;
    m_pressed := False;
    Invalidate;
end;

procedure TncModernCheckBox.Paint;
var
    draw_rect: TRect;
    glyph_rect: TRect;
    text_rect: TRect;
    focus_rect: TRect;
    dpi: Integer;
    box_size: Integer;
    glyph_width: Integer;
    glyph_text: string;
    text_color: TColor;
    glyph_color: TColor;
    glyph_font: TFont;
begin
    draw_rect := ClientRect;
    Canvas.Brush.Color := Color;
    Canvas.FillRect(draw_rect);

    dpi := get_control_scale_dpi(Self);
    box_size := scale_ui_for_dpi(16, dpi);
    if box_size < 16 then
    begin
        box_size := 16;
    end;
    glyph_width := box_size + scale_ui_for_dpi(6, dpi);

    if not Enabled then
    begin
        text_color := RGB(171, 176, 184);
        glyph_color := RGB(171, 176, 184);
    end
    else if m_checked then
    begin
        text_color := RGB(44, 50, 59);
        glyph_color := RGB(50, 118, 255);
        if m_hot then
        begin
            glyph_color := RGB(35, 104, 245);
        end;
    end
    else
    begin
        text_color := RGB(44, 50, 59);
        glyph_color := RGB(112, 122, 136);
        if m_hot then
        begin
            glyph_color := RGB(90, 129, 212);
        end;
    end;

    if m_pressed and Enabled then
    begin
        if m_checked then
        begin
            glyph_color := RGB(28, 93, 224);
        end
        else
        begin
            glyph_color := RGB(84, 122, 204);
        end;
    end;

    glyph_text := '☐';
    if m_checked then
    begin
        glyph_text := '☑';
    end;

    glyph_rect := Rect(0, 0, glyph_width, Height);
    Canvas.Brush.Style := bsClear;
    glyph_font := TFont.Create;
    try
        glyph_font.Assign(Font);
        glyph_font.Name := 'Segoe UI Symbol';
        glyph_font.Height := -scale_ui_for_dpi(18, dpi);
        Canvas.Font.Assign(glyph_font);
        Canvas.Font.Color := glyph_color;
        DrawText(Canvas.Handle, PChar(glyph_text), Length(glyph_text), glyph_rect,
            DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    finally
        glyph_font.Free;
    end;

    text_rect := Rect(glyph_rect.Right + scale_ui_for_dpi(4, dpi), 0, Width, Height);
    Canvas.Font.Assign(Font);
    Canvas.Font.Color := text_color;
    DrawText(Canvas.Handle, PChar(m_caption), Length(m_caption), text_rect, DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);

    if Focused and Enabled then
    begin
        focus_rect := Rect(
            glyph_rect.Right + scale_ui_for_dpi(2, dpi),
            scale_ui_for_dpi(2, dpi),
            Width - scale_ui_for_dpi(2, dpi),
            Height - scale_ui_for_dpi(2, dpi)
        );
        Canvas.Brush.Style := bsClear;
        Canvas.Pen.Style := psDot;
        Canvas.Pen.Width := 1;
        Canvas.Pen.Color := RGB(132, 146, 166);
        Canvas.RoundRect(
            focus_rect.Left,
            focus_rect.Top,
            focus_rect.Right,
            focus_rect.Bottom,
            scale_ui_for_dpi(4, dpi),
            scale_ui_for_dpi(4, dpi)
        );
    end;
end;

procedure TncFlatPageControl.CreateParams(var Params: TCreateParams);
begin
    inherited CreateParams(Params);
    Params.ExStyle := Params.ExStyle and (not WS_EX_CLIENTEDGE);
end;

const
    c_ui_accent = $00FF7632; // RGB(50, 118, 255)
    c_ui_text = $002D2520; // RGB(32, 37, 45)
    c_ui_text_secondary = $00827268; // RGB(104, 114, 130)
    c_ui_back = $00F8F5F3; // RGB(243, 245, 248)
    c_ui_card_border = $00EBE4E0; // RGB(224, 228, 235)
    c_ui_nav_back = $00F6F1ED; // RGB(237, 241, 246)
    c_ui_nav_hot = $00F0E8E2; // RGB(226, 232, 240)
    c_ui_nav_border = $00EAE3DE; // RGB(222, 227, 234)
    c_ui_icon_font = 'Segoe MDL2 Assets';

type
    TWinControlAccess = class(TWinControl);

var
    g_icon_font_checked: Boolean = False;
    g_icon_font_present: Boolean = False;

function icon_font_present: Boolean;
begin
    if not g_icon_font_checked then
    begin
        g_icon_font_present := Screen.Fonts.IndexOf(c_ui_icon_font) >= 0;
        g_icon_font_checked := True;
    end;
    Result := g_icon_font_present;
end;

function parent_back_color(const control: TControl): TColor;
begin
    Result := c_ui_back;
    if (control <> nil) and (control.Parent <> nil) then
    begin
        Result := TWinControlAccess(control.Parent).Color;
    end;
end;

constructor TncNavBar.Create(AOwner: TComponent);
begin
    inherited Create(AOwner);
    ControlStyle := ControlStyle + [csOpaque];
    DoubleBuffered := True;
    TabStop := True;
    m_hot := -1;
    m_pages := nil;
    m_glyphs := '';
    m_title := '';
    m_subtitle := '';
end;

procedure TncNavBar.set_title(const value: string);
begin
    if m_title <> value then
    begin
        m_title := value;
        Invalidate;
    end;
end;

procedure TncNavBar.set_subtitle(const value: string);
begin
    if m_subtitle <> value then
    begin
        m_subtitle := value;
        Invalidate;
    end;
end;

function TncNavBar.get_selected: Integer;
begin
    Result := -1;
    if m_pages <> nil then
    begin
        Result := m_pages.ActivePageIndex;
    end;
end;

function TncNavBar.item_rect(const index: Integer): TRect;
var
    dpi: Integer;
    top: Integer;
begin
    dpi := get_control_scale_dpi(Self);
    top := scale_ui_for_dpi(88, dpi) + index * scale_ui_for_dpi(42, dpi);
    Result := Rect(scale_ui_for_dpi(12, dpi), top, ClientWidth - scale_ui_for_dpi(12, dpi),
        top + scale_ui_for_dpi(38, dpi));
end;

function TncNavBar.item_at(const X: Integer; const Y: Integer): Integer;
var
    index: Integer;
begin
    Result := -1;
    if m_pages = nil then
    begin
        Exit;
    end;
    for index := 0 to m_pages.PageCount - 1 do
    begin
        if PtInRect(item_rect(index), Point(X, Y)) then
        begin
            Exit(index);
        end;
    end;
end;

procedure TncNavBar.select_page(const index: Integer);
begin
    if (m_pages = nil) or (index < 0) or (index >= m_pages.PageCount) or
        (index = m_pages.ActivePageIndex) then
    begin
        Exit;
    end;
    m_pages.ActivePageIndex := index;
    Invalidate;
    if Assigned(m_on_change) then
    begin
        m_on_change(Self);
    end;
end;

procedure TncNavBar.CMMouseLeave(var Message: TMessage);
begin
    inherited;
    if m_hot >= 0 then
    begin
        m_hot := -1;
        Invalidate;
    end;
end;

procedure TncNavBar.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
    inherited;
    Message.Result := Message.Result or DLGC_WANTARROWS;
end;

procedure TncNavBar.MouseMove(Shift: TShiftState; X: Integer; Y: Integer);
var
    index: Integer;
begin
    inherited;
    index := item_at(X, Y);
    if index <> m_hot then
    begin
        m_hot := index;
        Invalidate;
    end;
    if index >= 0 then
        Cursor := crHandPoint
    else
        Cursor := crDefault;
end;

procedure TncNavBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X: Integer; Y: Integer);
begin
    inherited;
    if Button = mbLeft then
    begin
        select_page(item_at(X, Y));
    end;
end;

procedure TncNavBar.KeyDown(var Key: Word; Shift: TShiftState);
begin
    inherited;
    if m_pages = nil then
    begin
        Exit;
    end;
    case Key of
        VK_UP, VK_LEFT:
            select_page(Max(0, Selected - 1));
        VK_DOWN, VK_RIGHT:
            select_page(Min(m_pages.PageCount - 1, Selected + 1));
        VK_HOME:
            select_page(0);
        VK_END:
            select_page(m_pages.PageCount - 1);
    else
        Exit;
    end;
    Key := 0;
end;

procedure TncNavBar.DoEnter;
begin
    inherited;
    Invalidate;
end;

procedure TncNavBar.DoExit;
begin
    inherited;
    Invalidate;
end;

procedure TncNavBar.Paint;
var
    dpi: Integer;
    index: Integer;
    item: TRect;
    glyph_rect: TRect;
    text_rect: TRect;
    bar_rect: TRect;
    corner: Integer;
    caption: string;
    glyph: string;
    is_selected: Boolean;
begin
    dpi := get_control_scale_dpi(Self);
    corner := scale_ui_for_dpi(10, dpi);
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := c_ui_nav_back;
    Canvas.FillRect(ClientRect);
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := c_ui_nav_border;
    Canvas.MoveTo(ClientWidth - 1, 0);
    Canvas.LineTo(ClientWidth - 1, ClientHeight);

    Canvas.Brush.Style := bsClear;
    Canvas.Font.Assign(Font);
    Canvas.Font.Height := -scale_ui_for_dpi(18, dpi);
    Canvas.Font.Style := [fsBold];
    Canvas.Font.Color := c_ui_text;
    Canvas.TextOut(scale_ui_for_dpi(24, dpi), scale_ui_for_dpi(22, dpi), m_title);
    Canvas.Font.Height := -scale_ui_for_dpi(12, dpi);
    Canvas.Font.Style := [];
    Canvas.Font.Color := c_ui_text_secondary;
    Canvas.TextOut(scale_ui_for_dpi(24, dpi), scale_ui_for_dpi(50, dpi), m_subtitle);

    if m_pages = nil then
    begin
        Exit;
    end;
    for index := 0 to m_pages.PageCount - 1 do
    begin
        item := item_rect(index);
        is_selected := index = m_pages.ActivePageIndex;
        if is_selected or (index = m_hot) then
        begin
            Canvas.Brush.Style := bsSolid;
            if is_selected then
            begin
                Canvas.Brush.Color := clWhite;
                Canvas.Pen.Color := c_ui_nav_border;
            end
            else
            begin
                Canvas.Brush.Color := c_ui_nav_hot;
                Canvas.Pen.Color := c_ui_nav_hot;
            end;
            Canvas.RoundRect(item.Left, item.Top, item.Right, item.Bottom, corner, corner);
        end;
        if is_selected then
        begin
            bar_rect := Rect(item.Left + scale_ui_for_dpi(1, dpi),
                item.Top + scale_ui_for_dpi(11, dpi),
                item.Left + scale_ui_for_dpi(4, dpi),
                item.Bottom - scale_ui_for_dpi(11, dpi));
            Canvas.Brush.Style := bsSolid;
            Canvas.Brush.Color := c_ui_accent;
            Canvas.Pen.Color := c_ui_accent;
            Canvas.RoundRect(bar_rect.Left, bar_rect.Top, bar_rect.Right, bar_rect.Bottom,
                scale_ui_for_dpi(3, dpi), scale_ui_for_dpi(3, dpi));
        end;

        Canvas.Brush.Style := bsClear;
        text_rect := Rect(item.Left + scale_ui_for_dpi(16, dpi), item.Top, item.Right, item.Bottom);
        if icon_font_present and (index < Length(m_glyphs)) then
        begin
            glyph := m_glyphs[index + 1];
            glyph_rect := Rect(item.Left + scale_ui_for_dpi(12, dpi), item.Top,
                item.Left + scale_ui_for_dpi(40, dpi), item.Bottom);
            Canvas.Font.Name := c_ui_icon_font;
            Canvas.Font.Height := -scale_ui_for_dpi(16, dpi);
            Canvas.Font.Style := [];
            if is_selected then
                Canvas.Font.Color := c_ui_accent
            else
                Canvas.Font.Color := c_ui_text_secondary;
            DrawText(Canvas.Handle, PChar(glyph), Length(glyph), glyph_rect,
                DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
            text_rect.Left := item.Left + scale_ui_for_dpi(48, dpi);
        end;
        caption := m_pages.Pages[index].Caption;
        Canvas.Font.Assign(Font);
        Canvas.Font.Height := -scale_ui_for_dpi(13, dpi);
        if is_selected then
        begin
            Canvas.Font.Color := c_ui_text;
            Canvas.Font.Style := [fsBold];
        end
        else
        begin
            Canvas.Font.Color := RGB(60, 68, 80);
            Canvas.Font.Style := [];
        end;
        DrawText(Canvas.Handle, PChar(caption), Length(caption), text_rect,
            DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS);
        if is_selected and Focused then
        begin
            Canvas.Brush.Style := bsClear;
            Canvas.Pen.Style := psDot;
            Canvas.Pen.Color := RGB(132, 146, 166);
            Canvas.RoundRect(item.Left + scale_ui_for_dpi(3, dpi), item.Top + scale_ui_for_dpi(3, dpi),
                item.Right - scale_ui_for_dpi(3, dpi), item.Bottom - scale_ui_for_dpi(3, dpi),
                corner, corner);
            Canvas.Pen.Style := psSolid;
        end;
    end;
end;

constructor TncSectionCard.Create(AOwner: TComponent);
begin
    inherited Create(AOwner);
    BevelOuter := bvNone;
    ParentBackground := False;
    ShowCaption := False;
    FullRepaint := True;
    DoubleBuffered := True;
    Color := clWhite;
end;

procedure TncSectionCard.Paint;
var
    corner: Integer;
begin
    corner := scale_ui_for_dpi(12, get_control_scale_dpi(Self));
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := parent_back_color(Self);
    Canvas.FillRect(ClientRect);
    Canvas.Brush.Color := Color;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := c_ui_card_border;
    Canvas.RoundRect(0, 0, ClientWidth, ClientHeight, corner, corner);
end;

constructor TncKeyCap.Create(AOwner: TComponent);
begin
    inherited Create(AOwner);
    ControlStyle := ControlStyle + [csOpaque];
    DoubleBuffered := True;
    m_caption := '';
    Width := 30;
    Height := 24;
end;

procedure TncKeyCap.set_caption(const value: string);
begin
    if m_caption <> value then
    begin
        m_caption := value;
        Invalidate;
    end;
end;

procedure TncKeyCap.CMEnabledChanged(var Message: TMessage);
begin
    inherited;
    Invalidate;
end;

procedure TncKeyCap.Paint;
var
    dpi: Integer;
    corner: Integer;
    face: TRect;
    text_rect: TRect;
    is_key: Boolean;
begin
    dpi := get_control_scale_dpi(Self);
    corner := scale_ui_for_dpi(8, dpi);
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := parent_back_color(Self);
    Canvas.FillRect(ClientRect);
    is_key := Enabled and (m_caption <> '') and (m_caption <> c_no_key_caption);
    face := ClientRect;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    if is_key then
    begin
        // A key cap: a darker edge below the face.
        Canvas.Brush.Color := RGB(214, 220, 229);
        Canvas.Pen.Color := RGB(196, 204, 216);
        Canvas.RoundRect(face.Left, face.Top, face.Right, face.Bottom, corner, corner);
        Canvas.Brush.Color := RGB(251, 252, 253);
        Canvas.RoundRect(face.Left, face.Top, face.Right,
            face.Bottom - scale_ui_for_dpi(2, dpi), corner, corner);
    end
    else
    begin
        Canvas.Brush.Color := RGB(246, 247, 249);
        Canvas.Pen.Color := RGB(228, 232, 238);
        Canvas.RoundRect(face.Left, face.Top, face.Right, face.Bottom, corner, corner);
    end;
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Assign(Font);
    if Length(m_caption) <= 1 then
    begin
        Canvas.Font.Name := 'Segoe UI';
        Canvas.Font.Height := -scale_ui_for_dpi(15, dpi);
        Canvas.Font.Style := [fsBold];
    end;
    if is_key then
        Canvas.Font.Color := RGB(40, 46, 56)
    else
        Canvas.Font.Color := RGB(176, 182, 192);
    text_rect := face;
    if is_key then
    begin
        text_rect.Bottom := text_rect.Bottom - scale_ui_for_dpi(2, dpi);
    end;
    DrawText(Canvas.Handle, PChar(m_caption), Length(m_caption), text_rect,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
end;

// The width a key cap needs for its caption.
function key_cap_width(const cap: TncKeyCap): Integer;
var
    bitmap: TBitmap;
    dpi: Integer;
begin
    dpi := get_control_scale_dpi(cap);
    Result := scale_ui_for_dpi(c_key_cap_width, dpi);
    if Length(cap.Caption) <= 1 then
    begin
        Exit;
    end;
    bitmap := TBitmap.Create;
    try
        bitmap.Canvas.Font.Assign(cap.Font);
        Result := Max(Result, bitmap.Canvas.TextWidth(cap.Caption) + scale_ui_for_dpi(18, dpi));
    finally
        bitmap.Free;
    end;
end;

procedure TncSettingsForm.CreateParams(var Params: TCreateParams);
begin
    inherited CreateParams(Params);
    Params.ExStyle := (Params.ExStyle or WS_EX_APPWINDOW) and (not WS_EX_TOOLWINDOW);
    Params.WndParent := 0;
end;

function create_label(const owner: TComponent; const parent: TWinControl; const caption: string;
    const top: Integer): TLabel;
begin
    Result := TLabel.Create(owner);
    Result.Parent := parent;
    Result.Left := scale_ui(c_label_left);
    Result.Top := top + scale_ui(4);
    Result.Caption := caption;
end;

function create_section_group(const owner: TComponent; const parent: TWinControl; const caption: string;
    const top: Integer; const height: Integer): TPanel;
var
    title_label: TLabel;
    section_width: Integer;
begin
    section_width := scale_ui(c_section_width);
    if (parent <> nil) and (parent.ClientWidth > (scale_ui(c_section_left) * 2)) then
    begin
        section_width := parent.ClientWidth - (scale_ui(c_section_left) * 2);
    end;

    Result := TncSectionCard.Create(owner);
    Result.Parent := parent;
    Result.Left := scale_ui(c_section_left);
    Result.Top := top;
    Result.Width := section_width;
    Result.Height := scale_ui(height);
    Result.ParentFont := True;
    Result.Anchors := [akLeft, akTop, akRight];

    if caption <> '' then
    begin
        title_label := TLabel.Create(Result);
        title_label.Parent := Result;
        title_label.Left := scale_ui(c_label_left);
        title_label.Top := scale_ui(c_section_title_top);
        title_label.Caption := caption;
        title_label.Font.Style := [fsBold];
        title_label.Font.Size := 10;
        title_label.Font.Color := c_ui_text;
    end;
end;

// The height of a card whose last control is last: its bottom and a margin.
procedure fit_section_height(const group: TPanel; const last: TControl);
begin
    group.Height := last.Top + last.Height + scale_ui(c_section_bottom_padding);
end;

function create_key_cap(const owner: TComponent; const parent: TWinControl; const left: Integer;
    const top: Integer): TncKeyCap;
begin
    Result := TncKeyCap.Create(owner);
    Result.Parent := parent;
    Result.ParentFont := True;
    Result.SetBounds(left, top, scale_ui(c_key_cap_width), scale_ui(c_key_cap_height));
end;

function create_side_label(const owner: TComponent; const parent: TWinControl; const caption: string;
    const left: Integer; const top: Integer): TLabel;
begin
    Result := TLabel.Create(owner);
    Result.Parent := parent;
    Result.Left := left;
    Result.Top := top;
    Result.Caption := caption;
    Result.Font.Color := c_ui_text_secondary;
end;

function create_page_scroll_box(const owner: TComponent;
    const tab_sheet: TTabSheet): TScrollBox;
begin
    Result := TScrollBox.Create(owner);
    Result.Parent := tab_sheet;
    Result.Align := alClient;
    Result.BorderStyle := bsNone;
    Result.AutoScroll := True;
    Result.HorzScrollBar.Visible := False;
    Result.VertScrollBar.Tracking := True;
    Result.ParentColor := True;
    Result.TabStop := False;
end;

function measure_wrapped_label_height(const font: TFont; const text: string; const width: Integer): Integer;
var
    dc: HDC;
    old_font: HGDIOBJ;
    calc_rect: TRect;
begin
    Result := 20;
    if (font = nil) or (width <= 0) or (text = '') then
    begin
        Exit;
    end;

    dc := GetDC(0);
    if dc = 0 then
    begin
        Exit;
    end;
    try
        old_font := SelectObject(dc, font.Handle);
        try
            calc_rect := Rect(0, 0, width, 0);
            DrawText(dc, PChar(text), Length(text), calc_rect, DT_CALCRECT or DT_WORDBREAK or DT_NOPREFIX);
            Result := calc_rect.Bottom - calc_rect.Top + 4;
            if Result < 20 then
            begin
                Result := 20;
            end;
        finally
            SelectObject(dc, old_font);
        end;
    finally
        ReleaseDC(0, dc);
    end;
end;

function create_hint_label(const owner: TComponent; const parent: TWinControl; const caption: string;
    const left: Integer; const top: Integer; const width: Integer): TLabel;
begin
    Result := TLabel.Create(owner);
    Result.Parent := parent;
    Result.Left := left;
    Result.Top := top;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Width := width;
    Result.Height := measure_wrapped_label_height(Result.Font, caption, width);
    Result.Caption := caption;
    Result.Font.Color := c_ui_text_secondary;
end;

function get_ui_scale_dpi: Integer;
begin
    Result := Screen.PixelsPerInch;
    if Result <= 0 then
    begin
        Result := c_nc_base_dpi;
    end;
end;

function scale_ui(const value: Integer): Integer;
begin
    Result := nc_scale_for_dpi(value, get_ui_scale_dpi);
end;

function get_window_dpi(const wnd: HWND): Integer;
begin
    Result := c_nc_base_dpi;
    if not try_get_dpi_for_window(wnd, Result) then
    begin
        if not try_get_monitor_dpi_for_window(wnd, Result) then
        begin
            Result := c_nc_base_dpi;
        end;
    end;
    if Result <= 0 then
    begin
        Result := get_ui_scale_dpi;
    end;
end;

function get_control_scale_dpi(const control: TControl): Integer;
var
    win_control: TWinControl;
begin
    Result := get_ui_scale_dpi;
    if control = nil then
    begin
        Exit;
    end;

    if control is TWinControl then
    begin
        win_control := TWinControl(control);
        if win_control.HandleAllocated then
        begin
            Result := get_window_dpi(win_control.Handle);
            Exit;
        end;
    end;

    if (control.Parent <> nil) and control.Parent.HandleAllocated then
    begin
        Result := get_window_dpi(control.Parent.Handle);
    end;
end;

function scale_ui_for_dpi(const value: Integer; const dpi: Integer): Integer;
begin
    Result := nc_scale_for_dpi(value, dpi);
end;

function measure_font_height(const font: TFont): Integer;
var
    dc: HDC;
    old_font: HGDIOBJ;
    metrics: TTextMetric;
begin
    Result := 12;
    if font = nil then
    begin
        Exit;
    end;

    dc := GetDC(0);
    if dc = 0 then
    begin
        Exit;
    end;
    try
        old_font := SelectObject(dc, font.Handle);
        try
            if GetTextMetrics(dc, metrics) then
            begin
                Result := metrics.tmHeight;
            end;
        finally
            SelectObject(dc, old_font);
        end;
    finally
        ReleaseDC(0, dc);
    end;
end;

function calculate_checkbox_height(const font: TFont): Integer;
begin
    Result := calculate_checkbox_height_for_dpi(font, get_ui_scale_dpi);
end;

function calculate_checkbox_height_for_dpi(const font: TFont; const dpi: Integer): Integer;
var
    min_height: Integer;
begin
    min_height := scale_ui_for_dpi(24, dpi);
    Result := measure_font_height(font) + scale_ui_for_dpi(10, dpi);
    if Result < min_height then
    begin
        Result := min_height;
    end;
end;

function create_check_box(const owner: TComponent; const parent: TWinControl; const top: Integer;
    const caption: string; const on_click: TNotifyEvent): TncModernCheckBox;
begin
    Result := TncModernCheckBox.Create(owner);
    Result.Parent := parent;
    Result.ParentFont := True;
    Result.Left := scale_ui(c_label_left);
    Result.Top := top;
    Result.Width := scale_ui(c_check_width);
    if (parent <> nil) and (parent.ClientWidth > (scale_ui(c_label_left) * 2)) then
    begin
        Result.Width := parent.ClientWidth - (scale_ui(c_label_left) * 2);
    end;
    Result.Height := calculate_checkbox_height_for_dpi(Result.Font, get_control_scale_dpi(parent));
    if parent is TPanel then
    begin
        Result.Color := TPanel(parent).Color;
    end
    else
    begin
        Result.Color := clWhite;
    end;
    Result.Caption := caption;
    Result.OnClick := on_click;
end;

function create_browse_button(const owner: TComponent; const parent: TWinControl; const top: Integer;
    const on_click: TNotifyEvent): TncModernButton;
begin
    Result := TncModernButton.Create(owner);
    Result.Parent := parent;
    Result.Left := scale_ui(c_control_left + c_path_edit_width + c_browse_button_gap);
    Result.Top := top - scale_ui(1);
    Result.Width := scale_ui(c_browse_button_width);
    Result.Height := scale_ui(c_button_height);
    Result.Caption := SButtonBrowse;
    Result.OnClick := on_click;
    Result.VisualKind := mbkSecondary;
end;

function create_action_button(const owner: TComponent; const parent: TWinControl; const left: Integer;
    const top: Integer; const caption: string; const on_click: TNotifyEvent): TncModernButton;
begin
    Result := TncModernButton.Create(owner);
    Result.Parent := parent;
    Result.Left := left;
    Result.Top := top;
    Result.Width := scale_ui(c_action_button_width);
    Result.Height := scale_ui(c_button_height);
    Result.Caption := caption;
    Result.OnClick := on_click;
    Result.VisualKind := mbkSubtle;
end;

function normalize_path_override(const edit_text: string; const default_path: string): string;
begin
    Result := Trim(edit_text);
    if Result = '' then
    begin
        Result := default_path;
    end;
end;

function build_default_log_config_value: TncLogConfig;
begin
    Result.enabled := False;
    Result.level := ll_info;
    Result.max_size_kb := 1024;
    Result.log_path := get_default_log_path;
end;

constructor TncSettingsForm.Create(AOwner: TComponent);
begin
    inherited CreateNew(AOwner);
    m_candidate_preview_window := nil;
    m_dirty := False;
    m_applied := False;
    m_scaled_dpi := get_ui_scale_dpi;
    m_engine_config := nc_default_engine_config;
    m_log_config := build_default_log_config_value;
    m_status_widget_visible := True;
    m_status_widget_transparency := c_default_status_widget_transparency;
    configure_form;
    configure_tabs;
    configure_buttons;
    add_general_controls;
    add_appearance_controls;
    add_fuzzy_pinyin_controls;
    add_key_controls;
    add_shortcut_controls;
    add_custom_phrase_controls;
    add_advanced_controls;
    fit_section_groups_to_pages;
    load_from_config;
end;

destructor TncSettingsForm.Destroy;
begin
    m_loading_custom_phrases := True;
    if m_custom_phrase_grid <> nil then
    begin
        m_custom_phrase_grid.OnSetEditText := nil;
        TncCustomPhraseGrid(m_custom_phrase_grid).OnResize := nil;
    end;
    FreeAndNil(m_candidate_preview_window);
    inherited Destroy;
end;

class function TncSettingsForm.ExecuteDialog(const owner: TComponent; var config: TncEngineConfig;
    var log_config: TncLogConfig; var status_widget_visible: Boolean; var status_widget_transparency: Integer;
    const on_apply: TncApplySettingsProc; const on_clear_user_dictionary: TncClearUserDictionaryProc;
    const on_preview_status_widget: TncPreviewStatusWidgetProc;
    const on_import_user_words: TncImportUserWordsProc;
    const on_export_user_words: TncExportUserWordsProc;
    const on_forget_user_words: TncForgetUserWordsProc): Boolean;
var
    form: TncSettingsForm;
begin
    form := TncSettingsForm.Create(owner);
    try
        form.m_engine_config := config;
        form.m_log_config := log_config;
        form.m_status_widget_visible := status_widget_visible;
        form.m_status_widget_transparency := nc_clamp_status_widget_transparency(status_widget_transparency);
        form.m_preview_status_widget_proc := on_preview_status_widget;
        form.m_apply_proc := on_apply;
        form.m_clear_user_dictionary_proc := on_clear_user_dictionary;
        form.m_import_user_words_proc := on_import_user_words;
        form.m_export_user_words_proc := on_export_user_words;
        form.m_forget_user_words_proc := on_forget_user_words;
        form.load_from_config;
        form.ShowModal;
        config := form.m_engine_config;
        log_config := form.m_log_config;
        status_widget_visible := form.m_status_widget_visible;
        status_widget_transparency := form.m_status_widget_transparency;
        Result := form.m_applied;
    finally
        try
            // Cancel, Esc, close and exceptions all restore the last applied value.
            if Assigned(on_preview_status_widget) then
                on_preview_status_widget(form.m_status_widget_transparency,
                    form.m_engine_config.candidate_color_scheme, False);
        finally
            form.Free;
        end;
    end;
end;

procedure TncSettingsForm.configure_form;
begin
    BorderStyle := bsDialog;
    BorderIcons := [biSystemMenu];
    Caption := SSettingsTitle;
    ClientWidth := scale_ui(c_dialog_width);
    ClientHeight := scale_ui(c_dialog_height);
    Position := poScreenCenter;
    if (Application.Icon <> nil) and (Application.Icon.Handle <> 0) then
    begin
        Icon.Assign(Application.Icon);
    end;
    Font.Name := 'Microsoft YaHei UI';
    Font.Size := 9;
    Color := c_ui_back;
end;

procedure TncSettingsForm.update_dialog_height_for_content;
var
    tab_sheet: TTabSheet;
    content_parent: TWinControl;
    control: TControl;
    display_rect: TRect;
    work_area: TRect;
    monitor_info: TMonitorInfo;
    monitor_handle: HMONITOR;
    tab_index: Integer;
    control_index: Integer;
    max_content_bottom: Integer;
    max_content_right: Integer;
    tab_strip_height: Integer;
    page_nonclient_width: Integer;
    desired_page_client_height: Integer;
    desired_page_client_width: Integer;
    desired_client_height: Integer;
    desired_client_width: Integer;
    max_client_height: Integer;
    max_client_width: Integer;
    nonclient_height: Integer;
    nonclient_width: Integer;
    work_area_margin: Integer;
    target_left: Integer;
    target_top: Integer;
    dpi: Integer;
begin
    if m_page_control = nil then
    begin
        Exit;
    end;

    m_page_control.HandleNeeded;
    dpi := get_window_dpi(Handle);
    if dpi <= 0 then
    begin
        dpi := c_nc_base_dpi;
    end;
    display_rect := m_page_control.DisplayRect;
    tab_strip_height := m_page_control.Height - (display_rect.Bottom - display_rect.Top);
    if tab_strip_height < 0 then
    begin
        tab_strip_height := 0;
    end;
    page_nonclient_width := m_page_control.Width - (display_rect.Right - display_rect.Left);
    if page_nonclient_width < 0 then
    begin
        page_nonclient_width := 0;
    end;

    max_content_bottom := 0;
    max_content_right := 0;
    for tab_index := 0 to m_page_control.PageCount - 1 do
    begin
        tab_sheet := m_page_control.Pages[tab_index];
        if tab_sheet = nil then
        begin
            Continue;
        end;

        content_parent := tab_sheet;
        if (tab_sheet.ControlCount = 1) and
            (tab_sheet.Controls[0] is TScrollBox) then
        begin
            content_parent := TScrollBox(tab_sheet.Controls[0]);
        end;

        for control_index := 0 to content_parent.ControlCount - 1 do
        begin
            control := content_parent.Controls[control_index];
            if (control <> nil) and control.Visible then
            begin
                if (control.Top + control.Height) > max_content_bottom then
                begin
                    max_content_bottom := control.Top + control.Height;
                end;
                if (control.Left + control.Width) > max_content_right then
                begin
                    max_content_right := control.Left + control.Width;
                end;
            end;
        end;
    end;

    desired_page_client_height := max_content_bottom + scale_ui_for_dpi(c_first_section_top, dpi);
    desired_page_client_width := max_content_right + scale_ui_for_dpi(c_section_left, dpi);
    desired_client_width := m_nav.Width + page_nonclient_width + desired_page_client_width;
    desired_client_height := tab_strip_height + desired_page_client_height + scale_ui_for_dpi(c_footer_height, dpi);
    if desired_client_width < scale_ui_for_dpi(c_dialog_width, dpi) then
    begin
        desired_client_width := scale_ui_for_dpi(c_dialog_width, dpi);
    end;
    if desired_client_height < (scale_ui_for_dpi(c_footer_height, dpi) + scale_ui_for_dpi(220, dpi)) then
    begin
        desired_client_height := scale_ui_for_dpi(c_footer_height, dpi) + scale_ui_for_dpi(220, dpi);
    end;

    work_area_margin := scale_ui_for_dpi(8, dpi);
    work_area := Rect(0, 0, Screen.Width, Screen.Height);
    monitor_handle := MonitorFromWindow(Handle, MONITOR_DEFAULTTONEAREST);
    FillChar(monitor_info, SizeOf(monitor_info), 0);
    monitor_info.cbSize := SizeOf(monitor_info);
    if (monitor_handle <> 0) and GetMonitorInfo(monitor_handle, @monitor_info) then
    begin
        work_area := monitor_info.rcWork;
    end;

    nonclient_width := Max(0, Width - ClientWidth);
    nonclient_height := Max(0, Height - ClientHeight);
    max_client_width := (work_area.Right - work_area.Left) -
        nonclient_width - (work_area_margin * 2);
    max_client_height := (work_area.Bottom - work_area.Top) -
        nonclient_height - (work_area_margin * 2);
    if max_client_width > 0 then
    begin
        desired_client_width := Min(desired_client_width, max_client_width);
    end;
    if max_client_height > 0 then
    begin
        desired_client_height := Min(desired_client_height, max_client_height);
    end;

    if ClientWidth <> desired_client_width then
    begin
        ClientWidth := desired_client_width;
    end;
    if ClientHeight <> desired_client_height then
    begin
        ClientHeight := desired_client_height;
    end;

    target_left := Left;
    target_top := Top;
    if target_left < (work_area.Left + work_area_margin) then
    begin
        target_left := work_area.Left + work_area_margin;
    end;
    if (target_left + Width) > (work_area.Right - work_area_margin) then
    begin
        target_left := work_area.Right - work_area_margin - Width;
    end;
    if target_top < (work_area.Top + work_area_margin) then
    begin
        target_top := work_area.Top + work_area_margin;
    end;
    if (target_top + Height) > (work_area.Bottom - work_area_margin) then
    begin
        target_top := work_area.Bottom - work_area_margin - Height;
    end;
    if (Left <> target_left) or (Top <> target_top) then
    begin
        SetBounds(target_left, target_top, Width, Height);
    end;
    update_website_link_layout;
end;

procedure TncSettingsForm.fit_section_groups_to_pages;
var
    tab_sheet: TTabSheet;
    content_parent: TScrollBox;
    control: TControl;
    tab_index: Integer;
    control_index: Integer;
begin
    // The group that makes a page's scroll bar appear keeps the width it got
    // without the bar while the groups above it shrink with the page, and
    // came out wider than them once the dialog had grown and the bar was
    // gone. Equal widths from here on follow the page alike.
    for tab_index := 0 to m_page_control.PageCount - 1 do
    begin
        tab_sheet := m_page_control.Pages[tab_index];
        if (tab_sheet = nil) or (tab_sheet.ControlCount <> 1) or
            (not (tab_sheet.Controls[0] is TScrollBox)) then
        begin
            Continue;
        end;
        content_parent := TScrollBox(tab_sheet.Controls[0]);
        for control_index := 0 to content_parent.ControlCount - 1 do
        begin
            control := content_parent.Controls[control_index];
            if (control is TPanel) and (content_parent.ClientWidth > control.Left * 2) then
            begin
                control.Width := content_parent.ClientWidth - (control.Left * 2);
            end;
        end;
    end;
end;

procedure TncSettingsForm.normalize_dialog_client_width_for_dpi(const dpi: Integer);
var
    desired_client_width: Integer;
begin
    desired_client_width := scale_ui_for_dpi(c_dialog_width, dpi);
    if desired_client_width <= 0 then
    begin
        Exit;
    end;
    if ClientWidth <> desired_client_width then
    begin
        ClientWidth := desired_client_width;
    end;
end;

procedure TncSettingsForm.DoShow;
var
    dpi: Integer;
begin
    inherited;
    HandleNeeded;
    dpi := get_window_dpi(Handle);
    if dpi <= 0 then
    begin
        dpi := c_nc_base_dpi;
    end;
    if m_scaled_dpi <> dpi then
    begin
        ScaleForPPI(dpi);
        m_scaled_dpi := dpi;
    end;
    normalize_dialog_client_width_for_dpi(dpi);
    update_scaled_control_metrics;
    update_dialog_height_for_content;
    SetWindowPos(
        Handle,
        HWND_TOPMOST,
        0,
        0,
        0,
        0,
        SWP_NOMOVE or SWP_NOSIZE or SWP_NOOWNERZORDER or SWP_SHOWWINDOW
    );
    SetWindowPos(
        Handle,
        HWND_NOTOPMOST,
        0,
        0,
        0,
        0,
        SWP_NOMOVE or SWP_NOSIZE or SWP_NOOWNERZORDER
    );
    BringWindowToTop(Handle);
    SetForegroundWindow(Handle);
    SetActiveWindow(Handle);
    preview_status_widget;
end;

procedure TncSettingsForm.WMDpiChanged(var Message: TMessage);
var
    dpi: Integer;
begin
    inherited;
    dpi := Integer(Message.WParam) and $FFFF;
    if dpi <= 0 then
    begin
        dpi := get_window_dpi(Handle);
    end;
    if dpi <= 0 then
    begin
        dpi := c_nc_base_dpi;
    end;

    m_scaled_dpi := dpi;
    normalize_dialog_client_width_for_dpi(dpi);
    update_scaled_control_metrics;
    update_dialog_height_for_content;
    update_candidate_preview;
end;

procedure TncSettingsForm.update_scaled_control_metrics;
var
    dpi: Integer;
    fuzzy_rule: TncFuzzyPinyinRule;
    action: TncShortcutAction;

    procedure update_check_box_metrics(const control: TncModernCheckBox);
    begin
        if control = nil then
        begin
            Exit;
        end;
        control.Height := calculate_checkbox_height_for_dpi(control.Font, dpi);
        control.Invalidate;
    end;
begin
    dpi := get_window_dpi(Handle);
    if dpi <= 0 then
    begin
        dpi := c_nc_base_dpi;
    end;
    m_scaled_dpi := dpi;
    update_check_box_metrics(m_chk_full_width_mode);
    update_check_box_metrics(m_chk_auto_english);
    update_check_box_metrics(m_chk_wubi_context_order);
    update_check_box_metrics(m_chk_shuangpin_full_pinyin);
    update_check_box_metrics(m_chk_tab_memory);
    update_check_box_metrics(m_chk_emoji_candidates);
    update_check_box_metrics(m_chk_reading_hint);
    update_check_box_metrics(m_chk_remember_program_mode);
    update_check_box_metrics(m_chk_decimal_period_after_digit);
    update_check_box_metrics(m_chk_fuzzy_pinyin_enabled);
    for fuzzy_rule := Low(TncFuzzyPinyinRule) to
        High(TncFuzzyPinyinRule) do
    begin
        update_check_box_metrics(m_chk_fuzzy_pinyin_rules[fuzzy_rule]);
    end;
    update_check_box_metrics(m_chk_show_status_widget);
    update_check_box_metrics(m_chk_input_mode_hint);
    update_check_box_metrics(m_chk_candidate_at_input_start);
    for action := Low(TncShortcutAction) to High(TncShortcutAction) do
        update_check_box_metrics(m_chk_shortcut_enabled[action]);
    update_check_box_metrics(m_chk_log_enabled);
    update_check_box_metrics(m_chk_debug_mode);
    update_candidate_page_key_scheme_preview;
    if m_custom_phrase_grid <> nil then
    begin
        m_custom_phrase_grid.DefaultRowHeight := scale_ui_for_dpi(26, dpi);
        on_custom_phrase_resize(nil);
    end;
    if m_candidate_preview <> nil then
    begin
        m_candidate_preview.Height := scale_ui_for_dpi(
            c_candidate_preview_height, dpi);
        if m_candidate_preview.Parent <> nil then
        begin
            m_candidate_preview.Parent.Height := Max(m_candidate_preview.Parent.Height,
                m_candidate_preview.Top + m_candidate_preview.Height + scale_ui_for_dpi(18, dpi));
        end;
        m_candidate_preview.Invalidate;
    end;
    update_website_link_layout;
end;

procedure TncSettingsForm.CMDialogKey(var Message: TCMDialogKey);
begin
    if (Message.CharCode = VK_RETURN) and (GetKeyState(VK_CONTROL) >= 0) and (GetKeyState(VK_MENU) >= 0) then
    begin
        if (m_btn_ok <> nil) and m_btn_ok.Enabled then
        begin
            m_btn_ok.Click;
            Message.Result := 1;
            Exit;
        end;
    end;

    if Message.CharCode = VK_ESCAPE then
    begin
        if (m_btn_cancel <> nil) and m_btn_cancel.Enabled then
        begin
            m_btn_cancel.Click;
            Message.Result := 1;
            Exit;
        end;
    end;

    inherited;
end;

procedure TncSettingsForm.configure_tabs;
const
    // Segoe MDL2 Assets, one a page: Setting, Color, Language (A and a
    // character), Keyboard, Switch, Message, Repair.
    c_page_glyphs = #$E713#$E790#$E164#$E765#$E8AB#$E8BD#$E90F;
var
    product_version: string;

    function add_page(const caption: string): TTabSheet;
    begin
        Result := TTabSheet.Create(m_page_control);
        Result.PageControl := m_page_control;
        Result.Caption := caption;
        // The navigation bar shows the pages; the page control's own tabs
        // stay hidden.
        Result.TabVisible := False;
    end;
begin
    m_nav := TncNavBar.Create(Self);
    m_nav.Name := 'SettingsNavigation';
    m_nav.Parent := Self;
    m_nav.Align := alLeft;
    m_nav.Width := scale_ui(c_nav_width);
    m_nav.Title := SProductName;
    product_version := Trim(nc_get_current_exe_display_version);
    if product_version <> '' then
        m_nav.Subtitle := Format(SNavSubtitleVersion, [product_version])
    else
        m_nav.Subtitle := SNavSubtitle;

    m_content_host := TPanel.Create(Self);
    m_content_host.Parent := Self;
    m_content_host.Align := alClient;
    m_content_host.BevelOuter := bvNone;
    m_content_host.ParentBackground := False;
    m_content_host.ShowCaption := False;
    m_content_host.Color := c_ui_back;

    m_page_control := TncFlatPageControl.Create(Self);
    m_page_control.Parent := m_content_host;
    m_page_control.Align := alClient;
    m_page_control.Style := tsFlatButtons;
    m_page_control.OnChange := on_page_change;

    m_tab_general := add_page(STabGeneral);
    m_tab_appearance := add_page(STabAppearance);
    m_tab_fuzzy_pinyin := add_page(STabFuzzyPinyin);
    m_tab_keys := add_page(STabKeys);
    m_tab_shortcuts := add_page(STabShortcuts);
    m_tab_custom_phrases := add_page(STabCustomPhrases);
    m_tab_advanced := add_page(STabAdvanced);
    m_page_control.ActivePage := m_tab_general;

    m_scroll_general := create_page_scroll_box(Self, m_tab_general);
    m_scroll_appearance := create_page_scroll_box(Self, m_tab_appearance);
    m_scroll_fuzzy_pinyin := create_page_scroll_box(Self, m_tab_fuzzy_pinyin);
    m_scroll_keys := create_page_scroll_box(Self, m_tab_keys);
    m_scroll_shortcuts := create_page_scroll_box(Self, m_tab_shortcuts);
    m_scroll_custom_phrases := create_page_scroll_box(Self, m_tab_custom_phrases);
    m_scroll_advanced := create_page_scroll_box(Self, m_tab_advanced);

    m_nav.Pages := m_page_control;
    m_nav.Glyphs := c_page_glyphs;
    m_nav.OnChange := on_nav_change;

    m_label_website := TLabel.Create(Self);
    m_label_website.Name := 'SettingsWebsiteLink';
    m_label_website.Parent := m_nav;
    m_label_website.Caption := SWebsiteLinkText;
    m_label_website.Font.Color := c_ui_accent;
    m_label_website.Cursor := crHandPoint;
    m_label_website.Hint := c_official_website_url;
    m_label_website.ShowHint := True;
    m_label_website.Transparent := True;
    m_label_website.OnClick := on_website_link_click;
    m_page_control.OnResize := on_tabs_resize;
    // With a handle the panels align at once, so that the footer's buttons
    // are anchored to its final width.
    m_content_host.HandleNeeded;
    update_website_link_layout;
end;

procedure TncSettingsForm.update_website_link_layout;
var
    available_width: Integer;
begin
    if (csDestroying in ComponentState) or (m_label_website = nil) or
        (m_nav = nil) then
    begin
        Exit;
    end;

    // The link sits at the foot of the navigation bar.
    available_width := m_nav.ClientWidth - scale_ui_for_dpi(24 + 12, CurrentPPI);
    m_label_website.Caption := SWebsiteLinkText;
    if m_label_website.Width > available_width then
        m_label_website.Caption := SWebsiteLinkShort;
    m_label_website.Left := scale_ui_for_dpi(24, CurrentPPI);
    m_label_website.Top := Max(0, m_nav.ClientHeight - scale_ui_for_dpi(22, CurrentPPI) -
        m_label_website.Height);
    m_label_website.Visible := True;
end;

procedure TncSettingsForm.on_tabs_resize(Sender: TObject);
begin
    update_website_link_layout;
end;

procedure TncSettingsForm.on_nav_change(Sender: TObject);
begin
    on_page_change(Sender);
end;

procedure TncSettingsForm.configure_buttons;
var
    footer_panel: TPanel;
    footer_line: TPanel;
    right_edge: Integer;

    function add_button(const caption: string; const kind: TncModernButtonKind;
        const on_click: TNotifyEvent): TncModernButton;
    begin
        Result := TncModernButton.Create(Self);
        Result.Parent := footer_panel;
        Result.Top := (scale_ui(c_footer_height) - scale_ui(c_footer_button_height)) div 2;
        Result.Width := scale_ui(84);
        Result.Height := scale_ui(c_footer_button_height);
        Result.Caption := caption;
        Result.OnClick := on_click;
        Result.VisualKind := kind;
    end;
begin
    footer_panel := TPanel.Create(Self);
    footer_panel.Parent := m_content_host;
    footer_panel.Align := alBottom;
    footer_panel.Height := scale_ui(c_footer_height);
    footer_panel.BevelOuter := bvNone;
    footer_panel.ParentBackground := False;
    footer_panel.ShowCaption := False;
    footer_panel.Color := clWhite;

    footer_line := TPanel.Create(footer_panel);
    footer_line.Parent := footer_panel;
    footer_line.Align := alTop;
    footer_line.Height := 1;
    footer_line.BevelOuter := bvNone;
    footer_line.ParentBackground := False;
    footer_line.ShowCaption := False;
    footer_line.Color := c_ui_card_border;

    // OK, Cancel and Apply at the right, as Windows orders them.
    m_btn_ok := add_button(SButtonOK, mbkPrimary, on_ok_click);
    m_btn_ok.Default := True;
    m_btn_cancel := add_button(SButtonCancel, mbkSecondary, on_cancel_click);
    m_btn_cancel.Cancel := True;
    m_btn_apply := add_button(SButtonApply, mbkSecondary, on_apply_click);
    right_edge := footer_panel.ClientWidth - scale_ui(c_section_left);
    m_btn_apply.Left := right_edge - m_btn_apply.Width;
    m_btn_cancel.Left := m_btn_apply.Left - scale_ui(10) - m_btn_cancel.Width;
    m_btn_ok.Left := m_btn_cancel.Left - scale_ui(10) - m_btn_ok.Width;
    m_btn_ok.Anchors := [akTop, akRight];
    m_btn_cancel.Anchors := [akTop, akRight];
    m_btn_apply.Anchors := [akTop, akRight];

    m_btn_reset := add_button(SButtonDefaults, mbkSubtle, on_reset_click);
    m_btn_reset.Left := scale_ui(c_section_left);
    m_btn_reset.Width := scale_ui(96);
    m_btn_reset.Anchors := [akLeft, akTop];
end;

// The top of the next row of a card: rows of the label column are
// c_row_height high with c_general_row_gap between them.
function next_row_top(const top: Integer): Integer;
begin
    Result := top + scale_ui(c_row_height + c_general_row_gap);
end;

// A check box in the control column that runs to the card's right edge.
procedure place_in_control_column(const control: TControl; const group: TPanel);
begin
    control.Left := scale_ui(c_control_left);
    control.Width := group.ClientWidth - control.Left - scale_ui(c_label_left);
    control.Anchors := [akLeft, akTop, akRight];
end;

function candidate_layout_index(const config: TncEngineConfig): Integer;
begin
    if config.candidate_vertical then
        Result := 2
    else if config.candidate_expand_on_paging then
        Result := 1
    else
        Result := 0;
end;

function create_combo(const owner: TComponent; const parent: TWinControl; const top: Integer;
    const width: Integer): TComboBox;
begin
    Result := TComboBox.Create(owner);
    Result.Parent := parent;
    Result.Left := scale_ui(c_control_left);
    Result.Top := top;
    Result.Width := scale_ui(width);
    Result.Style := csDropDownList;
end;

procedure TncSettingsForm.add_general_controls;
var
    top: Integer;
    input_group: TPanel;
    punctuation_group: TPanel;
    programs_group: TPanel;
    note: TLabel;
begin
    input_group := create_section_group(Self, m_scroll_general, SGroupDefaultBehavior,
        scale_ui(c_first_section_top), 200);

    top := scale_ui(c_section_inner_top);
    create_label(Self, input_group, SLabelInputMode, top);
    m_combo_input_mode := create_combo(Self, input_group, top, c_combo_width);
    m_combo_input_mode.Name := 'InputMode';
    m_combo_input_mode.Items.Add(SOptionSimplifiedChineseInput);
    m_combo_input_mode.Items.Add(SOptionTraditionalChineseInput);
    m_combo_input_mode.Items.Add(SOptionEnglishInput);
    m_combo_input_mode.OnChange := on_input_mode_change;

    top := next_row_top(top);
    create_label(Self, input_group, SLabelPinyinInputScheme, top);
    m_combo_pinyin_input_scheme := create_combo(Self, input_group, top, c_combo_width);
    m_combo_pinyin_input_scheme.Name := 'InputScheme';
    m_combo_pinyin_input_scheme.Items.Add(SOptionFullPinyin);
    m_combo_pinyin_input_scheme.Items.Add(SOptionMicrosoftShuangpin);
    m_combo_pinyin_input_scheme.Items.Add(SOptionXiaoheShuangpin);
    m_combo_pinyin_input_scheme.Items.Add(SOptionZiranmaShuangpin);
    m_combo_pinyin_input_scheme.Items.Add(SOptionSogouShuangpin);
    m_combo_pinyin_input_scheme.Items.Add(SOptionZiguangShuangpin);
    m_combo_pinyin_input_scheme.Items.Add(SOptionPinyinJiajiaShuangpin);
    m_combo_pinyin_input_scheme.Items.Add(SOptionZhinengabcShuangpin);
    // After every pinyin scheme: c_wubi_mixed_scheme_item.
    m_combo_pinyin_input_scheme.Items.Add(SOptionWubiMixed);
    // Every scheme without scrolling: the default of eight rows hid the last.
    m_combo_pinyin_input_scheme.DropDownCount := m_combo_pinyin_input_scheme.Items.Count;
    m_combo_pinyin_input_scheme.OnChange := on_input_scheme_change;
    // Beside the list, as the period after digits stands beside the
    // punctuation mode: the page does not grow.
    m_chk_wubi_context_order := create_check_box(Self, input_group, top,
        SCheckWubiContextOrder, mark_dirty);
    m_chk_wubi_context_order.Name := 'WubiContextOrder';
    m_chk_wubi_context_order.Hint := SWubiContextOrderHint;
    m_chk_wubi_context_order.ShowHint := True;
    m_chk_wubi_context_order.Left := m_combo_pinyin_input_scheme.Left +
        m_combo_pinyin_input_scheme.Width + scale_ui(18);
    m_chk_wubi_context_order.Width := input_group.ClientWidth -
        m_chk_wubi_context_order.Left - scale_ui(c_label_left);
    m_chk_wubi_context_order.Anchors := [akLeft, akTop, akRight];
    m_chk_shuangpin_full_pinyin := create_check_box(Self, input_group, top,
        SCheckShuangpinFullPinyin, mark_dirty);
    m_chk_shuangpin_full_pinyin.Name := 'ShuangpinFullPinyin';
    m_chk_shuangpin_full_pinyin.Hint := SShuangpinFullPinyinHint;
    m_chk_shuangpin_full_pinyin.ShowHint := True;
    m_chk_shuangpin_full_pinyin.BoundsRect := m_chk_wubi_context_order.BoundsRect;
    m_chk_shuangpin_full_pinyin.Anchors := m_chk_wubi_context_order.Anchors;
    m_chk_shuangpin_full_pinyin.Visible := False;

    top := next_row_top(top);
    create_label(Self, input_group, SLabelInputOptions, top);
    m_chk_full_width_mode := create_check_box(Self, input_group, top, SCheckFullWidthMode, mark_dirty);
    m_chk_full_width_mode.Name := 'FullWidthMode';
    place_in_control_column(m_chk_full_width_mode, input_group);
    // Beside it, under the box beside the scheme list: the card does not
    // grow.
    m_chk_emoji_candidates := create_check_box(Self, input_group, top,
        SCheckEmojiCandidates, mark_dirty);
    m_chk_emoji_candidates.Name := 'EmojiCandidates';
    m_chk_emoji_candidates.Hint := SEmojiCandidatesHint;
    m_chk_emoji_candidates.ShowHint := True;
    m_chk_emoji_candidates.Left := m_chk_wubi_context_order.Left;
    m_chk_emoji_candidates.Width := input_group.ClientWidth -
        m_chk_emoji_candidates.Left - scale_ui(c_label_left);
    m_chk_emoji_candidates.Anchors := [akLeft, akTop, akRight];
    m_chk_full_width_mode.Width := m_chk_emoji_candidates.Left - m_chk_full_width_mode.Left -
        scale_ui(8);
    m_chk_full_width_mode.Anchors := [akLeft, akTop];
    m_chk_auto_english := create_check_box(Self, input_group,
        top + scale_ui(c_check_row_pitch), SCheckAutoEnglish, mark_dirty);
    m_chk_auto_english.Name := 'AutoEnglish';
    m_chk_auto_english.Hint := SAutoEnglishHint;
    m_chk_auto_english.ShowHint := True;
    place_in_control_column(m_chk_auto_english, input_group);
    // Beside it, under the emoji box: the card does not grow.
    m_chk_reading_hint := create_check_box(Self, input_group,
        top + scale_ui(c_check_row_pitch), SCheckReadingHint, mark_dirty);
    m_chk_reading_hint.Name := 'ReadingHint';
    m_chk_reading_hint.Hint := SReadingHintHint;
    m_chk_reading_hint.ShowHint := True;
    m_chk_reading_hint.Left := m_chk_emoji_candidates.Left;
    m_chk_reading_hint.Width := input_group.ClientWidth -
        m_chk_reading_hint.Left - scale_ui(c_label_left);
    m_chk_reading_hint.Anchors := [akLeft, akTop, akRight];
    m_chk_auto_english.Width := m_chk_reading_hint.Left - m_chk_auto_english.Left -
        scale_ui(8);
    m_chk_auto_english.Anchors := [akLeft, akTop];
    fit_section_height(input_group, m_chk_auto_english);

    punctuation_group := create_section_group(Self, m_scroll_general, SGroupPunctuation,
        input_group.Top + input_group.Height + scale_ui(c_section_gap), 200);
    top := scale_ui(c_section_inner_top);
    create_label(Self, punctuation_group, SLabelPunctuationMode, top);
    m_combo_punctuation_mode := create_combo(Self, punctuation_group, top, 96);
    m_combo_punctuation_mode.Items.Add(SOptionChinese);
    m_combo_punctuation_mode.Items.Add(SOptionEnglish);
    m_combo_punctuation_mode.OnChange := mark_dirty;

    m_chk_decimal_period_after_digit := create_check_box(Self, punctuation_group,
        top, SCheckDecimalPeriodAfterDigit, mark_dirty);
    m_chk_decimal_period_after_digit.Left := m_combo_punctuation_mode.Left +
        m_combo_punctuation_mode.Width + scale_ui(18);
    m_chk_decimal_period_after_digit.Width := punctuation_group.ClientWidth -
        m_chk_decimal_period_after_digit.Left - scale_ui(c_label_left);
    m_chk_decimal_period_after_digit.Anchors := [akLeft, akTop, akRight];

    top := next_row_top(top);
    create_label(Self, punctuation_group, SLabelPunctuationAsciiSymbols, top);
    m_edit_punctuation_ascii_symbols := TEdit.Create(Self);
    m_edit_punctuation_ascii_symbols.Name := 'PunctuationAsciiSymbols';
    m_edit_punctuation_ascii_symbols.Parent := punctuation_group;
    m_edit_punctuation_ascii_symbols.Top := top;
    place_in_control_column(m_edit_punctuation_ascii_symbols, punctuation_group);
    m_edit_punctuation_ascii_symbols.ImeMode := imDisable;
    m_edit_punctuation_ascii_symbols.MaxLength := 128;
    m_edit_punctuation_ascii_symbols.TextHint := SPunctuationAsciiEmpty;
    m_edit_punctuation_ascii_symbols.Hint := SPunctuationAsciiHint;
    m_edit_punctuation_ascii_symbols.ShowHint := True;
    m_edit_punctuation_ascii_symbols.OnChange := mark_dirty;

    top := next_row_top(top);
    m_btn_punctuation_markdown := create_action_button(Self, punctuation_group,
        scale_ui(c_control_left), top, SButtonPunctuationMarkdown,
        on_punctuation_markdown_click);
    m_btn_punctuation_markdown.Name := 'PunctuationMarkdownPreset';
    m_btn_punctuation_markdown.Width := scale_ui(128);
    m_btn_punctuation_standard := create_action_button(Self, punctuation_group,
        m_btn_punctuation_markdown.Left + m_btn_punctuation_markdown.Width + scale_ui(10),
        top, SButtonPunctuationStandard, on_punctuation_standard_click);
    m_btn_punctuation_standard.Name := 'PunctuationStandardPreset';
    fit_section_height(punctuation_group, m_btn_punctuation_standard);

    // The mode by program (nc_program_mode).
    programs_group := create_section_group(Self, m_scroll_general, SGroupPrograms,
        punctuation_group.Top + punctuation_group.Height + scale_ui(c_section_gap), 200);
    top := scale_ui(c_section_inner_top);
    create_label(Self, programs_group, SLabelEnglishPrograms, top);
    m_edit_english_programs := TEdit.Create(Self);
    m_edit_english_programs.Name := 'EnglishPrograms';
    m_edit_english_programs.Parent := programs_group;
    m_edit_english_programs.Top := top;
    place_in_control_column(m_edit_english_programs, programs_group);
    m_edit_english_programs.ImeMode := imDisable;
    m_edit_english_programs.MaxLength := 1024;
    m_edit_english_programs.TextHint := SEnglishProgramsEmpty;
    m_edit_english_programs.Hint := SEnglishProgramsHint;
    m_edit_english_programs.ShowHint := True;
    m_edit_english_programs.OnChange := mark_dirty;
    note := create_hint_label(Self, programs_group, SEnglishProgramsNote, scale_ui(c_control_left),
        top + m_edit_english_programs.Height + scale_ui(6),
        programs_group.ClientWidth - scale_ui(c_control_left) - scale_ui(c_label_left));
    note.Name := 'EnglishProgramsNote';
    note.Anchors := [akLeft, akTop, akRight];
    m_chk_remember_program_mode := create_check_box(Self, programs_group,
        note.Top + note.Height + scale_ui(8), SCheckRememberProgramMode, mark_dirty);
    m_chk_remember_program_mode.Name := 'RememberProgramMode';
    m_chk_remember_program_mode.Hint := SRememberProgramModeHint;
    m_chk_remember_program_mode.ShowHint := True;
    place_in_control_column(m_chk_remember_program_mode, programs_group);
    fit_section_height(programs_group, m_chk_remember_program_mode);
end;

procedure TncSettingsForm.add_fuzzy_pinyin_controls;
var
    top: Integer;
    fuzzy_group: TPanel;
    fuzzy_rule: TncFuzzyPinyinRule;
    rule_index: Integer;
    rule_column: Integer;
    rule_row: Integer;
    rule_width: Integer;
const
    c_fuzzy_rule_captions: array[TncFuzzyPinyinRule] of string = (
        'z / zh', 'c / ch', 's / sh', 'l / n', 'f / h', 'r / l',
        'an / ang', 'en / eng', 'in / ing', 'ian / iang', 'uan / uang'
    );
begin
    fuzzy_group := create_section_group(Self, m_scroll_fuzzy_pinyin, '',
        scale_ui(c_first_section_top), 180);
    top := scale_ui(c_untitled_section_inner_top);
    m_chk_fuzzy_pinyin_enabled := create_check_box(Self, fuzzy_group, top,
        SCheckEnableFuzzyPinyin, on_fuzzy_pinyin_enabled_click);
    create_hint_label(Self, fuzzy_group, SFuzzyPinyinHint, scale_ui(c_label_left),
        top + scale_ui(c_check_row_pitch), fuzzy_group.ClientWidth - scale_ui(c_label_left * 2)).Anchors :=
        [akLeft, akTop, akRight];

    rule_width := (fuzzy_group.ClientWidth - scale_ui(c_label_left * 2)) div 3;
    for fuzzy_rule := Low(TncFuzzyPinyinRule) to High(TncFuzzyPinyinRule) do
    begin
        rule_index := Ord(fuzzy_rule) - Ord(Low(TncFuzzyPinyinRule));
        rule_column := rule_index mod 3;
        rule_row := rule_index div 3;
        m_chk_fuzzy_pinyin_rules[fuzzy_rule] := create_check_box(Self,
            fuzzy_group, top + scale_ui(c_check_row_pitch + 34 + (rule_row * c_check_row_pitch)),
            c_fuzzy_rule_captions[fuzzy_rule], mark_dirty);
        m_chk_fuzzy_pinyin_rules[fuzzy_rule].Left := scale_ui(c_label_left) + (rule_column * rule_width);
        m_chk_fuzzy_pinyin_rules[fuzzy_rule].Width := rule_width;
    end;
    fit_section_height(fuzzy_group, m_chk_fuzzy_pinyin_rules[High(TncFuzzyPinyinRule)]);
    update_fuzzy_pinyin_controls;
end;

procedure TncSettingsForm.add_appearance_controls;
var
    top: Integer;
    candidate_group: TPanel;
    status_group: TPanel;
    label_index: Integer;
    size_label_texts: array[0..c_candidate_font_size_level_count - 1] of string;
    candidate_control_width: Integer;
    label_width: Integer;
    tick_center: Integer;
    track_channel_rect: TRect;
    track_channel_left: Integer;
    track_channel_right_inset: Integer;
    track_channel_width: Integer;
    track_label_left: Integer;
    side_label: TLabel;
begin
    for label_index := Low(size_label_texts) to High(size_label_texts) do
    begin
        size_label_texts[label_index] := '';
    end;
    size_label_texts[Low(size_label_texts)] := SSizeMinimum;
    size_label_texts[c_default_candidate_font_size_level] := SSizeDefault;
    size_label_texts[High(size_label_texts)] := SSizeMaximum;

    candidate_group := create_section_group(Self, m_scroll_appearance, SGroupCandidateWindow,
        scale_ui(c_first_section_top), 420);
    candidate_control_width := scale_ui(260);

    top := scale_ui(c_section_inner_top);
    create_label(Self, candidate_group, SLabelCandidateFont, top);
    m_combo_candidate_font := create_combo(Self, candidate_group, top, 260);
    populate_candidate_font_combo;
    m_combo_candidate_font.OnChange := on_candidate_appearance_change;

    top := next_row_top(top);
    create_label(Self, candidate_group, SLabelCandidateSize, top);
    m_track_candidate_font_size := TTrackBar.Create(Self);
    m_track_candidate_font_size.Parent := candidate_group;
    m_track_candidate_font_size.Left := scale_ui(c_control_left);
    m_track_candidate_font_size.Top := top - scale_ui(3);
    m_track_candidate_font_size.Width := candidate_control_width;
    m_track_candidate_font_size.Height := scale_ui(30);
    m_track_candidate_font_size.Min := 0;
    m_track_candidate_font_size.Max := High(c_candidate_font_size_levels);
    m_track_candidate_font_size.Frequency := 1;
    m_track_candidate_font_size.LineSize := 1;
    m_track_candidate_font_size.PageSize := 1;
    m_track_candidate_font_size.TickMarks := tmBottomRight;
    m_track_candidate_font_size.TickStyle := tsAuto;
    m_track_candidate_font_size.Position := c_default_candidate_font_size_level;
    m_track_candidate_font_size.OnChange := on_candidate_appearance_change;

    track_channel_rect := Rect(0, 0, m_track_candidate_font_size.Width, 0);
    m_track_candidate_font_size.HandleNeeded;
    SendMessage(m_track_candidate_font_size.Handle, c_tbm_get_channel_rect, 0, LPARAM(@track_channel_rect));
    track_channel_width := track_channel_rect.Right - track_channel_rect.Left;
    if track_channel_width > 0 then
    begin
        track_channel_right_inset := m_track_candidate_font_size.Width - track_channel_rect.Right;
        if track_channel_right_inset < 0 then
        begin
            track_channel_right_inset := 0;
        end;
        m_track_candidate_font_size.Left := m_combo_candidate_font.Left - track_channel_rect.Left;
        m_track_candidate_font_size.Width := candidate_control_width + track_channel_rect.Left +
            track_channel_right_inset;

        track_channel_rect := Rect(0, 0, m_track_candidate_font_size.Width, 0);
        SendMessage(m_track_candidate_font_size.Handle, c_tbm_get_channel_rect, 0, LPARAM(@track_channel_rect));
    end;
    track_channel_left := track_channel_rect.Left;
    track_channel_width := track_channel_rect.Right - track_channel_rect.Left;
    if track_channel_width <= 0 then
    begin
        track_channel_left := 0;
        track_channel_width := m_track_candidate_font_size.Width;
    end;

    label_width := scale_ui(40);
    for label_index := Low(m_candidate_font_size_labels) to High(m_candidate_font_size_labels) do
    begin
        m_candidate_font_size_labels[label_index] := TLabel.Create(Self);
        m_candidate_font_size_labels[label_index].Parent := candidate_group;
        m_candidate_font_size_labels[label_index].Top := top + scale_ui(28);
        m_candidate_font_size_labels[label_index].AutoSize := False;
        m_candidate_font_size_labels[label_index].Width := label_width;
        tick_center := m_track_candidate_font_size.Left + track_channel_left +
            MulDiv(label_index, track_channel_width,
                High(m_candidate_font_size_labels));
        track_label_left := tick_center - (label_width div 2);
        m_candidate_font_size_labels[label_index].Left := track_label_left;
        m_candidate_font_size_labels[label_index].Alignment := taCenter;
        m_candidate_font_size_labels[label_index].Font.Color := c_ui_text_secondary;
        // The labels overlap; an opaque one would erase its neighbour's text.
        m_candidate_font_size_labels[label_index].Transparent := True;
        m_candidate_font_size_labels[label_index].Caption := size_label_texts[label_index];
    end;

    top := next_row_top(top) + scale_ui(20);
    create_label(Self, candidate_group, SLabelCandidatePageSize, top);
    m_combo_candidate_page_size := create_combo(Self, candidate_group, top, 132);
    populate_candidate_page_size_combo;
    m_combo_candidate_page_size.OnChange := mark_dirty;
    // Horizontal, horizontal with more rows on paging, or vertical: the
    // two ways of showing more than a row exclude each other.
    side_label := create_side_label(Self, candidate_group, SLabelCandidateLayout,
        m_combo_candidate_page_size.Left + m_combo_candidate_page_size.Width + scale_ui(18), top + scale_ui(4));
    m_combo_candidate_layout := create_combo(Self, candidate_group, top, 200);
    m_combo_candidate_layout.Left := side_label.Left + side_label.Width + scale_ui(10);
    // It ends where the row's controls end (the expansion's check box did).
    m_combo_candidate_layout.Width := side_label.Left + scale_ui(226) - m_combo_candidate_layout.Left;
    m_combo_candidate_layout.Name := 'CandidateLayout';
    m_combo_candidate_layout.Items.Add(SOptionCandidateLayoutHorizontal);
    m_combo_candidate_layout.Items.Add(SOptionCandidateLayoutExpanding);
    m_combo_candidate_layout.Items.Add(SOptionCandidateLayoutVertical);
    m_combo_candidate_layout.ItemIndex := 0;
    m_combo_candidate_layout.OnChange := on_candidate_appearance_change;

    top := next_row_top(top);
    create_label(Self, candidate_group, SLabelCandidatePosition, top);
    m_chk_candidate_at_input_start := create_check_box(Self, candidate_group, top,
        SCheckCandidateAtInputStart, mark_dirty);
    m_chk_candidate_at_input_start.Name := 'CandidateAtInputStart';
    place_in_control_column(m_chk_candidate_at_input_start, candidate_group);
    m_chk_candidate_at_input_start.Hint := SCandidateAtInputStartHint;
    m_chk_candidate_at_input_start.ShowHint := True;

    top := next_row_top(top);
    create_label(Self, candidate_group, SLabelCandidateColorScheme, top);
    m_combo_candidate_color_scheme := create_combo(Self, candidate_group, top, 260);
    m_combo_candidate_color_scheme.Name := 'CandidateColorScheme';
    m_combo_candidate_color_scheme.DropDownCount := nc_candidate_color_theme_count;
    populate_candidate_color_scheme_combo;
    m_combo_candidate_color_scheme.OnChange := on_candidate_appearance_change;

    top := next_row_top(top);
    create_label(Self, candidate_group, SLabelCandidatePreview, top + scale_ui(12));
    m_candidate_preview := TPaintBox.Create(Self);
    m_candidate_preview.Parent := candidate_group;
    m_candidate_preview.Left := scale_ui(c_control_left);
    m_candidate_preview.Top := top;
    m_candidate_preview.Width := candidate_group.ClientWidth - scale_ui(c_control_left + c_label_left);
    m_candidate_preview.Height := scale_ui(c_candidate_preview_height);
    m_candidate_preview.Anchors := [akLeft, akTop, akRight];
    m_candidate_preview.OnPaint := on_candidate_preview_paint;
    fit_section_height(candidate_group, m_candidate_preview);

    // The status window and the mode label: the first row holds the window
    // and its transparency, the second the label beside the caret.
    status_group := create_section_group(Self, m_scroll_appearance, SGroupStatusHints,
        candidate_group.Top + candidate_group.Height + scale_ui(c_section_gap), 120);
    top := scale_ui(c_section_inner_top);
    create_label(Self, status_group, SLabelStatusDisplay, top);
    m_chk_show_status_widget := create_check_box(Self, status_group, top, SCheckShowStatusWidget, mark_dirty);
    m_chk_show_status_widget.Left := scale_ui(c_control_left);
    m_chk_show_status_widget.Width := scale_ui(130);

    side_label := create_side_label(Self, status_group, SLabelStatusWidgetTransparency,
        scale_ui(c_control_left + 146), top + scale_ui(4));
    m_track_status_widget_transparency := TTrackBar.Create(Self);
    m_track_status_widget_transparency.Name := 'StatusWidgetTransparency';
    m_track_status_widget_transparency.Parent := status_group;
    // The slider runs to the value at the card's right edge.
    m_track_status_widget_transparency.SetBounds(side_label.Left + side_label.Width + scale_ui(2),
        top - scale_ui(2), 0, scale_ui(30));
    m_track_status_widget_transparency.Width := status_group.ClientWidth - scale_ui(c_label_left + 40 + 4) -
        m_track_status_widget_transparency.Left;
    m_track_status_widget_transparency.Anchors := [akLeft, akTop, akRight];
    m_track_status_widget_transparency.Min := 0;
    m_track_status_widget_transparency.Max := c_max_status_widget_transparency;
    m_track_status_widget_transparency.LineSize := 1;
    m_track_status_widget_transparency.PageSize := 10;
    m_track_status_widget_transparency.TickStyle := tsNone;
    m_label_status_widget_transparency := TLabel.Create(Self);
    m_label_status_widget_transparency.Name := 'StatusWidgetTransparencyValue';
    m_label_status_widget_transparency.Parent := status_group;
    m_label_status_widget_transparency.SetBounds(m_track_status_widget_transparency.Left +
        m_track_status_widget_transparency.Width + scale_ui(4), top + scale_ui(4), scale_ui(40), scale_ui(20));
    m_label_status_widget_transparency.Anchors := [akTop, akRight];
    m_label_status_widget_transparency.AutoSize := False;
    m_label_status_widget_transparency.Alignment := taRightJustify;
    m_label_status_widget_transparency.Caption := '0%';
    m_label_status_widget_transparency.Font.Color := c_ui_text_secondary;
    m_track_status_widget_transparency.OnChange := on_status_widget_transparency_change;

    m_chk_input_mode_hint := create_check_box(Self, status_group,
        top + scale_ui(c_check_row_pitch), SCheckInputModeHint, mark_dirty);
    m_chk_input_mode_hint.Name := 'InputModeHint';
    place_in_control_column(m_chk_input_mode_hint, status_group);
    m_chk_input_mode_hint.Hint := SInputModeHintHint;
    m_chk_input_mode_hint.ShowHint := True;
    fit_section_height(status_group, m_chk_input_mode_hint);
end;

function TncSettingsForm.shortcut_action_caption(const action: TncShortcutAction): string;
begin
    case action of
        sa_input_mode_toggle:
            Result := SShortcutInputMode;
        sa_punctuation_toggle:
            Result := SShortcutPunctuation;
        sa_dictionary_variant_toggle:
            Result := SShortcutDictionaryVariant;
        sa_full_width_toggle:
            Result := SShortcutFullWidth;
        sa_open_settings:
            Result := SShortcutOpenSettings;
    else
        Result := '';
    end;
end;

procedure TncSettingsForm.populate_shortcut_modifier_combo(const combo: TComboBox);
begin
    if combo = nil then
    begin
        Exit;
    end;
    combo.Items.Clear;
    combo.Items.Add(SShortcutNoModifier);
    combo.Items.Add('Shift');
    combo.Items.Add('Ctrl');
    combo.Items.Add('Alt');
    combo.Items.Add('Ctrl + Shift');
    combo.Items.Add('Ctrl + Alt');
    combo.Items.Add('Shift + Alt');
    combo.Items.Add('Ctrl + Shift + Alt');
end;

procedure TncSettingsForm.populate_shortcut_key_combo(const combo: TComboBox);
var
    key_code: Integer;

    procedure add_key(const value: Word);
    var
        key_name: string;
    begin
        key_name := nc_shortcut_key_name(value);
        if key_name <> '' then
        begin
            combo.Items.AddObject(key_name, TObject(NativeInt(value)));
        end;
    end;
begin
    if combo = nil then
    begin
        Exit;
    end;
    combo.Items.Clear;
    add_key(VK_SHIFT);
    add_key(VK_SPACE);
    add_key(VK_TAB);
    add_key(VK_RETURN);
    add_key(VK_ESCAPE);
    add_key(VK_BACK);
    add_key(VK_PRIOR);
    add_key(VK_NEXT);
    add_key(VK_HOME);
    add_key(VK_END);
    add_key(VK_LEFT);
    add_key(VK_RIGHT);
    add_key(VK_UP);
    add_key(VK_DOWN);
    add_key(VK_INSERT);
    add_key(VK_DELETE);
    for key_code := Ord('A') to Ord('Z') do
    begin
        add_key(key_code);
    end;
    for key_code := Ord('0') to Ord('9') do
    begin
        add_key(key_code);
    end;
    for key_code := VK_F1 to VK_F24 do
    begin
        add_key(key_code);
    end;
    add_key(VK_OEM_COMMA);
    add_key(VK_OEM_PERIOD);
    add_key(VK_OEM_1);
    add_key(VK_OEM_2);
    add_key(VK_OEM_3);
    add_key(VK_OEM_4);
    add_key(VK_OEM_5);
    add_key(VK_OEM_6);
    add_key(VK_OEM_7);
    add_key(VK_OEM_MINUS);
    add_key(VK_OEM_PLUS);
    add_key(VK_ADD);
    add_key(VK_SUBTRACT);
    add_key(VK_MULTIPLY);
    add_key(VK_DIVIDE);
    add_key(VK_DECIMAL);
end;

// A row of the keys page: after the scheme's combo box, each key's name and
// its key cap, centred on the combo box. The caps of the rows stand in
// columns, each name right before its cap.
procedure layout_key_row(const combo: TComboBox; const first_label: TLabel; const first_cap: TncKeyCap;
    const second_label: TLabel; const second_cap: TncKeyCap);
var
    x: Integer;
    dpi: Integer;

    procedure place(const name_label: TLabel; const cap: TncKeyCap);
    begin
        cap.Width := key_cap_width(cap);
        cap.Left := x + Max(scale_ui_for_dpi(c_key_label_slot, dpi), name_label.Width) +
            scale_ui_for_dpi(8, dpi);
        cap.Top := combo.Top + (combo.Height - cap.Height) div 2;
        name_label.Left := cap.Left - scale_ui_for_dpi(8, dpi) - name_label.Width;
        name_label.Top := combo.Top + (combo.Height - name_label.Height) div 2;
        x := cap.Left + Max(cap.Width, scale_ui_for_dpi(c_key_cap_width, dpi)) + scale_ui_for_dpi(20, dpi);
    end;
begin
    if (combo = nil) or (first_label = nil) or (first_cap = nil) or (second_label = nil) or
        (second_cap = nil) then
    begin
        Exit;
    end;
    // The combo box's own DPI: the dialog may have moved to another monitor.
    dpi := get_control_scale_dpi(combo);
    x := combo.Left + combo.Width + scale_ui_for_dpi(20, dpi);
    place(first_label, first_cap);
    place(second_label, second_cap);
end;

// The four pairs of keys, in the order every list shows them.
function key_pair_caption(const pair: TncCandidateKeyPair): string;
begin
    case pair of
        ckp_minus_plus:
            Result := SPageKeysMinusPlus;
        ckp_brackets:
            Result := SPageKeysBrackets;
        ckp_comma_period:
            Result := SPageKeysCommaPeriod;
        ckp_semicolon_quote:
            Result := SPageKeysSemicolonQuote;
    else
        Result := SKeyPairNone;
    end;
end;

procedure key_pair_key_captions(const pair: TncCandidateKeyPair; out left_key: string;
    out right_key: string);
begin
    case pair of
        ckp_minus_plus:
            begin
                left_key := '-';
                right_key := '=';
            end;
        ckp_brackets:
            begin
                left_key := '[';
                right_key := ']';
            end;
        ckp_comma_period:
            begin
                left_key := ',';
                right_key := '.';
            end;
        ckp_semicolon_quote:
            begin
                left_key := ';';
                right_key := '''';
            end;
    else
        left_key := c_no_key_caption;
        right_key := c_no_key_caption;
    end;
end;

// A row's hint and what its pair costs while the row takes it.
function key_pair_hint(const hint: string; const pair: TncCandidateKeyPair): string;
begin
    case pair of
        ckp_comma_period:
            Result := hint + SKeyPairCommaPeriodNote;
        ckp_semicolon_quote:
            Result := hint + SKeyPairSemicolonQuoteNote;
    else
        Result := hint;
    end;
end;

// The pairs in the order a list shows them: the row's own pair first (the one
// it had before the rows shared them: - = for paging, ; ' for the second and
// third candidate, [ ] for a character of the candidate), then the others.
function key_pairs_from(const first: TncCandidateKeyPair): TArray<TncCandidateKeyPair>;
var
    pair: TncCandidateKeyPair;
begin
    Result := [first];
    for pair := Succ(ckp_none) to High(TncCandidateKeyPair) do
    begin
        if pair <> first then
        begin
            Result := Result + [pair];
        end;
    end;
end;

// The lists keep each item's scheme as its object.
function combo_value(const combo: TComboBox; const default_value: Integer): Integer;
begin
    Result := default_value;
    if (combo <> nil) and (combo.ItemIndex >= 0) and (combo.ItemIndex < combo.Items.Count) then
    begin
        Result := Integer(NativeInt(combo.Items.Objects[combo.ItemIndex]));
    end;
end;

procedure select_combo_value(const combo: TComboBox; const value: Integer);
var
    idx: Integer;
begin
    for idx := 0 to combo.Items.Count - 1 do
    begin
        if Integer(NativeInt(combo.Items.Objects[idx])) = value then
        begin
            combo.ItemIndex := idx;
            Exit;
        end;
    end;
    combo.ItemIndex := 0;
end;

procedure TncSettingsForm.add_key_controls;
var
    top: Integer;
    keys_group: TPanel;
    completion_group: TPanel;
    hint: TLabel;
    hint_width: Integer;
    second_label: TLabel;
    third_label: TLabel;
    first_character_label: TLabel;
    last_character_label: TLabel;
begin
    keys_group := create_section_group(Self, m_scroll_keys, SGroupCandidateKeys,
        scale_ui(c_first_section_top), 300);
    hint_width := keys_group.ClientWidth - scale_ui(c_control_left + c_label_left);

    // Paging.
    top := scale_ui(c_section_inner_top);
    create_label(Self, keys_group, SLabelCandidatePageKeys, top);
    m_combo_candidate_page_keys := create_combo(Self, keys_group, top, 160);
    m_combo_candidate_page_keys.Name := 'CandidatePageKeys';
    populate_candidate_page_key_scheme_combo;
    m_label_candidate_page_previous := create_side_label(Self, keys_group, SLabelCandidatePagePrevious, 0, top);
    m_panel_candidate_page_previous_key := create_key_cap(Self, keys_group, 0, top);
    m_label_candidate_page_next := create_side_label(Self, keys_group, SLabelCandidatePageNext, 0, top);
    m_panel_candidate_page_next_key := create_key_cap(Self, keys_group, 0, top);
    m_combo_candidate_page_keys.OnChange := candidate_page_key_scheme_changed;
    hint := create_hint_label(Self, keys_group, SCandidatePageKeysHint, scale_ui(c_control_left),
        top + scale_ui(c_row_height), hint_width);
    hint.Anchors := [akLeft, akTop, akRight];
    m_label_candidate_page_note := hint;

    // The second and third candidate.
    top := hint.Top + hint.Height + scale_ui(c_key_row_gap);
    create_label(Self, keys_group, SLabelSecondThirdCandidateKeys, top);
    m_combo_second_third_candidate_keys := create_combo(Self, keys_group, top, 160);
    m_combo_second_third_candidate_keys.Name := 'SecondThirdCandidateKeys';
    populate_second_third_candidate_keys_combo;
    second_label := create_side_label(Self, keys_group, SLabelSecondCandidate, 0, top);
    m_panel_second_candidate_key := create_key_cap(Self, keys_group, 0, top);
    third_label := create_side_label(Self, keys_group, SLabelThirdCandidate, 0, top);
    m_panel_third_candidate_key := create_key_cap(Self, keys_group, 0, top);
    m_combo_second_third_candidate_keys.OnChange := second_third_candidate_keys_changed;
    update_second_third_candidate_keys_preview;
    layout_key_row(m_combo_second_third_candidate_keys, second_label, m_panel_second_candidate_key,
        third_label, m_panel_third_candidate_key);
    hint := create_hint_label(Self, keys_group, SSecondThirdCandidateKeysHint, scale_ui(c_control_left),
        top + scale_ui(c_row_height), hint_width);
    hint.Anchors := [akLeft, akTop, akRight];
    m_label_second_third_note := hint;

    // The first or the last character of the candidate.
    top := hint.Top + hint.Height + scale_ui(c_key_row_gap);
    create_label(Self, keys_group, SLabelSelectCharacterKeys, top);
    m_combo_select_character_keys := create_combo(Self, keys_group, top, 160);
    m_combo_select_character_keys.Name := 'SelectCharacterKeys';
    populate_select_character_keys_combo;
    first_character_label := create_side_label(Self, keys_group, SLabelFirstCharacter, 0, top);
    m_panel_first_character_key := create_key_cap(Self, keys_group, 0, top);
    last_character_label := create_side_label(Self, keys_group, SLabelLastCharacter, 0, top);
    m_panel_last_character_key := create_key_cap(Self, keys_group, 0, top);
    m_combo_select_character_keys.OnChange := select_character_keys_changed;
    m_label_select_character_note := create_hint_label(Self, keys_group, SSelectCharacterKeysHint,
        scale_ui(c_control_left), top + scale_ui(c_row_height), hint_width);
    m_label_select_character_note.Name := 'SelectCharacterKeysNote';
    m_label_select_character_note.Anchors := [akLeft, akTop, akRight];
    update_candidate_page_key_scheme_preview;
    refresh_lower_key_combos;
    layout_key_row(m_combo_select_character_keys, first_character_label, m_panel_first_character_key,
        last_character_label, m_panel_last_character_key);

    // Whether a Wubi code commits by itself: a key behaviour of the mixed
    // scheme, on this page because the scheme's row on the General page has
    // no room for a second box and a row more would make that page, and the
    // dialog, taller.
    top := m_label_select_character_note.Top + m_label_select_character_note.Height +
        scale_ui(c_key_row_gap);
    create_label(Self, keys_group, SLabelWubiAutoCommit, top);
    m_chk_wubi_auto_commit := create_check_box(Self, keys_group, top, SCheckWubiAutoCommit, mark_dirty);
    m_chk_wubi_auto_commit.Name := 'WubiAutoCommit';
    place_in_control_column(m_chk_wubi_auto_commit, keys_group);
    m_chk_wubi_auto_commit.Width := keys_group.ClientWidth - m_chk_wubi_auto_commit.Left -
        scale_ui(c_label_left);
    m_chk_wubi_auto_commit.Anchors := [akLeft, akTop, akRight];
    m_label_wubi_auto_commit_note := create_hint_label(Self, keys_group, SWubiAutoCommitHint,
        scale_ui(c_control_left), top + scale_ui(c_row_height), hint_width);
    m_label_wubi_auto_commit_note.Name := 'WubiAutoCommitNote';
    m_label_wubi_auto_commit_note.Anchors := [akLeft, akTop, akRight];
    fit_section_height(keys_group, m_label_wubi_auto_commit_note);

    completion_group := create_section_group(Self, m_scroll_keys, SGroupOneKeyCompletion,
        keys_group.Top + keys_group.Height + scale_ui(c_section_gap), 120);
    top := scale_ui(c_section_inner_top);
    create_label(Self, completion_group, SLabelOneKeyCompletionKey, top);
    m_combo_one_key_completion_key := create_combo(Self, completion_group, top, 160);
    populate_one_key_completion_key_combo;
    m_combo_one_key_completion_key.ItemIndex := Ord(ock_tab);
    m_combo_one_key_completion_key.OnChange := one_key_completion_key_changed;
    // Beside the list, as the other options that go with one are: the page
    // does not grow.
    m_chk_tab_memory := create_check_box(Self, completion_group, top, SCheckTabMemory, mark_dirty);
    m_chk_tab_memory.Name := 'TabMemory';
    m_chk_tab_memory.Hint := STabMemoryHint;
    m_chk_tab_memory.ShowHint := True;
    m_chk_tab_memory.Left := m_combo_one_key_completion_key.Left +
        m_combo_one_key_completion_key.Width + scale_ui(18);
    m_chk_tab_memory.Width := completion_group.ClientWidth -
        m_chk_tab_memory.Left - scale_ui(c_label_left);
    m_chk_tab_memory.Anchors := [akLeft, akTop, akRight];
    hint := create_hint_label(Self, completion_group, SOneKeyCompletionHint, scale_ui(c_control_left),
        top + scale_ui(c_row_height), completion_group.ClientWidth - scale_ui(c_control_left + c_label_left));
    hint.Anchors := [akLeft, akTop, akRight];
    fit_section_height(completion_group, hint);
end;

procedure TncSettingsForm.add_shortcut_controls;
var
    action: TncShortcutAction;
    top: Integer;
    shortcut_group: TPanel;
    header_label: TLabel;
begin
    shortcut_group := create_section_group(Self, m_scroll_shortcuts, '', scale_ui(c_first_section_top), 240);

    top := scale_ui(c_untitled_section_inner_top);
    create_side_label(Self, shortcut_group, SLabelShortcutAction, scale_ui(c_label_left), top);
    create_side_label(Self, shortcut_group, SLabelShortcutModifier, scale_ui(c_control_left), top);
    header_label := create_side_label(Self, shortcut_group, SLabelShortcutKey,
        scale_ui(c_control_left + c_shortcut_key_offset), top);

    Inc(top, header_label.Height + scale_ui(12));
    for action := Low(TncShortcutAction) to High(TncShortcutAction) do
    begin
        m_chk_shortcut_enabled[action] := create_check_box(Self, shortcut_group,
            top, shortcut_action_caption(action), shortcut_enabled_changed);
        m_chk_shortcut_enabled[action].Width := scale_ui(c_control_left - c_label_left - 10);
        m_chk_shortcut_enabled[action].Checked := True;

        m_combo_shortcut_modifiers[action] := create_combo(Self, shortcut_group, top, 140);
        populate_shortcut_modifier_combo(m_combo_shortcut_modifiers[action]);
        m_combo_shortcut_modifiers[action].OnChange := mark_dirty;

        m_combo_shortcut_keys[action] := create_combo(Self, shortcut_group, top, 150);
        m_combo_shortcut_keys[action].Left := scale_ui(c_control_left + c_shortcut_key_offset);
        populate_shortcut_key_combo(m_combo_shortcut_keys[action]);
        m_combo_shortcut_keys[action].OnChange := mark_dirty;

        if action < High(TncShortcutAction) then
            top := next_row_top(top);
    end;
    fit_section_height(shortcut_group, m_combo_shortcut_keys[High(TncShortcutAction)]);
end;

procedure TncSettingsForm.populate_candidate_page_key_scheme_combo;
var
    selected_scheme: TncCandidatePageKeyScheme;
    scheme: TncCandidatePageKeyScheme;
    pair: TncCandidateKeyPair;
begin
    if m_combo_candidate_page_keys = nil then
    begin
        Exit;
    end;

    selected_scheme := nc_resolve_candidate_page_key_scheme(get_selected_candidate_page_key_scheme,
        get_selected_one_key_completion_key);
    m_combo_candidate_page_keys.Items.BeginUpdate;
    try
        m_combo_candidate_page_keys.Items.Clear;
        for pair in key_pairs_from(ckp_minus_plus) do
        begin
            for scheme := Low(TncCandidatePageKeyScheme) to High(TncCandidatePageKeyScheme) do
            begin
                if (scheme <> cpks_shift_tab) and (nc_candidate_page_key_pair(scheme) = pair) then
                begin
                    m_combo_candidate_page_keys.Items.AddObject(key_pair_caption(pair),
                        TObject(NativeInt(Ord(scheme))));
                end;
            end;
        end;
        if get_selected_one_key_completion_key <> ock_tab then
        begin
            m_combo_candidate_page_keys.Items.AddObject(SPageKeysShiftTab,
                TObject(NativeInt(Ord(cpks_shift_tab))));
        end;
    finally
        m_combo_candidate_page_keys.Items.EndUpdate;
    end;
    select_combo_value(m_combo_candidate_page_keys, Ord(selected_scheme));
end;

procedure TncSettingsForm.populate_one_key_completion_key_combo;
begin
    if m_combo_one_key_completion_key = nil then
    begin
        Exit;
    end;

    m_combo_one_key_completion_key.Items.BeginUpdate;
    try
        m_combo_one_key_completion_key.Items.Clear;
        m_combo_one_key_completion_key.Items.Add('Tab');
        m_combo_one_key_completion_key.Items.Add('`');
    finally
        m_combo_one_key_completion_key.Items.EndUpdate;
    end;
end;

procedure TncSettingsForm.update_candidate_page_key_scheme_preview;
var
    scheme: TncCandidatePageKeyScheme;
    previous_key: string;
    next_key: string;
begin
    if (m_panel_candidate_page_previous_key = nil) or
        (m_panel_candidate_page_next_key = nil) then
    begin
        Exit;
    end;

    scheme := get_selected_candidate_page_key_scheme;
    if scheme = cpks_shift_tab then
    begin
        previous_key := 'Shift+Tab';
        next_key := 'Tab';
    end
    else
    begin
        key_pair_key_captions(nc_candidate_page_key_pair(scheme), previous_key, next_key);
    end;

    m_panel_candidate_page_previous_key.Caption := previous_key;
    m_panel_candidate_page_next_key.Caption := next_key;
    layout_key_row(m_combo_candidate_page_keys, m_label_candidate_page_previous,
        m_panel_candidate_page_previous_key, m_label_candidate_page_next, m_panel_candidate_page_next_key);
    if m_label_candidate_page_note <> nil then
    begin
        set_key_hint(m_label_candidate_page_note, key_pair_hint(SCandidatePageKeysHint,
            nc_candidate_page_key_pair(scheme)));
    end;
end;

// A hint takes the lines its text needs (a pair's note adds one or two); the
// controls below it in its card, the card and the cards below the card move
// by the difference.
procedure TncSettingsForm.set_key_hint(const hint: TLabel; const caption: string);
var
    card: TWinControl;
    old_bottom: Integer;
    delta: Integer;
    idx: Integer;
    control: TControl;
begin
    if hint = nil then
    begin
        Exit;
    end;
    hint.Caption := caption;
    delta := measure_wrapped_label_height(hint.Font, caption, hint.Width) - hint.Height;
    if delta = 0 then
    begin
        Exit;
    end;
    card := hint.Parent;
    old_bottom := hint.Top + hint.Height;
    for idx := 0 to card.ControlCount - 1 do
    begin
        control := card.Controls[idx];
        if (control <> hint) and (control.Top >= old_bottom) then
        begin
            control.Top := control.Top + delta;
        end;
    end;
    hint.Height := hint.Height + delta;
    old_bottom := card.Top + card.Height;
    card.Height := card.Height + delta;
    if card.Parent = nil then
    begin
        Exit;
    end;
    for idx := 0 to card.Parent.ControlCount - 1 do
    begin
        control := card.Parent.Controls[idx];
        if (control <> card) and (control.Top >= old_bottom) then
        begin
            control.Top := control.Top + delta;
        end;
    end;
end;

// Paging chooses first, the second and third candidate among the pairs it
// left, a character of the candidate among the rest: a list below a changed
// one shows what is left, and a choice that was taken goes back to none.
procedure TncSettingsForm.refresh_lower_key_combos;
begin
    populate_second_third_candidate_keys_combo;
    update_second_third_candidate_keys_preview;
    populate_select_character_keys_combo;
    update_select_character_keys_controls;
end;

procedure TncSettingsForm.candidate_page_key_scheme_changed(Sender: TObject);
begin
    update_candidate_page_key_scheme_preview;
    refresh_lower_key_combos;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.populate_select_character_keys_combo;
var
    page_scheme: TncCandidatePageKeyScheme;
    second_third: TncSecondThirdCandidateKeys;
    selected_keys: TncSelectCharacterKeys;
    keys: TncSelectCharacterKeys;
    pair: TncCandidateKeyPair;
begin
    if m_combo_select_character_keys = nil then
    begin
        Exit;
    end;
    page_scheme := get_selected_candidate_page_key_scheme;
    second_third := nc_resolve_second_third_candidate_keys(get_selected_second_third_candidate_keys,
        page_scheme);
    selected_keys := nc_resolve_select_character_keys(get_selected_select_character_keys,
        page_scheme, second_third);
    m_combo_select_character_keys.Items.BeginUpdate;
    try
        m_combo_select_character_keys.Items.Clear;
        m_combo_select_character_keys.Items.AddObject(SKeyPairNone, TObject(NativeInt(Ord(sck_none))));
        for pair in key_pairs_from(ckp_brackets) do
        begin
            if (pair = nc_candidate_page_key_pair(page_scheme)) or
                (pair = nc_second_third_candidate_key_pair(second_third)) then
            begin
                Continue;
            end;
            for keys := Low(TncSelectCharacterKeys) to High(TncSelectCharacterKeys) do
            begin
                if nc_select_character_key_pair(keys) = pair then
                begin
                    m_combo_select_character_keys.Items.AddObject(key_pair_caption(pair),
                        TObject(NativeInt(Ord(keys))));
                end;
            end;
        end;
    finally
        m_combo_select_character_keys.Items.EndUpdate;
    end;
    select_combo_value(m_combo_select_character_keys, Ord(selected_keys));
end;

procedure TncSettingsForm.update_select_character_keys_controls;
var
    pair: TncCandidateKeyPair;
    first_key: string;
    last_key: string;
begin
    if (m_combo_select_character_keys = nil) or (m_panel_first_character_key = nil) or
        (m_panel_last_character_key = nil) or (m_label_select_character_note = nil) then
    begin
        Exit;
    end;

    pair := nc_select_character_key_pair(get_selected_select_character_keys);
    key_pair_key_captions(pair, first_key, last_key);
    m_panel_first_character_key.Caption := first_key;
    m_panel_last_character_key.Caption := last_key;
    set_key_hint(m_label_select_character_note, key_pair_hint(SSelectCharacterKeysHint, pair));
end;

procedure TncSettingsForm.select_character_keys_changed(Sender: TObject);
begin
    update_select_character_keys_controls;
    mark_dirty(Sender);
end;

function TncSettingsForm.get_selected_select_character_keys: TncSelectCharacterKeys;
var
    value: Integer;
begin
    value := combo_value(m_combo_select_character_keys, Ord(sck_none));
    if (value < Ord(Low(TncSelectCharacterKeys))) or (value > Ord(High(TncSelectCharacterKeys))) then
    begin
        value := Ord(sck_none);
    end;
    Result := TncSelectCharacterKeys(value);
end;

procedure TncSettingsForm.set_select_character_keys_combo(const keys: TncSelectCharacterKeys);
var
    page_scheme: TncCandidatePageKeyScheme;
begin
    if m_combo_select_character_keys = nil then
    begin
        Exit;
    end;
    populate_select_character_keys_combo;
    page_scheme := get_selected_candidate_page_key_scheme;
    select_combo_value(m_combo_select_character_keys, Ord(nc_resolve_select_character_keys(keys,
        page_scheme, get_selected_second_third_candidate_keys)));
    update_select_character_keys_controls;
end;

procedure TncSettingsForm.populate_second_third_candidate_keys_combo;
var
    page_scheme: TncCandidatePageKeyScheme;
    selected_keys: TncSecondThirdCandidateKeys;
    keys: TncSecondThirdCandidateKeys;
    pair: TncCandidateKeyPair;
begin
    if m_combo_second_third_candidate_keys = nil then
    begin
        Exit;
    end;

    page_scheme := get_selected_candidate_page_key_scheme;
    selected_keys := nc_resolve_second_third_candidate_keys(get_selected_second_third_candidate_keys,
        page_scheme);
    m_combo_second_third_candidate_keys.Items.BeginUpdate;
    try
        m_combo_second_third_candidate_keys.Items.Clear;
        m_combo_second_third_candidate_keys.Items.AddObject(SKeyPairNone,
            TObject(NativeInt(Ord(stck_none))));
        for pair in key_pairs_from(ckp_semicolon_quote) do
        begin
            if pair = nc_candidate_page_key_pair(page_scheme) then
            begin
                Continue;
            end;
            for keys := Low(TncSecondThirdCandidateKeys) to High(TncSecondThirdCandidateKeys) do
            begin
                if nc_second_third_candidate_key_pair(keys) = pair then
                begin
                    m_combo_second_third_candidate_keys.Items.AddObject(key_pair_caption(pair),
                        TObject(NativeInt(Ord(keys))));
                end;
            end;
        end;
    finally
        m_combo_second_third_candidate_keys.Items.EndUpdate;
    end;
    select_combo_value(m_combo_second_third_candidate_keys, Ord(selected_keys));
end;

procedure TncSettingsForm.update_second_third_candidate_keys_preview;
var
    pair: TncCandidateKeyPair;
    second_key: string;
    third_key: string;
begin
    if (m_panel_second_candidate_key = nil) or
        (m_panel_third_candidate_key = nil) then
    begin
        Exit;
    end;

    pair := nc_second_third_candidate_key_pair(get_selected_second_third_candidate_keys);
    key_pair_key_captions(pair, second_key, third_key);
    m_panel_second_candidate_key.Caption := second_key;
    m_panel_third_candidate_key.Caption := third_key;
    if m_label_second_third_note <> nil then
    begin
        set_key_hint(m_label_second_third_note, key_pair_hint(SSecondThirdCandidateKeysHint, pair));
    end;
end;

procedure TncSettingsForm.second_third_candidate_keys_changed(Sender: TObject);
begin
    update_second_third_candidate_keys_preview;
    populate_select_character_keys_combo;
    update_select_character_keys_controls;
    mark_dirty(Sender);
end;

function TncSettingsForm.get_selected_second_third_candidate_keys:
    TncSecondThirdCandidateKeys;
var
    value: Integer;
begin
    value := combo_value(m_combo_second_third_candidate_keys, Ord(stck_none));
    if (value < Ord(Low(TncSecondThirdCandidateKeys))) or
        (value > Ord(High(TncSecondThirdCandidateKeys))) then
    begin
        value := Ord(stck_none);
    end;
    Result := TncSecondThirdCandidateKeys(value);
end;

procedure TncSettingsForm.set_second_third_candidate_keys_combo(
    const keys: TncSecondThirdCandidateKeys);
begin
    if m_combo_second_third_candidate_keys = nil then
    begin
        Exit;
    end;
    populate_second_third_candidate_keys_combo;
    select_combo_value(m_combo_second_third_candidate_keys, Ord(nc_resolve_second_third_candidate_keys(
        keys, get_selected_candidate_page_key_scheme)));
    update_second_third_candidate_keys_preview;
    populate_select_character_keys_combo;
    update_select_character_keys_controls;
end;

procedure TncSettingsForm.one_key_completion_key_changed(Sender: TObject);
begin
    populate_candidate_page_key_scheme_combo;
    update_candidate_page_key_scheme_preview;
    refresh_lower_key_combos;
    update_candidate_preview;
    mark_dirty(Sender);
end;

function TncSettingsForm.get_selected_candidate_page_key_scheme:
    TncCandidatePageKeyScheme;
var
    value: Integer;
begin
    value := combo_value(m_combo_candidate_page_keys, Ord(cpks_minus_plus));
    if (value < Ord(Low(TncCandidatePageKeyScheme))) or
        (value > Ord(High(TncCandidatePageKeyScheme))) then
    begin
        value := Ord(cpks_minus_plus);
    end;
    Result := TncCandidatePageKeyScheme(value);
end;

procedure TncSettingsForm.set_candidate_page_key_scheme_combo(
    const scheme: TncCandidatePageKeyScheme);
begin
    if m_combo_candidate_page_keys = nil then
    begin
        Exit;
    end;
    select_combo_value(m_combo_candidate_page_keys, Ord(nc_resolve_candidate_page_key_scheme(scheme,
        get_selected_one_key_completion_key)));
    update_candidate_page_key_scheme_preview;
    refresh_lower_key_combos;
end;

function TncSettingsForm.get_selected_one_key_completion_key:
    TncOneKeyCompletionKey;
begin
    Result := ock_tab;
    if (m_combo_one_key_completion_key <> nil) and
        (m_combo_one_key_completion_key.ItemIndex >=
        Ord(Low(TncOneKeyCompletionKey))) and
        (m_combo_one_key_completion_key.ItemIndex <=
        Ord(High(TncOneKeyCompletionKey))) then
    begin
        Result := TncOneKeyCompletionKey(
            m_combo_one_key_completion_key.ItemIndex);
    end;
end;

procedure TncSettingsForm.set_one_key_completion_key_combo(
    const completion_key: TncOneKeyCompletionKey);
begin
    if m_combo_one_key_completion_key = nil then
    begin
        Exit;
    end;
    m_combo_one_key_completion_key.ItemIndex := Ord(
        nc_normalize_one_key_completion_key(completion_key));
    populate_candidate_page_key_scheme_combo;
    update_candidate_page_key_scheme_preview;
    refresh_lower_key_combos;
end;

function TncSettingsForm.shortcut_from_controls(const action: TncShortcutAction): TncShortcut;
var
    modifier_index: Integer;
    key_index: Integer;
    key_code: Word;
    shift_down: Boolean;
    ctrl_down: Boolean;
    alt_down: Boolean;
begin
    modifier_index := m_combo_shortcut_modifiers[action].ItemIndex;
    key_index := m_combo_shortcut_keys[action].ItemIndex;
    key_code := 0;
    if key_index >= 0 then
    begin
        key_code := Word(NativeInt(m_combo_shortcut_keys[action].Items.Objects[key_index]));
    end;

    shift_down := modifier_index in [1, 4, 6, 7];
    ctrl_down := modifier_index in [2, 4, 5, 7];
    alt_down := modifier_index in [3, 5, 6, 7];
    Result := nc_make_shortcut(key_code, shift_down, ctrl_down, alt_down);
    Result.disabled := not m_chk_shortcut_enabled[action].Checked;
end;

procedure TncSettingsForm.set_shortcut_controls(const action: TncShortcutAction;
    const shortcut: TncShortcut);
var
    modifier_index: Integer;
    item_index: Integer;
    key_code: Word;
begin
    modifier_index := 0;
    if shortcut.ctrl_down and shortcut.shift_down and shortcut.alt_down then
    begin
        modifier_index := 7;
    end
    else if shortcut.shift_down and shortcut.alt_down then
    begin
        modifier_index := 6;
    end
    else if shortcut.ctrl_down and shortcut.alt_down then
    begin
        modifier_index := 5;
    end
    else if shortcut.ctrl_down and shortcut.shift_down then
    begin
        modifier_index := 4;
    end
    else if shortcut.alt_down then
    begin
        modifier_index := 3;
    end
    else if shortcut.ctrl_down then
    begin
        modifier_index := 2;
    end
    else if shortcut.shift_down then
    begin
        modifier_index := 1;
    end;
    m_combo_shortcut_modifiers[action].ItemIndex := modifier_index;
    m_chk_shortcut_enabled[action].Checked := not shortcut.disabled;
    m_combo_shortcut_modifiers[action].Enabled := not shortcut.disabled;
    m_combo_shortcut_keys[action].Enabled := not shortcut.disabled;

    key_code := shortcut.key_code;
    m_combo_shortcut_keys[action].ItemIndex := -1;
    for item_index := 0 to m_combo_shortcut_keys[action].Items.Count - 1 do
    begin
        if Word(NativeInt(m_combo_shortcut_keys[action].Items.Objects[item_index])) = key_code then
        begin
            m_combo_shortcut_keys[action].ItemIndex := item_index;
            Break;
        end;
    end;
end;

procedure TncSettingsForm.shortcut_enabled_changed(Sender: TObject);
var
    action: TncShortcutAction;
begin
    for action := Low(TncShortcutAction) to High(TncShortcutAction) do
    begin
        m_combo_shortcut_modifiers[action].Enabled := m_chk_shortcut_enabled[action].Checked;
        m_combo_shortcut_keys[action].Enabled := m_chk_shortcut_enabled[action].Checked;
    end;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.load_shortcut_controls(const config: TncShortcutConfig);
var
    normalized_config: TncShortcutConfig;
    action: TncShortcutAction;
begin
    normalized_config := config;
    nc_normalize_shortcut_config(normalized_config);
    for action := Low(TncShortcutAction) to High(TncShortcutAction) do
    begin
        set_shortcut_controls(action, nc_shortcut_for_action(normalized_config, action));
    end;
end;

function TncCustomPhraseGrid.CanEditShow: Boolean;
begin
    Result := (Col <> 2) and inherited CanEditShow;
end;

procedure TncCustomPhraseGrid.DrawCell(ACol, ARow: Longint; ARect: TRect;
    AState: TGridDrawState);
var box: TRect; size: Integer; state: TThemedButton;
begin
    if (ACol <> 2) or (ARow = 0) then
    begin
        inherited;
        Exit;
    end;
    if not nc_custom_phrase_candidate_allowed(Cells[1, ARow]) then
        state := tbCheckBoxUncheckedDisabled
    else if Cells[2, ARow] = '1' then
        state := tbCheckBoxCheckedNormal
    else
        state := tbCheckBoxUncheckedNormal;
    size := scale_ui_for_dpi(14, CurrentPPI);
    box := Rect(0, 0, size, size);
    OffsetRect(box, ARect.Left + (ARect.Width - size) div 2,
        ARect.Top + (ARect.Height - size) div 2);
    StyleServices.DrawElement(Canvas.Handle, StyleServices.GetElementDetails(state), box);
end;

procedure TncCustomPhraseGrid.toggle_candidate(const ARow: Integer);
begin
    if (ARow < 1) or (ARow >= RowCount) or
        not nc_custom_phrase_candidate_allowed(Cells[1, ARow]) then Exit;
    if Cells[2, ARow] = '1' then SetEditText(2, ARow, '')
    else SetEditText(2, ARow, '1');
end;

procedure TncCustomPhraseGrid.KeyPress(var Key: Char);
begin
    if Col <> 2 then
    begin
        inherited;
        Exit;
    end;
    if Key = ' ' then toggle_candidate(Row);
    Key := #0;
end;

procedure TncCustomPhraseGrid.MouseDown(Button: TMouseButton; Shift: TShiftState;
    X, Y: Integer);
var ACol, ARow: Longint;
begin
    inherited;
    if Button <> mbLeft then Exit;
    MouseToCell(X, Y, ACol, ARow);
    if ACol = 2 then toggle_candidate(ARow);
end;

procedure TncSettingsForm.add_custom_phrase_controls;
var panel: TPanel; hint: TLabel; top, idx: Integer;
    button: TncModernButton;
const captions: array[0..5] of string = ('新增', '删除', '上移', '下移', '导入', '导出');
begin
    panel := create_section_group(Self, m_scroll_custom_phrases, '',
        scale_ui(c_first_section_top), 340);
    hint := create_hint_label(Self, panel, Format(SCustomPhraseHint, [c_custom_phrase_max_candidate_chars]),
        scale_ui(c_label_left), scale_ui(c_untitled_section_inner_top), panel.Width - scale_ui(c_label_left * 2));
    hint.Anchors := [akLeft, akTop, akRight];
    top := hint.Top + hint.Height + scale_ui(10);
    m_custom_phrase_grid := TncCustomPhraseGrid.Create(Self);
    m_custom_phrase_grid.Name := 'CustomPhraseGrid';
    m_custom_phrase_grid.Parent := panel;
    m_custom_phrase_grid.SetBounds(scale_ui(c_label_left), top,
        panel.Width - scale_ui(c_label_left * 2), scale_ui(200));
    m_custom_phrase_grid.Anchors := [akLeft, akTop, akRight];
    m_custom_phrase_grid.ColCount := 3;
    m_custom_phrase_grid.RowCount := 2;
    m_custom_phrase_grid.FixedCols := 0;
    m_custom_phrase_grid.FixedRows := 1;
    m_custom_phrase_grid.DefaultRowHeight := scale_ui(26);
    m_custom_phrase_grid.DrawingStyle := gdsThemed;
    m_custom_phrase_grid.Options := [goFixedVertLine, goFixedHorzLine,
        goVertLine, goHorzLine, goEditing, goAlwaysShowEditor, goTabs, goThumbTracking];
    m_custom_phrase_grid.Cells[0, 0] := '快捷码';
    m_custom_phrase_grid.Cells[1, 0] := '短语内容';
    m_custom_phrase_grid.Cells[2, 0] := '作为首选';
    m_custom_phrase_grid.OnSetEditText := on_custom_phrase_edit;
    TncCustomPhraseGrid(m_custom_phrase_grid).OnResize := on_custom_phrase_resize;
    on_custom_phrase_resize(nil);
    top := top + m_custom_phrase_grid.Height + scale_ui(10);
    for idx := 0 to High(captions) do
    begin
        button := TncModernButton.Create(Self);
        button.Name := 'CustomPhraseAction' + IntToStr(idx);
        button.Parent := panel;
        button.SetBounds(scale_ui(c_label_left + idx * 80), top,
            scale_ui(70), scale_ui(c_button_height));
        button.Caption := captions[idx];
        button.Tag := idx;
        case idx of
            0: button.OnClick := on_custom_phrase_add;
            1: button.OnClick := on_custom_phrase_delete;
            2, 3: button.OnClick := on_custom_phrase_move;
            4: button.OnClick := on_custom_phrase_import;
            5: button.OnClick := on_custom_phrase_export;
        end;
    end;
    m_custom_phrase_notice := create_hint_label(Self, panel,
        SCustomPhraseOrder, scale_ui(c_label_left),
        top + scale_ui(c_button_height + 12), panel.Width - scale_ui(c_label_left * 2));
    m_custom_phrase_notice.Name := 'CustomPhraseNotice';
    m_custom_phrase_notice.Anchors := [akLeft, akTop, akRight];
    m_custom_phrase_notice.Height := scale_ui(40);
    fit_section_height(panel, m_custom_phrase_notice);
end;

procedure TncSettingsForm.on_custom_phrase_resize(Sender: TObject);
var dpi: Integer;
begin
    if m_custom_phrase_grid = nil then Exit;
    dpi := m_custom_phrase_grid.CurrentPPI;
    m_custom_phrase_grid.ColWidths[0] := scale_ui_for_dpi(100, dpi);
    m_custom_phrase_grid.ColWidths[2] := scale_ui_for_dpi(86, dpi);
    m_custom_phrase_grid.ColWidths[1] := Max(scale_ui_for_dpi(100, dpi),
        m_custom_phrase_grid.ClientWidth - m_custom_phrase_grid.ColWidths[0] -
        m_custom_phrase_grid.ColWidths[2] - scale_ui_for_dpi(24, dpi));
end;

procedure TncSettingsForm.load_custom_phrase_controls(const phrases: TncCustomPhraseList);
var idx: Integer;
begin
    m_loading_custom_phrases := True;
    try
        m_custom_phrase_grid.RowCount := Max(2, Length(phrases) + 1);
        for idx := 1 to m_custom_phrase_grid.RowCount - 1 do
        begin
            m_custom_phrase_grid.Cells[0, idx] := '';
            m_custom_phrase_grid.Cells[1, idx] := '';
            m_custom_phrase_grid.Cells[2, idx] := '';
        end;
        for idx := 0 to High(phrases) do
        begin
            m_custom_phrase_grid.Cells[0, idx + 1] := phrases[idx].shortcut;
            m_custom_phrase_grid.Cells[1, idx + 1] := phrases[idx].text;
            if phrases[idx].as_candidate and nc_custom_phrase_candidate_allowed(phrases[idx].text) then
                m_custom_phrase_grid.Cells[2, idx + 1] := '1';
        end;
    finally
        m_loading_custom_phrases := False;
    end;
    update_custom_phrase_notice;
end;

function TncSettingsForm.read_custom_phrase_controls(out phrases: TncCustomPhraseList;
    out error_text: string): Boolean;
var idx, count: Integer; key, text: string;
begin
    phrases := nil;
    error_text := '';
    count := 0;
    SetLength(phrases, m_custom_phrase_grid.RowCount - 1);
    for idx := 1 to m_custom_phrase_grid.RowCount - 1 do
    begin
        key := Trim(m_custom_phrase_grid.Cells[0, idx]);
        text := m_custom_phrase_grid.Cells[1, idx];
        if (key = '') and (Trim(text) = '') then Continue;
        key := nc_custom_phrase_key(key);
        if key = '' then
            error_text := Format(SCustomPhraseInvalidKey, [idx])
        else if not nc_custom_phrase_text_valid(text) then
            error_text := Format(SCustomPhraseInvalidText, [idx])
        else if count >= c_custom_phrase_max_count then
            error_text := SCustomPhraseTooMany;
        if error_text <> '' then Exit(False);
        phrases[count].shortcut := key;
        phrases[count].text := text;
        phrases[count].as_candidate := (m_custom_phrase_grid.Cells[2, idx] = '1') and
            nc_custom_phrase_candidate_allowed(text);
        Inc(count);
    end;
    SetLength(phrases, count);
    Result := True;
end;

procedure TncSettingsForm.update_custom_phrase_notice;
var seen: TStringList; idx: Integer; key: string;
begin
    if m_custom_phrase_notice = nil then Exit;
    m_custom_phrase_notice.Caption := SCustomPhraseOrder;
    m_custom_phrase_notice.Font.Color := clGrayText;
    seen := TStringList.Create;
    try
        seen.Sorted := True;
        for idx := 1 to m_custom_phrase_grid.RowCount - 1 do
        begin
            key := nc_custom_phrase_key(m_custom_phrase_grid.Cells[0, idx]);
            if key = '' then Continue;
            if seen.IndexOf(key) >= 0 then
            begin
                m_custom_phrase_notice.Caption := Format(SCustomPhraseDuplicate, [key]);
                m_custom_phrase_notice.Font.Color := RGB(160, 90, 0);
                Exit;
            end;
            seen.Add(key);
        end;
    finally
        seen.Free;
    end;
end;

procedure TncSettingsForm.on_custom_phrase_edit(Sender: TObject; ACol, ARow: Longint;
    const Value: string);
begin
    if m_loading_custom_phrases then Exit;
    if (ACol = 1) and (ARow > 0) then
    begin
        if not nc_custom_phrase_candidate_allowed(Value) then
            m_custom_phrase_grid.Cells[2, ARow] := '';
        m_custom_phrase_grid.Invalidate;
    end;
    update_custom_phrase_notice;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.on_custom_phrase_add(Sender: TObject);
var row: Integer;
begin
    row := m_custom_phrase_grid.RowCount - 1;
    if (m_custom_phrase_grid.Cells[0, row] <> '') or
        (m_custom_phrase_grid.Cells[1, row] <> '') then
    begin
        if row >= c_custom_phrase_max_count then
        begin
            Application.MessageBox(PChar(SCustomPhraseTooMany), PChar(STabCustomPhrases), MB_OK);
            Exit;
        end;
        m_custom_phrase_grid.RowCount := m_custom_phrase_grid.RowCount + 1;
        Inc(row);
    end;
    m_custom_phrase_grid.Row := row;
    m_custom_phrase_grid.Col := 0;
    if m_custom_phrase_grid.CanFocus then m_custom_phrase_grid.SetFocus;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.on_custom_phrase_delete(Sender: TObject);
var idx, row: Integer;
begin
    row := m_custom_phrase_grid.Row;
    if row < 1 then Exit;
    for idx := row to m_custom_phrase_grid.RowCount - 2 do
        m_custom_phrase_grid.Rows[idx].Assign(m_custom_phrase_grid.Rows[idx + 1]);
    if m_custom_phrase_grid.RowCount > 2 then
        m_custom_phrase_grid.RowCount := m_custom_phrase_grid.RowCount - 1
    else
    begin
        m_custom_phrase_grid.Cells[0, 1] := '';
        m_custom_phrase_grid.Cells[1, 1] := '';
        m_custom_phrase_grid.Cells[2, 1] := '';
    end;
    update_custom_phrase_notice;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.on_custom_phrase_move(Sender: TObject);
var row, target, col: Integer; value: string;
begin
    row := m_custom_phrase_grid.Row;
    target := row - 1;
    if TComponent(Sender).Tag = 3 then target := row + 1;
    if (row < 1) or (target < 1) or (target >= m_custom_phrase_grid.RowCount) then Exit;
    for col := 0 to m_custom_phrase_grid.ColCount - 1 do
    begin
        value := m_custom_phrase_grid.Cells[col, row];
        m_custom_phrase_grid.Cells[col, row] := m_custom_phrase_grid.Cells[col, target];
        m_custom_phrase_grid.Cells[col, target] := value;
    end;
    m_custom_phrase_grid.Row := target;
    update_custom_phrase_notice;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.on_custom_phrase_import(Sender: TObject);
var dialog: TOpenDialog; imported, current: TncCustomPhraseList; error_text: string;
    stream: TFileStream; reader: TStreamReader;
begin
    if not read_custom_phrase_controls(current, error_text) then
    begin
        Application.MessageBox(PChar(error_text), PChar(STabCustomPhrases), MB_OK or MB_ICONWARNING);
        Exit;
    end;
    dialog := TOpenDialog.Create(Self);
    try
        dialog.Filter := SCustomPhraseFileFilter;
        dialog.Options := [ofFileMustExist, ofPathMustExist, ofEnableSizing];
        if not dialog.Execute then Exit;
        try
            stream := TFileStream.Create(dialog.FileName, fmOpenRead or fmShareDenyWrite);
            try
                if stream.Size > 16 * 1024 * 1024 then
                    raise EConvertError.Create(SCustomPhraseInvalidFile);
                reader := TStreamReader.Create(stream, TEncoding.UTF8, True);
                try
                    if not nc_parse_custom_phrases(reader.ReadToEnd, imported) then
                        raise EConvertError.Create(SCustomPhraseInvalidFile);
                finally reader.Free; end;
            finally stream.Free; end;
            if Length(current) + Length(imported) > c_custom_phrase_max_count then
                raise EConvertError.Create(SCustomPhraseTooMany);
            load_custom_phrase_controls(current + imported);
            mark_dirty(Sender);
        except
            on E: Exception do
                Application.MessageBox(PChar(E.Message), PChar(STabCustomPhrases), MB_OK or MB_ICONWARNING);
        end;
    finally
        dialog.Free;
    end;
end;

procedure TncSettingsForm.on_custom_phrase_export(Sender: TObject);
var dialog: TSaveDialog; phrases: TncCustomPhraseList; error_text: string;
begin
    if not read_custom_phrase_controls(phrases, error_text) then
    begin
        Application.MessageBox(PChar(error_text), PChar(STabCustomPhrases), MB_OK or MB_ICONWARNING);
        Exit;
    end;
    dialog := TSaveDialog.Create(Self);
    try
        dialog.Filter := SCustomPhraseFileFilter;
        dialog.DefaultExt := 'json';
        dialog.FileName := 'cassotis_custom_phrases.json';
        dialog.Options := [ofOverwritePrompt, ofPathMustExist, ofEnableSizing];
        if dialog.Execute then
        try
            TFile.WriteAllText(dialog.FileName, nc_custom_phrases_to_json(phrases), TEncoding.UTF8);
        except
            on E: Exception do
                Application.MessageBox(PChar(E.Message), PChar(STabCustomPhrases), MB_OK or MB_ICONWARNING);
        end;
    finally
        dialog.Free;
    end;
end;

function TncSettingsForm.add_logging_controls(const start_top: Integer): Integer;
var
    top: Integer;
    logging_group: TPanel;
    size_label: TLabel;
    debug_hint: TLabel;
begin
    logging_group := create_section_group(Self, m_scroll_advanced, SGroupDebugLogging, start_top, 260);
    logging_group.Name := 'SettingsLoggingGroup';
    logging_group.Caption := '';

    top := scale_ui(c_section_inner_top);
    create_label(Self, logging_group, SGroupDebug, top);
    m_chk_debug_mode := create_check_box(Self, logging_group, top, SCheckEnableDebugMode, mark_dirty);
    m_chk_debug_mode.Name := 'SettingsDebugMode';
    place_in_control_column(m_chk_debug_mode, logging_group);
    debug_hint := create_hint_label(Self, logging_group, SHintDebugMode, scale_ui(c_control_left),
        top + scale_ui(c_check_row_pitch - 4), logging_group.ClientWidth - scale_ui(c_control_left + c_label_left));
    debug_hint.Anchors := [akLeft, akTop, akRight];

    top := debug_hint.Top + debug_hint.Height + scale_ui(c_key_row_gap);
    create_label(Self, logging_group, SGroupLogging, top);
    m_chk_log_enabled := create_check_box(Self, logging_group, top, SCheckEnableLogging, mark_dirty);
    m_chk_log_enabled.Name := 'SettingsLoggingEnabled';
    place_in_control_column(m_chk_log_enabled, logging_group);

    // The path runs to the browse button at the card's right edge; the size
    // ends under that button.
    top := next_row_top(top);
    create_label(Self, logging_group, SLabelLogPath, top + scale_ui(c_row_height + c_general_row_gap));
    m_edit_log_path := TEdit.Create(Self);
    m_edit_log_path.Name := 'SettingsLogPath';
    m_edit_log_path.Parent := logging_group;
    m_edit_log_path.Left := scale_ui(c_control_left);
    m_edit_log_path.Top := next_row_top(top);
    m_edit_log_path.Width := logging_group.ClientWidth - m_edit_log_path.Left - scale_ui(c_label_left) -
        scale_ui(c_browse_button_gap + c_browse_button_width);
    m_edit_log_path.Anchors := [akLeft, akTop, akRight];
    configure_path_edit(m_edit_log_path, get_default_log_path);
    m_edit_log_path.OnChange := mark_dirty;
    m_btn_log_path := create_browse_button(Self, logging_group, m_edit_log_path.Top, on_browse_log_path);
    m_btn_log_path.Left := m_edit_log_path.Left + m_edit_log_path.Width + scale_ui(c_browse_button_gap);
    m_btn_log_path.Anchors := [akTop, akRight];

    create_label(Self, logging_group, SLabelLogLevel, top);
    m_edit_log_max_size_kb := TEdit.Create(Self);
    m_edit_log_max_size_kb.Name := 'SettingsLogMaxSize';
    m_edit_log_max_size_kb.Parent := logging_group;
    m_edit_log_max_size_kb.Width := scale_ui(c_log_size_edit_width);
    m_edit_log_max_size_kb.Left := m_btn_log_path.Left + m_btn_log_path.Width - m_edit_log_max_size_kb.Width;
    m_edit_log_max_size_kb.Top := top;
    m_edit_log_max_size_kb.Anchors := [akTop, akRight];
    configure_numeric_edit(m_edit_log_max_size_kb, '64..1048576');
    m_edit_log_max_size_kb.OnChange := mark_dirty;
    size_label := create_side_label(Self, logging_group, SLabelMaxLogSize, 0, top + scale_ui(4));
    size_label.Left := m_edit_log_max_size_kb.Left - scale_ui(8) - size_label.Width;
    size_label.Anchors := [akTop, akRight];

    m_combo_log_level := create_combo(Self, logging_group, top, c_combo_width);
    m_combo_log_level.Name := 'SettingsLogLevel';
    m_combo_log_level.Width := Min(scale_ui(c_combo_width),
        size_label.Left - scale_ui(16) - m_combo_log_level.Left);
    m_combo_log_level.Items.Add(SOptionLogDebug);
    m_combo_log_level.Items.Add(SOptionLogInfo);
    m_combo_log_level.Items.Add(SOptionLogWarn);
    m_combo_log_level.Items.Add(SOptionLogError);
    m_combo_log_level.OnChange := mark_dirty;

    top := next_row_top(m_edit_log_path.Top);
    m_btn_open_log_folder := create_action_button(Self, logging_group, scale_ui(c_control_left), top,
        SButtonOpenLogFolder, on_open_log_folder);
    m_btn_log_defaults := create_action_button(Self, logging_group,
        m_btn_open_log_folder.Left + m_btn_open_log_folder.Width + scale_ui(10), top,
        SButtonUseDefaultLogging, on_log_defaults_click);
    fit_section_height(logging_group, m_btn_log_defaults);
    Result := logging_group.Top + logging_group.Height + scale_ui(c_section_gap);
end;

procedure TncSettingsForm.add_advanced_controls;
var
    top: Integer;
    section_top: Integer;
    dictionary_group: TPanel;
    tools_group: TPanel;
begin
    dictionary_group := create_section_group(Self, m_scroll_advanced, SGroupUserDictionary,
        scale_ui(c_first_section_top), 120);
    dictionary_group.Name := 'SettingsUserDictionaryGroup';
    dictionary_group.Caption := '';
    top := scale_ui(c_section_inner_top);
    m_hint_user_dictionary := create_hint_label(Self, dictionary_group, SHintUserDictionary,
        scale_ui(c_label_left), top, dictionary_group.ClientWidth - scale_ui(c_label_left * 2));
    m_hint_user_dictionary.Anchors := [akLeft, akTop, akRight];
    top := m_hint_user_dictionary.Top + m_hint_user_dictionary.Height + scale_ui(8);
    m_btn_manage_user_words := create_action_button(Self, dictionary_group, scale_ui(c_label_left), top,
        SButtonManageUserWords, on_manage_user_words_click);
    m_btn_manage_user_words.Name := 'SettingsManageUserWords';
    m_btn_export_user_words := create_action_button(Self, dictionary_group,
        m_btn_manage_user_words.Left + m_btn_manage_user_words.Width + scale_ui(10), top,
        SButtonExportUserWords, on_export_user_words_click);
    m_btn_export_user_words.Name := 'SettingsExportUserWords';
    m_btn_import_user_words := create_action_button(Self, dictionary_group,
        m_btn_export_user_words.Left + m_btn_export_user_words.Width + scale_ui(10), top,
        SButtonImportUserWords, on_import_user_words_click);
    m_btn_import_user_words.Name := 'SettingsImportUserWords';
    m_btn_clear_user_dictionary := create_action_button(Self, dictionary_group,
        m_btn_import_user_words.Left + m_btn_import_user_words.Width + scale_ui(10), top,
        SButtonClearUserDictionary, on_clear_user_dictionary_click);
    fit_section_height(dictionary_group, m_btn_clear_user_dictionary);

    section_top := dictionary_group.Top + dictionary_group.Height + scale_ui(c_section_gap);
    section_top := add_logging_controls(section_top);

    tools_group := create_section_group(Self, m_scroll_advanced, SGroupConfigTools, section_top, 90);
    tools_group.Name := 'SettingsConfigToolsGroup';
    tools_group.Caption := '';
    top := scale_ui(c_section_inner_top);
    m_btn_open_config_folder := create_action_button(Self, tools_group, scale_ui(c_label_left), top,
        SButtonOpenConfigFolder, on_open_config_folder);
    m_btn_open_config_file := create_action_button(Self, tools_group,
        m_btn_open_config_folder.Left + m_btn_open_config_folder.Width + scale_ui(10), top,
        SButtonOpenConfigFile, on_open_config_file);
    fit_section_height(tools_group, m_btn_open_config_file);
end;

procedure TncSettingsForm.on_clear_user_dictionary_click(Sender: TObject);
begin
    if MessageBox(Handle, PChar(SConfirmClearUserDictionary), PChar(Caption),
        MB_YESNO or MB_ICONWARNING or MB_DEFBUTTON2) <> IDYES then
    begin
        Exit;
    end;

    if (not Assigned(m_clear_user_dictionary_proc)) or
        (not m_clear_user_dictionary_proc()) then
    begin
        MessageBox(Handle, PChar(SClearUserDictionaryFailed), PChar(Caption),
            MB_OK or MB_ICONERROR);
        Exit;
    end;

    MessageBox(Handle, PChar(SClearUserDictionarySucceeded), PChar(Caption),
        MB_OK or MB_ICONINFORMATION);
end;

procedure TncSettingsForm.on_import_user_words_click(Sender: TObject);
var
    dialog: TOpenDialog;
    entries, imported: Integer;
    done: Boolean;
begin
    if not Assigned(m_import_user_words_proc) then
        Exit;
    // The format and the risks first: the file dialog comes only after them.
    if MessageBox(Handle, PChar(SConfirmImportUserWords), PChar(Caption),
        MB_YESNO or MB_ICONWARNING or MB_DEFBUTTON2) <> IDYES then
        Exit;
    dialog := TOpenDialog.Create(Self);
    try
        dialog.Title := SDialogSelectUserWordsFile;
        dialog.Filter := SFilterUserWordsFiles;
        dialog.Options := [ofFileMustExist, ofPathMustExist, ofEnableSizing];
        if not dialog.Execute then
            Exit;
        Screen.Cursor := crHourGlass;
        try
            done := m_import_user_words_proc(dialog.FileName, entries, imported);
        finally
            Screen.Cursor := crDefault;
        end;
        if done and (imported > 0) then
            MessageBox(Handle, PChar(Format(SImportUserWordsSucceeded, [imported, entries])), PChar(Caption),
                MB_OK or MB_ICONINFORMATION)
        else
            MessageBox(Handle, PChar(SImportUserWordsFailed), PChar(Caption), MB_OK or MB_ICONERROR);
    finally
        dialog.Free;
    end;
end;

procedure TncSettingsForm.on_export_user_words_click(Sender: TObject);
var
    dialog: TSaveDialog;
    exported: Integer;
    done: Boolean;
begin
    if not Assigned(m_export_user_words_proc) then
        Exit;
    dialog := TSaveDialog.Create(Self);
    try
        dialog.Title := SDialogExportUserWordsFile;
        dialog.Filter := SFilterExportUserWordsFiles;
        dialog.DefaultExt := 'csv';
        dialog.FileName := Format(SExportUserWordsFileName, [FormatDateTime('yyyymmdd', Now)]);
        dialog.Options := [ofOverwritePrompt, ofPathMustExist, ofEnableSizing];
        if not dialog.Execute then
            Exit;
        Screen.Cursor := crHourGlass;
        try
            done := m_export_user_words_proc(dialog.FileName, exported);
        finally
            Screen.Cursor := crDefault;
        end;
        if not done then
            MessageBox(Handle, PChar(SExportUserWordsFailed), PChar(Caption), MB_OK or MB_ICONERROR)
        else if exported = 0 then
            MessageBox(Handle, PChar(SExportUserWordsEmpty), PChar(Caption), MB_OK or MB_ICONINFORMATION)
        else
            MessageBox(Handle, PChar(Format(SExportUserWordsSucceeded, [exported])), PChar(Caption),
                MB_OK or MB_ICONINFORMATION);
    finally
        dialog.Free;
    end;
end;

procedure TncSettingsForm.on_manage_user_words_click(Sender: TObject);
var
    path, content: string;
    guid: TGUID;
    exported, skipped: Integer;
    entries: TncUserWordImportEntries;
    loaded: Boolean;
    form: TncUserWordsForm;
begin
    if (not Assigned(m_export_user_words_proc)) or (not Assigned(m_forget_user_words_proc)) then
        Exit;
    // The host writes the words where this process can read them.
    CreateGUID(guid);
    path := TPath.Combine(TPath.GetTempPath, 'cassotis_user_words_' +
        StringReplace(StringReplace(GUIDToString(guid), '{', '', [rfReplaceAll]), '}', '', [rfReplaceAll]) +
        '.csv');
    entries := nil;
    Screen.Cursor := crHourGlass;
    try
        loaded := m_export_user_words_proc(path, exported) and nc_read_user_word_import_file(path, content);
        if loaded and (exported > 0) then
            nc_parse_user_word_import(content, entries, skipped);
    finally
        Screen.Cursor := crDefault;
        if FileExists(path) then
            System.SysUtils.DeleteFile(path);
    end;
    if not loaded then
    begin
        MessageBox(Handle, PChar(SLoadUserWordsFailed), PChar(Caption), MB_OK or MB_ICONERROR);
        Exit;
    end;
    form := TncUserWordsForm.CreateWith(Self, entries, m_forget_user_words_proc);
    try
        form.ShowModal;
    finally
        form.Free;
    end;
end;

function nc_create_user_words_form(const owner: TComponent; const entries: TncUserWordImportEntries;
    const forget_proc: TncForgetUserWordsProc): TForm;
begin
    Result := TncUserWordsForm.CreateWith(owner, entries, forget_proc);
end;

constructor TncUserWordsForm.CreateWith(const owner: TComponent; const entries: TncUserWordImportEntries;
    const forget_proc: TncForgetUserWordsProc);
var
    margin, gap, top, bottom_top: Integer;
    column: TListColumn;
begin
    inherited CreateNew(owner);
    m_entries := entries;
    m_forget_proc := forget_proc;
    BorderStyle := bsSizeable;
    BorderIcons := [biSystemMenu];
    Caption := SUserWordsTitle;
    ClientWidth := scale_ui(560);
    ClientHeight := scale_ui(520);
    Constraints.MinWidth := scale_ui(420);
    Constraints.MinHeight := scale_ui(320);
    Position := poOwnerFormCenter;
    if (Application.Icon <> nil) and (Application.Icon.Handle <> 0) then
        Icon.Assign(Application.Icon);
    Font.Name := 'Microsoft YaHei UI';
    Font.Size := 9;
    Color := c_ui_back;
    margin := scale_ui(16);
    gap := scale_ui(10);

    top := margin;
    m_search := TEdit.Create(Self);
    m_search.Parent := Self;
    m_search.Name := 'UserWordsSearch';
    m_search.Text := '';
    m_search.SetBounds(margin, top, scale_ui(240), scale_ui(c_button_height));
    m_search.TextHint := SUserWordsSearchHint;
    m_search.OnChange := on_search_change;

    m_count_label := TLabel.Create(Self);
    m_count_label.Parent := Self;
    m_count_label.Name := 'UserWordsCount';
    m_count_label.AutoSize := False;
    m_count_label.Alignment := taRightJustify;
    m_count_label.Layout := tlCenter;
    m_count_label.Font.Color := c_ui_text_secondary;
    m_count_label.SetBounds(m_search.Left + m_search.Width + gap, top,
        ClientWidth - margin - (m_search.Left + m_search.Width + gap), m_search.Height);
    m_count_label.Anchors := [akLeft, akTop, akRight];

    bottom_top := ClientHeight - margin - scale_ui(c_footer_button_height);
    m_btn_close := TncModernButton.Create(Self);
    m_btn_close.Parent := Self;
    m_btn_close.Name := 'UserWordsClose';
    m_btn_close.Caption := SButtonCloseUserWords;
    m_btn_close.VisualKind := mbkSecondary;
    m_btn_close.Cancel := True;
    m_btn_close.SetBounds(ClientWidth - margin - scale_ui(c_action_button_width), bottom_top,
        scale_ui(c_action_button_width), scale_ui(c_footer_button_height));
    m_btn_close.Anchors := [akRight, akBottom];
    m_btn_close.OnClick := on_close_click;

    m_btn_delete := TncModernButton.Create(Self);
    m_btn_delete.Parent := Self;
    m_btn_delete.Name := 'UserWordsDelete';
    m_btn_delete.Caption := SButtonDeleteUserWords;
    m_btn_delete.VisualKind := mbkSecondary;
    m_btn_delete.SetBounds(margin, bottom_top, scale_ui(c_action_button_width),
        scale_ui(c_footer_button_height));
    m_btn_delete.Anchors := [akLeft, akBottom];
    m_btn_delete.OnClick := on_delete_click;

    m_list := TListView.Create(Self);
    m_list.Parent := Self;
    m_list.Name := 'UserWordsList';
    m_list.ViewStyle := vsReport;
    m_list.OwnerData := True;
    m_list.ReadOnly := True;
    m_list.RowSelect := True;
    m_list.MultiSelect := True;
    m_list.HideSelection := False;
    m_list.SetBounds(margin, top + m_search.Height + gap, ClientWidth - margin * 2,
        bottom_top - gap - (top + m_search.Height + gap));
    m_list.Anchors := [akLeft, akTop, akRight, akBottom];
    column := m_list.Columns.Add;
    column.Caption := SUserWordsColumnText;
    column.Width := scale_ui(220);
    column := m_list.Columns.Add;
    column.Caption := SUserWordsColumnPinyin;
    column.Width := scale_ui(180);
    column := m_list.Columns.Add;
    column.Caption := SUserWordsColumnCount;
    column.Alignment := taRightJustify;
    column.Width := scale_ui(96);
    m_list.OnData := on_list_data;
    m_list.OnChange := on_list_change;
    m_list.OnKeyDown := on_list_key_down;
    KeyPreview := True;
    OnKeyDown := on_form_key_down;
    ActiveControl := m_search;
    apply_filter;
end;

procedure TncUserWordsForm.apply_filter;
var
    query, compact: string;
    idx, count: Integer;
begin
    query := LowerCase(Trim(m_search.Text));
    compact := StringReplace(StringReplace(query, '''', '', [rfReplaceAll]), ' ', '', [rfReplaceAll]);
    SetLength(m_shown, Length(m_entries));
    count := 0;
    for idx := 0 to High(m_entries) do
        // A word holds the query, or its pinyin begins with the letters.
        if (query = '') or (Pos(query, m_entries[idx].text) > 0) or
            ((compact <> '') and
            StringReplace(m_entries[idx].pinyin, '''', '', [rfReplaceAll]).StartsWith(compact)) then
        begin
            m_shown[count] := idx;
            Inc(count);
        end;
    SetLength(m_shown, count);
    m_list.Items.BeginUpdate;
    try
        m_list.ClearSelection;
        m_list.Items.Count := count;
    finally
        m_list.Items.EndUpdate;
    end;
    m_list.Invalidate;
    if count = Length(m_entries) then
        m_count_label.Caption := Format(SUserWordsCount, [Length(m_entries)])
    else
        m_count_label.Caption := Format(SUserWordsFilteredCount, [count, Length(m_entries)]);
    update_buttons;
end;

procedure TncUserWordsForm.update_buttons;
begin
    m_btn_delete.Enabled := (m_list <> nil) and (m_list.SelCount > 0);
end;

procedure TncUserWordsForm.on_search_change(Sender: TObject);
begin
    apply_filter;
end;

procedure TncUserWordsForm.on_list_data(Sender: TObject; Item: TListItem);
var
    entry: TncUserWordImportEntry;
begin
    if (Item.Index < 0) or (Item.Index >= Length(m_shown)) then
        Exit;
    entry := m_entries[m_shown[Item.Index]];
    Item.Caption := entry.text;
    Item.SubItems.Add(entry.pinyin);
    Item.SubItems.Add(IntToStr(entry.count));
end;

procedure TncUserWordsForm.on_list_change(Sender: TObject; Item: TListItem; Change: TItemChange);
begin
    update_buttons;
end;

procedure TncUserWordsForm.on_list_key_down(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
    if Key = VK_DELETE then
    begin
        Key := 0;
        on_delete_click(Sender);
    end
    else if (Key = Ord('A')) and (ssCtrl in Shift) then
    begin
        Key := 0;
        m_list.SelectAll;
        update_buttons;
    end;
end;

procedure TncUserWordsForm.on_delete_click(Sender: TObject);
var
    item: TListItem;
    picked, kept: TncUserWordImportEntries;
    gone: TArray<Boolean>;
    idx, count, removed: Integer;
begin
    SetLength(gone, Length(m_entries));
    SetLength(picked, m_list.SelCount);
    count := 0;
    item := m_list.Selected;
    while (item <> nil) and (count < Length(picked)) do
    begin
        if (item.Index >= 0) and (item.Index < Length(m_shown)) and not gone[m_shown[item.Index]] then
        begin
            picked[count] := m_entries[m_shown[item.Index]];
            gone[m_shown[item.Index]] := True;
            Inc(count);
        end;
        item := m_list.GetNextItem(item, sdAll, [isSelected]);
    end;
    SetLength(picked, count);
    if count = 0 then
        Exit;
    if MessageBox(Handle, PChar(Format(SConfirmDeleteUserWords, [Length(picked)])), PChar(Caption),
        MB_YESNO or MB_ICONWARNING or MB_DEFBUTTON2) <> IDYES then
        Exit;
    Screen.Cursor := crHourGlass;
    try
        if not m_forget_proc(picked, removed) then
        begin
            MessageBox(Handle, PChar(SDeleteUserWordsFailed), PChar(Caption), MB_OK or MB_ICONERROR);
            Exit;
        end;
    finally
        Screen.Cursor := crDefault;
    end;
    SetLength(kept, Length(m_entries));
    count := 0;
    for idx := 0 to High(m_entries) do
        if not gone[idx] then
        begin
            kept[count] := m_entries[idx];
            Inc(count);
        end;
    SetLength(kept, count);
    m_entries := kept;
    apply_filter;
end;

procedure TncUserWordsForm.on_close_click(Sender: TObject);
begin
    ModalResult := mrClose;
end;

procedure TncUserWordsForm.on_form_key_down(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
    if Key = VK_ESCAPE then
    begin
        Key := 0;
        ModalResult := mrClose;
    end;
end;

// 五笔混输 types simplified Chinese only: choosing it leaves traditional, and
// choosing traditional leaves it for full pinyin.
procedure TncSettingsForm.on_input_scheme_change(Sender: TObject);
begin
    if (m_combo_pinyin_input_scheme.ItemIndex = c_wubi_mixed_scheme_item) and
        (m_combo_input_mode.ItemIndex = 1) then
        m_combo_input_mode.ItemIndex := 0;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.on_input_mode_change(Sender: TObject);
begin
    if (m_combo_input_mode.ItemIndex = 1) and
        (m_combo_pinyin_input_scheme.ItemIndex = c_wubi_mixed_scheme_item) then
        m_combo_pinyin_input_scheme.ItemIndex := Ord(pis_full_pinyin);
    mark_dirty(Sender);
end;

procedure TncSettingsForm.update_scheme_controls;
var
    idx: Integer;
    shuangpin: Boolean;
begin
    if m_combo_pinyin_input_scheme = nil then Exit;
    idx := m_combo_pinyin_input_scheme.ItemIndex;
    shuangpin := (idx >= Ord(pis_microsoft_shuangpin)) and (idx < c_wubi_mixed_scheme_item);
    if m_chk_wubi_context_order <> nil then
    begin
        m_chk_wubi_context_order.Visible := not shuangpin;
        m_chk_wubi_context_order.Enabled := idx = c_wubi_mixed_scheme_item;
    end;
    if m_chk_shuangpin_full_pinyin <> nil then
        m_chk_shuangpin_full_pinyin.Visible := shuangpin;
    if m_chk_wubi_auto_commit <> nil then
        m_chk_wubi_auto_commit.Enabled := idx = c_wubi_mixed_scheme_item;
end;

procedure TncSettingsForm.mark_dirty(Sender: TObject);
begin
    m_dirty := True;
    update_logging_controls;
    update_punctuation_controls;
    update_scheme_controls;
    update_apply_button;
end;

procedure TncSettingsForm.on_status_widget_transparency_change(Sender: TObject);
begin
    m_label_status_widget_transparency.Caption :=
        IntToStr(m_track_status_widget_transparency.Position) + '%';
    if m_loading_controls then Exit;
    mark_dirty(Sender);
    preview_status_widget;
end;

procedure TncSettingsForm.on_page_change(Sender: TObject);
begin
    if m_btn_reset <> nil then
        m_btn_reset.Enabled := m_page_control.ActivePage <> m_tab_custom_phrases;
    if m_nav <> nil then
        m_nav.Invalidate;
    preview_status_widget;
end;

procedure TncSettingsForm.preview_status_widget;
begin
    if m_loading_controls or (m_track_status_widget_transparency = nil) or
        not Assigned(m_preview_status_widget_proc) then Exit;
    m_preview_status_widget_proc(m_track_status_widget_transparency.Position,
        get_selected_candidate_color_scheme, Visible and (m_page_control.ActivePage = m_tab_appearance));
end;

procedure TncSettingsForm.update_apply_button;
begin
    if m_btn_apply <> nil then
    begin
        m_btn_apply.Enabled := m_dirty;
    end;
end;

procedure TncSettingsForm.update_punctuation_controls;
var
    ascii_enabled: Boolean;
begin
    if (m_chk_decimal_period_after_digit <> nil) and
        (m_combo_punctuation_mode <> nil) then
        m_chk_decimal_period_after_digit.Enabled :=
            m_combo_punctuation_mode.ItemIndex = 0;
    ascii_enabled := (m_combo_punctuation_mode <> nil) and
        (m_combo_punctuation_mode.ItemIndex = 0) and
        (m_chk_full_width_mode <> nil) and (not m_chk_full_width_mode.Checked);
    if m_edit_punctuation_ascii_symbols <> nil then
        m_edit_punctuation_ascii_symbols.Enabled := ascii_enabled;
    if m_btn_punctuation_markdown <> nil then
        m_btn_punctuation_markdown.Enabled := ascii_enabled;
    if m_btn_punctuation_standard <> nil then
        m_btn_punctuation_standard.Enabled := ascii_enabled;
end;

procedure TncSettingsForm.on_punctuation_markdown_click(Sender: TObject);
begin
    m_edit_punctuation_ascii_symbols.Text := c_markdown_punctuation_ascii_symbols;
end;

procedure TncSettingsForm.on_punctuation_standard_click(Sender: TObject);
begin
    m_edit_punctuation_ascii_symbols.Clear;
end;

procedure TncSettingsForm.update_logging_controls;
var
    enabled: Boolean;
begin
    enabled := (m_chk_log_enabled <> nil) and m_chk_log_enabled.Checked;
    if m_combo_log_level <> nil then
    begin
        m_combo_log_level.Enabled := enabled;
    end;
    if m_edit_log_max_size_kb <> nil then
    begin
        m_edit_log_max_size_kb.Enabled := enabled;
    end;
    if m_edit_log_path <> nil then
    begin
        m_edit_log_path.Enabled := enabled;
    end;
    if m_btn_log_path <> nil then
    begin
        m_btn_log_path.Enabled := enabled;
    end;
    if m_btn_open_log_folder <> nil then
    begin
        m_btn_open_log_folder.Enabled := True;
    end;
    if m_btn_log_defaults <> nil then
    begin
        m_btn_log_defaults.Enabled := True;
    end;
end;

procedure TncSettingsForm.update_fuzzy_pinyin_controls;
var
    enabled: Boolean;
    rule: TncFuzzyPinyinRule;
begin
    enabled := (m_chk_fuzzy_pinyin_enabled <> nil) and
        m_chk_fuzzy_pinyin_enabled.Checked;
    for rule := Low(TncFuzzyPinyinRule) to High(TncFuzzyPinyinRule) do
    begin
        if m_chk_fuzzy_pinyin_rules[rule] <> nil then
        begin
            m_chk_fuzzy_pinyin_rules[rule].Enabled := enabled;
        end;
    end;
end;

procedure TncSettingsForm.on_fuzzy_pinyin_enabled_click(Sender: TObject);
begin
    update_fuzzy_pinyin_controls;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.restore_current_page_defaults;
var
    default_engine_config: TncEngineConfig;
    default_log_config: TncLogConfig;
    candidate_font_name: string;
    fuzzy_rule: TncFuzzyPinyinRule;
    restored: Boolean;
begin
    default_engine_config := nc_default_engine_config;
    default_log_config := build_default_log_config_value;
    restored := True;

    if m_page_control.ActivePage = m_tab_general then
    begin
        if default_engine_config.input_mode = im_english then
        begin
            m_combo_input_mode.ItemIndex := 2;
        end
        else if default_engine_config.dictionary_variant = dv_traditional then
        begin
            m_combo_input_mode.ItemIndex := 1;
        end
        else
        begin
            m_combo_input_mode.ItemIndex := 0;
        end;
        m_combo_pinyin_input_scheme.ItemIndex := Ord(default_engine_config.pinyin_input_scheme);
        m_combo_punctuation_mode.ItemIndex := Ord(not default_engine_config.punctuation_full_width);
        m_chk_decimal_period_after_digit.Checked := default_engine_config.decimal_period_after_digit;
        m_edit_punctuation_ascii_symbols.Text := default_engine_config.punctuation_ascii_symbols;
        m_chk_full_width_mode.Checked := default_engine_config.full_width_mode;
        m_chk_auto_english.Checked := default_engine_config.auto_english;
        m_chk_wubi_context_order.Checked := default_engine_config.wubi_context_order;
        m_chk_wubi_auto_commit.Checked := default_engine_config.wubi_auto_commit;
        m_chk_shuangpin_full_pinyin.Checked := default_engine_config.shuangpin_full_pinyin;
        m_chk_emoji_candidates.Checked := default_engine_config.emoji_candidates;
        m_chk_reading_hint.Checked := default_engine_config.candidate_reading_hint;
        m_edit_english_programs.Text := StringReplace(default_engine_config.english_programs, ',', ', ',
            [rfReplaceAll]);
        m_chk_remember_program_mode.Checked := default_engine_config.remember_program_mode;
        update_scheme_controls;
    end
    else if m_page_control.ActivePage = m_tab_appearance then
    begin
        m_chk_show_status_widget.Checked := True;
        m_chk_input_mode_hint.Checked := default_engine_config.input_mode_hint;
        m_track_status_widget_transparency.Position := c_default_status_widget_transparency;
        candidate_font_name := Trim(default_engine_config.candidate_font_name);
        if candidate_font_name = '' then
        begin
            candidate_font_name := c_default_candidate_font_name;
        end;
        m_combo_candidate_font.ItemIndex := m_combo_candidate_font.Items.IndexOf(candidate_font_name);
        if (m_combo_candidate_font.ItemIndex < 0) and (m_combo_candidate_font.Items.Count > 0) then
        begin
            m_combo_candidate_font.ItemIndex := 0;
        end;
        set_candidate_font_size_slider(default_engine_config.candidate_font_size);
        set_candidate_page_size_combo(default_engine_config.candidate_page_size);
        m_combo_candidate_layout.ItemIndex := candidate_layout_index(default_engine_config);
        m_chk_candidate_at_input_start.Checked :=
            default_engine_config.candidate_at_input_start;
        set_candidate_color_scheme_combo(default_engine_config.candidate_color_scheme);
    end
    else if m_page_control.ActivePage = m_tab_fuzzy_pinyin then
    begin
        m_chk_fuzzy_pinyin_enabled.Checked :=
            default_engine_config.fuzzy_pinyin_enabled;
        for fuzzy_rule := Low(TncFuzzyPinyinRule) to
            High(TncFuzzyPinyinRule) do
        begin
            m_chk_fuzzy_pinyin_rules[fuzzy_rule].Checked :=
                fuzzy_rule in default_engine_config.fuzzy_pinyin_rules;
        end;
    end
    else if m_page_control.ActivePage = m_tab_keys then
    begin
        set_one_key_completion_key_combo(
            default_engine_config.one_key_completion_key);
        m_chk_tab_memory.Checked := default_engine_config.tab_memory;
        set_candidate_page_key_scheme_combo(
            default_engine_config.candidate_page_key_scheme);
        set_second_third_candidate_keys_combo(
            default_engine_config.second_third_candidate_keys);
        set_select_character_keys_combo(default_engine_config.select_character_keys);
    end
    else if m_page_control.ActivePage = m_tab_shortcuts then
    begin
        load_shortcut_controls(default_engine_config.shortcuts);
    end
    else if m_page_control.ActivePage = m_tab_custom_phrases then
    begin
        // Manual phrases are user content, not disposable learned preferences.
        Exit;
    end
    else if m_page_control.ActivePage = m_tab_advanced then
    begin
        m_chk_debug_mode.Checked := default_engine_config.debug_mode;
        m_chk_log_enabled.Checked := default_log_config.enabled;
        case default_log_config.level of
            ll_debug:
                m_combo_log_level.ItemIndex := 0;
            ll_warn:
                m_combo_log_level.ItemIndex := 2;
            ll_error:
                m_combo_log_level.ItemIndex := 3;
        else
            m_combo_log_level.ItemIndex := 1;
        end;
        m_edit_log_max_size_kb.Text := IntToStr(default_log_config.max_size_kb);
        m_edit_log_path.Text := default_log_config.log_path;
    end
    else
    begin
        restored := False;
    end;

    if not restored then
    begin
        Exit;
    end;

    m_dirty := True;
    update_logging_controls;
    update_fuzzy_pinyin_controls;
    update_punctuation_controls;
    update_candidate_preview;
    if m_page_control.ActivePage = m_tab_appearance then
        preview_status_widget;
    update_apply_button;
end;

function settings_font_can_render_chinese(const font_name: string): Boolean;
const
    c_chinese_sample = '中文候选你好世界输入法';
    c_missing_glyph = WORD($FFFF);
var
    bitmap: TBitmap;
    glyphs: TArray<WORD>;
    glyph_count: DWORD;
    old_font: HGDIOBJ;
    glyph_index: Integer;
begin
    Result := False;
    if Trim(font_name) = '' then
    begin
        Exit;
    end;
    if Trim(font_name)[1] = '@' then
    begin
        Exit;
    end;

    bitmap := TBitmap.Create;
    try
        bitmap.SetSize(1, 1);
        bitmap.Canvas.Font.Name := font_name;
        bitmap.Canvas.Font.Charset := DEFAULT_CHARSET;
        bitmap.Canvas.Font.Height := -12;

        SetLength(glyphs, Length(c_chinese_sample));
        old_font := SelectObject(bitmap.Canvas.Handle, bitmap.Canvas.Font.Handle);
        try
            glyph_count := GetGlyphIndicesW(bitmap.Canvas.Handle, PWideChar(c_chinese_sample),
                Length(c_chinese_sample), @glyphs[0], GGI_MARK_NONEXISTING_GLYPHS);
            if glyph_count = GDI_ERROR then
            begin
                Exit;
            end;

            for glyph_index := 0 to High(glyphs) do
            begin
                if glyphs[glyph_index] = c_missing_glyph then
                begin
                    Exit;
                end;
            end;

            Result := True;
        finally
            if (old_font <> 0) and (old_font <> HGDIOBJ(GDI_ERROR)) then
            begin
                SelectObject(bitmap.Canvas.Handle, old_font);
            end;
        end;
    finally
        bitmap.Free;
    end;
end;

procedure TncSettingsForm.populate_candidate_font_combo;
var
    font_index: Integer;
    font_name: string;
begin
    if m_combo_candidate_font = nil then
    begin
        Exit;
    end;

    m_combo_candidate_font.Items.BeginUpdate;
    try
        m_combo_candidate_font.Items.Clear;
        m_combo_candidate_font.Sorted := True;
        for font_index := 0 to Screen.Fonts.Count - 1 do
        begin
            font_name := Screen.Fonts[font_index];
            if settings_font_can_render_chinese(font_name) then
            begin
                m_combo_candidate_font.Items.Add(font_name);
            end;
        end;
        if m_combo_candidate_font.Items.IndexOf(c_default_candidate_font_name) < 0 then
        begin
            m_combo_candidate_font.Items.Add(c_default_candidate_font_name);
        end;
    finally
        m_combo_candidate_font.Items.EndUpdate;
    end;
end;

procedure TncSettingsForm.populate_candidate_color_scheme_combo;
var
    color_scheme: Integer;
    theme: TncCandidateColorTheme;
begin
    if m_combo_candidate_color_scheme = nil then
    begin
        Exit;
    end;

    m_combo_candidate_color_scheme.Items.BeginUpdate;
    try
        m_combo_candidate_color_scheme.Items.Clear;
        for color_scheme := c_min_candidate_color_scheme to c_max_candidate_color_scheme do
        begin
            theme := nc_candidate_color_theme(color_scheme);
            if theme.skin_resource = '' then
                m_combo_candidate_color_scheme.Items.AddObject('纯色 · ' + theme.name,
                    TObject(NativeInt(color_scheme)))
            else
                m_combo_candidate_color_scheme.Items.AddObject('皮肤 · ' + theme.name,
                    TObject(NativeInt(color_scheme)));
        end;
    finally
        m_combo_candidate_color_scheme.Items.EndUpdate;
    end;
end;

procedure TncSettingsForm.populate_candidate_page_size_combo;
var
    page_size: Integer;
begin
    if m_combo_candidate_page_size = nil then
    begin
        Exit;
    end;

    m_combo_candidate_page_size.Items.BeginUpdate;
    try
        m_combo_candidate_page_size.Items.Clear;
        for page_size := c_min_candidate_page_size to c_max_candidate_page_size do
        begin
            m_combo_candidate_page_size.Items.Add(
                Format(SCandidatePageSizeItem, [page_size]));
        end;
    finally
        m_combo_candidate_page_size.Items.EndUpdate;
    end;
end;

function TncSettingsForm.get_candidate_font_size_from_slider: Integer;
var
    level_index: Integer;
begin
    Result := c_default_candidate_font_size;
    if m_track_candidate_font_size <> nil then
    begin
        level_index := m_track_candidate_font_size.Position;
        if level_index < Low(c_candidate_font_size_levels) then
        begin
            level_index := Low(c_candidate_font_size_levels);
        end
        else if level_index > High(c_candidate_font_size_levels) then
        begin
            level_index := High(c_candidate_font_size_levels);
        end;
        Result := c_candidate_font_size_levels[level_index];
    end;
end;

procedure TncSettingsForm.set_candidate_font_size_slider(const font_size: Integer);
var
    effective_size: Integer;
    level_index: Integer;
    best_level_index: Integer;
    best_distance: Integer;
    distance: Integer;
begin
    if m_track_candidate_font_size = nil then
    begin
        Exit;
    end;

    effective_size := font_size;
    if effective_size < c_min_candidate_font_size then
    begin
        effective_size := c_min_candidate_font_size;
    end
    else if effective_size > c_max_candidate_font_size then
    begin
        effective_size := c_max_candidate_font_size;
    end;
    best_level_index := Low(c_candidate_font_size_levels);
    best_distance := MaxInt;
    for level_index := Low(c_candidate_font_size_levels) to
        High(c_candidate_font_size_levels) do
    begin
        distance := Abs(c_candidate_font_size_levels[level_index] -
            effective_size);
        if distance < best_distance then
        begin
            best_distance := distance;
            best_level_index := level_index;
        end;
    end;
    m_track_candidate_font_size.Position := best_level_index;
end;

function TncSettingsForm.get_selected_candidate_page_size: Integer;
begin
    Result := c_default_candidate_page_size;
    if (m_combo_candidate_page_size <> nil) and
        (m_combo_candidate_page_size.ItemIndex >= 0) then
    begin
        Result := c_min_candidate_page_size +
            m_combo_candidate_page_size.ItemIndex;
    end;

    if (Result < c_min_candidate_page_size) or
        (Result > c_max_candidate_page_size) then
    begin
        Result := c_default_candidate_page_size;
    end;
end;

procedure TncSettingsForm.set_candidate_page_size_combo(
    const page_size: Integer);
var
    effective_page_size: Integer;
    item_index: Integer;
begin
    if m_combo_candidate_page_size = nil then
    begin
        Exit;
    end;

    effective_page_size := page_size;
    if (effective_page_size < c_min_candidate_page_size) or
        (effective_page_size > c_max_candidate_page_size) then
    begin
        effective_page_size := c_default_candidate_page_size;
    end;
    item_index := effective_page_size - c_min_candidate_page_size;
    if (item_index >= 0) and
        (item_index < m_combo_candidate_page_size.Items.Count) then
    begin
        m_combo_candidate_page_size.ItemIndex := item_index;
    end;
end;

function TncSettingsForm.get_selected_candidate_font_name: string;
begin
    Result := c_default_candidate_font_name;
    if m_combo_candidate_font <> nil then
    begin
        Result := Trim(m_combo_candidate_font.Text);
        if Result = '' then
        begin
            Result := c_default_candidate_font_name;
        end;
    end;
end;

function TncSettingsForm.get_selected_candidate_color_scheme: Integer;
begin
    Result := c_default_candidate_color_scheme;
    if (m_combo_candidate_color_scheme <> nil) and
        (m_combo_candidate_color_scheme.ItemIndex >= 0) then
    begin
        Result := nc_normalize_candidate_color_scheme(m_combo_candidate_color_scheme.ItemIndex +
            c_min_candidate_color_scheme);
    end;
end;

procedure TncSettingsForm.set_candidate_color_scheme_combo(const color_scheme: Integer);
var
    normalized_scheme: Integer;
    item_index: Integer;
begin
    if m_combo_candidate_color_scheme = nil then
    begin
        Exit;
    end;

    normalized_scheme := nc_normalize_candidate_color_scheme(color_scheme);
    item_index := normalized_scheme - c_min_candidate_color_scheme;
    if (item_index >= 0) and (item_index < m_combo_candidate_color_scheme.Items.Count) then
    begin
        m_combo_candidate_color_scheme.ItemIndex := item_index;
    end
    else if m_combo_candidate_color_scheme.Items.Count > 0 then
    begin
        m_combo_candidate_color_scheme.ItemIndex := c_default_candidate_color_scheme -
            c_min_candidate_color_scheme;
    end;
end;

procedure TncSettingsForm.update_candidate_preview;
begin
    if m_candidate_preview <> nil then
    begin
        m_candidate_preview.Invalidate;
    end;
end;

procedure TncSettingsForm.on_candidate_appearance_change(Sender: TObject);
begin
    update_candidate_preview;
    if Sender = m_combo_candidate_color_scheme then
        preview_status_widget;
    mark_dirty(Sender);
end;

procedure TncSettingsForm.on_candidate_preview_paint(Sender: TObject);
const
    c_preview_preedit_text = 'luoxiayu';
    c_preview_candidate_texts: array[0..2] of string = (
        '落霞', '落下', '落');
    c_preview_completion_text = '落霞与孤鹜齐飞';
var
    paint_box: TPaintBox;
    canvas: TCanvas;
    bounds: TRect;
    candidates: TncCandidateList;
    completion: TncOneKeyCompletion;
    item_index: Integer;
    font_size: Integer;
    dpi: Integer;
    stage_padding: Integer;
    stage_radius: Integer;
    window_top: Integer;
    vertical: Boolean;
begin
    if not (Sender is TPaintBox) then
    begin
        Exit;
    end;

    paint_box := TPaintBox(Sender);
    canvas := paint_box.Canvas;
    bounds := paint_box.ClientRect;

    font_size := get_candidate_font_size_from_slider;
    dpi := get_control_scale_dpi(paint_box);
    if dpi <= 0 then
    begin
        dpi := m_scaled_dpi;
    end;
    if dpi <= 0 then
    begin
        dpi := c_nc_base_dpi;
    end;

    if m_candidate_preview_window = nil then
    begin
        m_candidate_preview_window := TncCandidateWindow.create;
    end;

    SetLength(candidates, Length(c_preview_candidate_texts));
    for item_index := Low(c_preview_candidate_texts) to
        High(c_preview_candidate_texts) do
    begin
        candidates[item_index].text := c_preview_candidate_texts[item_index];
        candidates[item_index].source := cs_rule;
        candidates[item_index].display_kind := cdk_default;
    end;

    completion := Default(TncOneKeyCompletion);
    completion.text := c_preview_completion_text;
    completion.source := okcs_base_exact;
    completion.full_pinyin := 'luoxiayuguwuqifei';

    vertical := (m_combo_candidate_layout <> nil) and (m_combo_candidate_layout.ItemIndex = 2);
    m_candidate_preview_window.apply_appearance(
        get_selected_candidate_font_name, font_size,
        get_selected_candidate_color_scheme, vertical);
    // The window stands on a stage of the dialog's background, as it floats
    // over a document, in the middle of the room kept for the largest size.
    stage_padding := MulDiv(14, dpi, c_nc_base_dpi);
    stage_radius := MulDiv(10, dpi, c_nc_base_dpi);
    canvas.Brush.Color := clWhite;
    canvas.FillRect(bounds);
    canvas.Brush.Color := c_ui_back;
    canvas.Pen.Color := c_ui_card_border;
    canvas.RoundRect(bounds.Left, bounds.Top, bounds.Right, bounds.Bottom, stage_radius, stage_radius);

    // A vertical list keeps its own width, as it does over a document.
    if vertical then
        m_candidate_preview_window.prepare_preview(dpi)
    else
        m_candidate_preview_window.prepare_preview(dpi,
            bounds.Right - bounds.Left - (stage_padding * 2));
    m_candidate_preview_window.update_candidates(candidates, 0, 1, 0,
        c_preview_preedit_text, completion,
        get_selected_one_key_completion_key, False);
    window_top := Max(bounds.Top, bounds.Top +
        (bounds.Bottom - bounds.Top - m_candidate_preview_window.Height) div 2);
    m_candidate_preview_window.PaintTo(canvas.Handle, bounds.Left + stage_padding, window_top);
end;

function TncSettingsForm.browse_for_save_file(const title: string; const filter: string; const default_ext: string;
    var path: string): Boolean;
var
    dialog: TSaveDialog;
begin
    dialog := TSaveDialog.Create(Self);
    try
        dialog.Title := title;
        dialog.Filter := filter;
        dialog.DefaultExt := default_ext;
        dialog.Options := [ofPathMustExist, ofEnableSizing, ofOverwritePrompt];
        if Trim(path) <> '' then
        begin
            dialog.FileName := path;
            dialog.InitialDir := ExtractFileDir(path);
        end;
        Result := dialog.Execute;
        if Result then
        begin
            path := dialog.FileName;
        end;
    finally
        dialog.Free;
    end;
end;

procedure TncSettingsForm.assign_path_edit(const edit: TEdit; const path: string);
begin
    if edit = nil then
    begin
        Exit;
    end;
    edit.Text := path;
    mark_dirty(edit);
end;

procedure TncSettingsForm.configure_numeric_edit(const edit: TEdit; const hint: string);
begin
    if edit = nil then
    begin
        Exit;
    end;

    edit.NumbersOnly := True;
    edit.TextHint := hint;
end;

procedure TncSettingsForm.configure_path_edit(const edit: TEdit; const hint: string);
begin
    if edit = nil then
    begin
        Exit;
    end;

    edit.TextHint := hint;
    edit.ParentShowHint := False;
    edit.ShowHint := True;
    edit.Hint := SPathEditHint;
end;

function TncSettingsForm.open_folder_for_path(const path_text: string; const caption: string): Boolean;
var
    resolved_path: string;
    folder_path: string;
begin
    Result := False;
    resolved_path := Trim(path_text);
    if resolved_path = '' then
    begin
        MessageDlg(Format(SPathEmpty, [caption]), mtWarning, [mbOK], 0);
        Exit;
    end;

    if TDirectory.Exists(resolved_path) then
    begin
        folder_path := resolved_path;
    end
    else
    begin
        folder_path := ExtractFileDir(resolved_path);
    end;

    if (folder_path = '') or (not TDirectory.Exists(folder_path)) then
    begin
        MessageDlg(Format(SPathMissing, [caption]), mtWarning, [mbOK], 0);
        Exit;
    end;

    ShellExecute(Handle, 'open', PChar(folder_path), nil, nil, SW_SHOWNORMAL);
    Result := True;
end;

procedure TncSettingsForm.load_from_config;
var
    candidate_font_name: string;
    fuzzy_rule: TncFuzzyPinyinRule;
begin
    if m_combo_input_mode <> nil then
    begin
        if m_engine_config.input_mode = im_english then
        begin
            m_combo_input_mode.ItemIndex := 2;
        end
        else if m_engine_config.dictionary_variant = dv_traditional then
        begin
            m_combo_input_mode.ItemIndex := 1;
        end
        else
        begin
            m_combo_input_mode.ItemIndex := 0;
        end;
    end;

    if m_chk_full_width_mode <> nil then
    begin
        m_chk_full_width_mode.Checked := m_engine_config.full_width_mode;
    end;
    if m_combo_pinyin_input_scheme <> nil then
    begin
        m_combo_pinyin_input_scheme.ItemIndex := Ord(m_engine_config.pinyin_input_scheme);
        if (m_combo_pinyin_input_scheme.ItemIndex < 0) or
            (m_combo_pinyin_input_scheme.ItemIndex >= m_combo_pinyin_input_scheme.Items.Count) then
        begin
            m_combo_pinyin_input_scheme.ItemIndex := Ord(pis_full_pinyin);
        end;
        if m_engine_config.wubi_mixed then
            m_combo_pinyin_input_scheme.ItemIndex := c_wubi_mixed_scheme_item;
    end;
    if m_chk_fuzzy_pinyin_enabled <> nil then
    begin
        m_chk_fuzzy_pinyin_enabled.Checked :=
            m_engine_config.fuzzy_pinyin_enabled;
    end;
    for fuzzy_rule := Low(TncFuzzyPinyinRule) to
        High(TncFuzzyPinyinRule) do
    begin
        if m_chk_fuzzy_pinyin_rules[fuzzy_rule] <> nil then
        begin
            m_chk_fuzzy_pinyin_rules[fuzzy_rule].Checked :=
                fuzzy_rule in m_engine_config.fuzzy_pinyin_rules;
        end;
    end;
    if m_combo_punctuation_mode <> nil then
    begin
        if m_engine_config.punctuation_full_width then
        begin
            m_combo_punctuation_mode.ItemIndex := 0;
        end
        else
        begin
            m_combo_punctuation_mode.ItemIndex := 1;
        end;
    end;
    if m_chk_decimal_period_after_digit <> nil then
        m_chk_decimal_period_after_digit.Checked := m_engine_config.decimal_period_after_digit;
    if m_edit_punctuation_ascii_symbols <> nil then
        m_edit_punctuation_ascii_symbols.Text := m_engine_config.punctuation_ascii_symbols;
    if m_chk_auto_english <> nil then
        m_chk_auto_english.Checked := m_engine_config.auto_english;
    if m_chk_wubi_context_order <> nil then
        m_chk_wubi_context_order.Checked := m_engine_config.wubi_context_order;
    if m_chk_wubi_auto_commit <> nil then
        m_chk_wubi_auto_commit.Checked := m_engine_config.wubi_auto_commit;
    if m_chk_shuangpin_full_pinyin <> nil then
        m_chk_shuangpin_full_pinyin.Checked := m_engine_config.shuangpin_full_pinyin;
    if m_chk_emoji_candidates <> nil then
        m_chk_emoji_candidates.Checked := m_engine_config.emoji_candidates;
    if m_chk_reading_hint <> nil then
        m_chk_reading_hint.Checked := m_engine_config.candidate_reading_hint;
    if m_edit_english_programs <> nil then
        m_edit_english_programs.Text := StringReplace(m_engine_config.english_programs, ',', ', ',
            [rfReplaceAll]);
    if m_chk_remember_program_mode <> nil then
        m_chk_remember_program_mode.Checked := m_engine_config.remember_program_mode;
    update_scheme_controls;
    load_custom_phrase_controls(m_engine_config.custom_phrases);
    if m_chk_show_status_widget <> nil then
    begin
        m_chk_show_status_widget.Checked := m_status_widget_visible;
    end;
    if m_chk_input_mode_hint <> nil then
        m_chk_input_mode_hint.Checked := m_engine_config.input_mode_hint;
    if m_track_status_widget_transparency <> nil then
    begin
        m_loading_controls := True;
        try
            m_track_status_widget_transparency.Position := m_status_widget_transparency;
            m_label_status_widget_transparency.Caption := IntToStr(m_status_widget_transparency) + '%';
        finally
            m_loading_controls := False;
        end;
    end;
    if m_combo_candidate_font <> nil then
    begin
        candidate_font_name := Trim(m_engine_config.candidate_font_name);
        if candidate_font_name = '' then
        begin
            candidate_font_name := c_default_candidate_font_name;
        end;
        m_combo_candidate_font.ItemIndex := m_combo_candidate_font.Items.IndexOf(candidate_font_name);
        if m_combo_candidate_font.ItemIndex < 0 then
        begin
            // Font capability probing is conservative and can reject valid
            // third-party CJK faces. Preserve the configured font so applying
            // an unrelated setting never silently replaces it.
            m_combo_candidate_font.ItemIndex :=
                m_combo_candidate_font.Items.Add(candidate_font_name);
        end;
    end;
    set_candidate_font_size_slider(m_engine_config.candidate_font_size);
    set_candidate_page_size_combo(m_engine_config.candidate_page_size);
    m_combo_candidate_layout.ItemIndex := candidate_layout_index(m_engine_config);
    m_chk_candidate_at_input_start.Checked :=
        m_engine_config.candidate_at_input_start;
    set_candidate_color_scheme_combo(m_engine_config.candidate_color_scheme);
    load_shortcut_controls(m_engine_config.shortcuts);
    set_one_key_completion_key_combo(
        m_engine_config.one_key_completion_key);
    if m_chk_tab_memory <> nil then
        m_chk_tab_memory.Checked := m_engine_config.tab_memory;
    set_candidate_page_key_scheme_combo(
        m_engine_config.candidate_page_key_scheme);
    set_second_third_candidate_keys_combo(
        m_engine_config.second_third_candidate_keys);
    set_select_character_keys_combo(m_engine_config.select_character_keys);
    if m_chk_log_enabled <> nil then
    begin
        m_chk_log_enabled.Checked := m_log_config.enabled;
    end;
    if m_combo_log_level <> nil then
    begin
        case m_log_config.level of
            ll_debug:
                m_combo_log_level.ItemIndex := 0;
            ll_warn:
                m_combo_log_level.ItemIndex := 2;
            ll_error:
                m_combo_log_level.ItemIndex := 3;
        else
            m_combo_log_level.ItemIndex := 1;
        end;
    end;
    if m_edit_log_max_size_kb <> nil then
    begin
        m_edit_log_max_size_kb.Text := IntToStr(m_log_config.max_size_kb);
    end;
    if m_edit_log_path <> nil then
    begin
        m_edit_log_path.Text := m_log_config.log_path;
    end;
    if m_chk_debug_mode <> nil then
    begin
        m_chk_debug_mode.Checked := m_engine_config.debug_mode;
    end;
    m_dirty := False;
    update_logging_controls;
    update_fuzzy_pinyin_controls;
    update_punctuation_controls;
    update_candidate_preview;
    update_apply_button;
end;

function TncSettingsForm.read_integer_setting(const edit: TEdit; const default_value: Integer;
    const min_value: Integer; const max_value: Integer; const setting_name: string; out value: Integer;
    out error_text: string): Boolean;
begin
    value := StrToIntDef(Trim(edit.Text), default_value);
    if value < min_value then
    begin
        error_text := Format(SErrorValueTooSmall, [setting_name, min_value]);
        Result := False;
        Exit;
    end;
    if value > max_value then
    begin
        error_text := Format(SErrorValueTooLarge, [setting_name, max_value]);
        Result := False;
        Exit;
    end;
    Result := True;
end;

function TncSettingsForm.build_config_from_controls(out next_config: TncEngineConfig; out next_log_config: TncLogConfig;
    out next_status_widget_visible: Boolean; out error_text: string): Boolean;
var
    log_max_size_kb: Integer;
    shortcut_config: TncShortcutConfig;
    shortcut_value: TncShortcut;
    shortcut_issue: TncShortcutValidationIssue;
    shortcut_key_name: string;
    action_index: Integer;
    other_index: Integer;
    action: TncShortcutAction;
    other_action: TncShortcutAction;
    fuzzy_rule: TncFuzzyPinyinRule;
    symbol: Char;
begin
    next_config := m_engine_config;
    next_log_config := m_log_config;
    next_status_widget_visible := m_status_widget_visible;
    error_text := '';

    next_config.max_candidates := 9;
    if not read_custom_phrase_controls(next_config.custom_phrases, error_text) then
    begin
        m_page_control.ActivePage := m_tab_custom_phrases;
        m_nav.Invalidate;
        Exit(False);
    end;

    if not read_integer_setting(m_edit_log_max_size_kb, m_log_config.max_size_kb, 64, 1024 * 1024,
        SSettingMaxLogSize, log_max_size_kb, error_text) then
    begin
        Result := False;
        Exit;
    end;
    next_log_config.max_size_kb := log_max_size_kb;

    case m_combo_input_mode.ItemIndex of
        1:
            begin
                next_config.input_mode := im_chinese;
                next_config.dictionary_variant := dv_traditional;
            end;
        2:
            begin
                next_config.input_mode := im_english;
            end;
    else
        begin
            next_config.input_mode := im_chinese;
            next_config.dictionary_variant := dv_simplified;
        end;
    end;

    case m_combo_pinyin_input_scheme.ItemIndex of
        Ord(pis_microsoft_shuangpin):
            next_config.pinyin_input_scheme := pis_microsoft_shuangpin;
        Ord(pis_xiaohe_shuangpin):
            next_config.pinyin_input_scheme := pis_xiaohe_shuangpin;
        Ord(pis_ziranma_shuangpin):
            next_config.pinyin_input_scheme := pis_ziranma_shuangpin;
        Ord(pis_sogou_shuangpin):
            next_config.pinyin_input_scheme := pis_sogou_shuangpin;
        Ord(pis_ziguang_shuangpin):
            next_config.pinyin_input_scheme := pis_ziguang_shuangpin;
        Ord(pis_pinyinjiajia_shuangpin):
            next_config.pinyin_input_scheme := pis_pinyinjiajia_shuangpin;
        Ord(pis_zhinengabc_shuangpin):
            next_config.pinyin_input_scheme := pis_zhinengabc_shuangpin;
    else
        next_config.pinyin_input_scheme := pis_full_pinyin;
    end;
    next_config.wubi_mixed := m_combo_pinyin_input_scheme.ItemIndex = c_wubi_mixed_scheme_item;
    nc_normalize_wubi_mixed_config(next_config);

    next_config.fuzzy_pinyin_enabled :=
        m_chk_fuzzy_pinyin_enabled.Checked;
    next_config.fuzzy_pinyin_rules := [];
    for fuzzy_rule := Low(TncFuzzyPinyinRule) to
        High(TncFuzzyPinyinRule) do
    begin
        if m_chk_fuzzy_pinyin_rules[fuzzy_rule].Checked then
        begin
            Include(next_config.fuzzy_pinyin_rules, fuzzy_rule);
        end;
    end;

    next_config.full_width_mode := m_chk_full_width_mode.Checked;
    next_config.auto_english := m_chk_auto_english.Checked;
    next_config.wubi_context_order := m_chk_wubi_context_order.Checked;
    next_config.wubi_auto_commit := m_chk_wubi_auto_commit.Checked;
    next_config.shuangpin_full_pinyin := m_chk_shuangpin_full_pinyin.Checked;
    next_config.emoji_candidates := m_chk_emoji_candidates.Checked;
    next_config.candidate_reading_hint := m_chk_reading_hint.Checked;
    next_config.english_programs := nc_normalize_program_list(m_edit_english_programs.Text);
    next_config.remember_program_mode := m_chk_remember_program_mode.Checked;
    next_config.tab_memory := m_chk_tab_memory.Checked;
    next_config.input_mode_hint := m_chk_input_mode_hint.Checked;
    next_config.punctuation_full_width := m_combo_punctuation_mode.ItemIndex <> 1;
    next_config.decimal_period_after_digit := m_chk_decimal_period_after_digit.Checked;
    // An inactive edit must not reject Apply or overwrite the saved preference.
    if m_edit_punctuation_ascii_symbols.Enabled then
    begin
        next_config.punctuation_ascii_symbols := nc_normalize_punctuation_ascii_symbols(
            m_edit_punctuation_ascii_symbols.Text);
        for symbol in m_edit_punctuation_ascii_symbols.Text do
            if (symbol > ' ') and (Pos(symbol, next_config.punctuation_ascii_symbols) = 0) then
            begin
                error_text := SPunctuationAsciiInvalid;
                Exit(False);
            end;
    end;
    next_config.enable_segment_candidates := True;
    next_config.segment_head_only_multi_syllable := True;
    next_config.enable_ctrl_space_toggle := False;
    next_config.enable_shift_space_full_width_toggle := True;
    next_config.enable_ctrl_period_punct_toggle := True;
    next_config.candidate_font_name := get_selected_candidate_font_name;
    next_config.candidate_font_size := get_candidate_font_size_from_slider;
    next_config.candidate_page_size := get_selected_candidate_page_size;
    next_config.candidate_expand_on_paging := m_combo_candidate_layout.ItemIndex = 1;
    next_config.candidate_vertical := m_combo_candidate_layout.ItemIndex = 2;
    next_config.candidate_at_input_start :=
        m_chk_candidate_at_input_start.Checked;
    next_config.one_key_completion_key :=
        get_selected_one_key_completion_key;
    next_config.candidate_page_key_scheme :=
        nc_resolve_candidate_page_key_scheme(
        get_selected_candidate_page_key_scheme,
        next_config.one_key_completion_key);
    next_config.second_third_candidate_keys := nc_resolve_second_third_candidate_keys(
        get_selected_second_third_candidate_keys, next_config.candidate_page_key_scheme);
    next_config.select_character_keys := nc_resolve_select_character_keys(
        get_selected_select_character_keys, next_config.candidate_page_key_scheme,
        next_config.second_third_candidate_keys);
    next_config.candidate_color_scheme := get_selected_candidate_color_scheme;
    shortcut_config := nc_default_shortcut_config;
    for action_index := Ord(Low(TncShortcutAction)) to Ord(High(TncShortcutAction)) do
    begin
        action := TncShortcutAction(action_index);
        shortcut_value := shortcut_from_controls(action);
        shortcut_issue := nc_get_shortcut_validation_issue(shortcut_value);
        if (not shortcut_value.disabled) and (shortcut_issue <> svi_none) then
        begin
            case shortcut_issue of
                svi_missing_key:
                    error_text := Format(SShortcutMissingKey, [shortcut_action_caption(action)]);
                svi_invalid_modifier_key:
                    error_text := Format(SShortcutInvalidModifierKey, [shortcut_action_caption(action)]);
                svi_unmodified_regular_key:
                    begin
                        shortcut_key_name := nc_shortcut_key_name(shortcut_value.key_code);
                        if shortcut_key_name = '' then
                        begin
                            shortcut_key_name := '该按键';
                        end;
                        error_text := Format(SShortcutNeedsModifier,
                            [shortcut_action_caption(action), shortcut_key_name]);
                    end;
            else
                error_text := Format(SShortcutInvalid, [shortcut_action_caption(action)]);
            end;
            Result := False;
            Exit;
        end;
        nc_set_shortcut_for_action(shortcut_config, action, shortcut_value);
    end;
    for action_index := Ord(Low(TncShortcutAction)) to Ord(High(TncShortcutAction)) - 1 do
    begin
        action := TncShortcutAction(action_index);
        if nc_shortcut_for_action(shortcut_config, action).disabled then Continue;
        for other_index := action_index + 1 to Ord(High(TncShortcutAction)) do
        begin
            other_action := TncShortcutAction(other_index);
            if nc_shortcut_for_action(shortcut_config, other_action).disabled then Continue;
            if nc_shortcut_equal(nc_shortcut_for_action(shortcut_config, action),
                nc_shortcut_for_action(shortcut_config, other_action)) then
            begin
                error_text := Format(SShortcutConflict, [shortcut_action_caption(action),
                    shortcut_action_caption(other_action),
                    nc_shortcut_to_text(nc_shortcut_for_action(shortcut_config, action))]);
                Result := False;
                Exit;
            end;
        end;
    end;
    next_config.shortcuts := shortcut_config;
    next_status_widget_visible := m_chk_show_status_widget.Checked;
    next_log_config.enabled := m_chk_log_enabled.Checked;
    next_log_config.log_path := normalize_path_override(m_edit_log_path.Text, get_default_log_path);
    case m_combo_log_level.ItemIndex of
        0:
            next_log_config.level := ll_debug;
        2:
            next_log_config.level := ll_warn;
        3:
            next_log_config.level := ll_error;
    else
        next_log_config.level := ll_info;
    end;
    next_config.debug_mode := m_chk_debug_mode.Checked;

    Result := True;
end;

procedure TncSettingsForm.on_browse_log_path(Sender: TObject);
var
    path: string;
begin
    path := Trim(m_edit_log_path.Text);
    if browse_for_save_file(SDialogSelectLogFile, SFilterLogFiles, 'log', path) then
    begin
        assign_path_edit(m_edit_log_path, path);
    end;
end;

procedure TncSettingsForm.on_open_log_folder(Sender: TObject);
var
    path: string;
begin
    path := Trim(m_edit_log_path.Text);
    if path = '' then
    begin
        path := get_default_log_path;
    end;
    open_folder_for_path(path, SCurrentLogFolder);
end;

procedure TncSettingsForm.on_log_defaults_click(Sender: TObject);
var
    default_log_config: TncLogConfig;
begin
    default_log_config := build_default_log_config_value;
    if m_chk_log_enabled <> nil then
    begin
        m_chk_log_enabled.Checked := default_log_config.enabled;
    end;
    if m_combo_log_level <> nil then
    begin
        case default_log_config.level of
            ll_debug:
                m_combo_log_level.ItemIndex := 0;
            ll_warn:
                m_combo_log_level.ItemIndex := 2;
            ll_error:
                m_combo_log_level.ItemIndex := 3;
        else
            m_combo_log_level.ItemIndex := 1;
        end;
    end;
    if m_edit_log_max_size_kb <> nil then
    begin
        m_edit_log_max_size_kb.Text := IntToStr(default_log_config.max_size_kb);
    end;
    assign_path_edit(m_edit_log_path, default_log_config.log_path);
end;

procedure TncSettingsForm.on_open_config_folder(Sender: TObject);
var
    folder_path: string;
begin
    folder_path := ExtractFileDir(get_default_config_path);
    if (folder_path = '') or (not TDirectory.Exists(folder_path)) then
    begin
        MessageDlg(SConfigFolderMissing, mtWarning, [mbOK], 0);
        Exit;
    end;
    ShellExecute(Handle, 'open', PChar(folder_path), nil, nil, SW_SHOWNORMAL);
end;

procedure TncSettingsForm.on_open_config_file(Sender: TObject);
var
    config_path: string;
begin
    config_path := get_default_config_path;
    if (config_path = '') or (not FileExists(config_path)) then
    begin
        MessageDlg(SConfigFileMissing, mtWarning, [mbOK], 0);
        Exit;
    end;
    ShellExecute(Handle, 'open', PChar(config_path), nil, nil, SW_SHOWNORMAL);
end;

procedure TncSettingsForm.on_website_link_click(Sender: TObject);
begin
    ShellExecute(Handle, 'open', PChar(c_official_website_url), nil, nil, SW_SHOWNORMAL);
end;

procedure TncSettingsForm.on_reset_click(Sender: TObject);
var
    active_page_caption: string;
begin
    if (m_page_control = nil) or (m_page_control.ActivePage = nil) then
    begin
        Exit;
    end;

    active_page_caption := m_page_control.ActivePage.Caption;
    if Application.MessageBox(PChar(Format(SConfirmRestoreDefaults, [active_page_caption])),
        PChar(SSettingsTitle),
        MB_YESNO or MB_ICONQUESTION) = IDYES then
    begin
        restore_current_page_defaults;
    end;
end;

function TncSettingsForm.try_apply_changes(out error_text: string): Boolean;
var
    next_config: TncEngineConfig;
    next_log_config: TncLogConfig;
    next_status_widget_visible: Boolean;
begin
    if not build_config_from_controls(next_config, next_log_config, next_status_widget_visible, error_text) then
        Exit(False);

    m_engine_config := next_config;
    m_log_config := next_log_config;
    m_status_widget_visible := next_status_widget_visible;
    m_status_widget_transparency := m_track_status_widget_transparency.Position;
    if Assigned(m_apply_proc) then
    begin
        m_apply_proc(m_engine_config, m_log_config, m_status_widget_visible, m_status_widget_transparency);
    end;
    m_edit_punctuation_ascii_symbols.Text := m_engine_config.punctuation_ascii_symbols;
    load_custom_phrase_controls(m_engine_config.custom_phrases);
    m_dirty := False;
    m_applied := True;
    update_apply_button;
    Result := True;
end;

procedure TncSettingsForm.apply_changes;
var error_text: string;
begin
    if not try_apply_changes(error_text) then
        Application.MessageBox(PChar(error_text), PChar(SSettingsTitle),
            MB_OK or MB_ICONWARNING);
end;

procedure TncSettingsForm.on_apply_click(Sender: TObject);
begin
    apply_changes;
end;

procedure TncSettingsForm.on_ok_click(Sender: TObject);
begin
    if m_dirty then
    begin
        apply_changes;
        if m_dirty then
        begin
            Exit;
        end;
    end;
    ModalResult := mrOk;
end;

procedure TncSettingsForm.on_cancel_click(Sender: TObject);
begin
    ModalResult := mrCancel;
end;

end.
