unit nc_tsf_langbar;

// The language bar interfaces of ctfutb.h, which Winapi.MsCTF leaves out, and
// the input mode button of the taskbar's input indicator (issue #40). From
// Windows 8 on, the indicator shows an input method's mode through an item
// whose guidItem is GUID_LBI_INPUTMODE, in place of the profile icon. The
// button shows zhong or ying as the label beside the caret writes them
// (mode_icons\: Microsoft YaHei UI at the label's size, rendered with the
// font's hints): the marks' navy on a light taskbar and their tile's pale
// blue on a dark one, at the size of the taskbar's DPI (16 px at 100
// percent). A left click switches the mode as the configured shortcut does.

interface

uses
    Winapi.Windows,
    Winapi.Messages,
    Winapi.Msctf,
    nc_types;

const
    GUID_LBI_INPUTMODE: TGUID = '{2C77A81E-41CC-4178-A3A7-5F8A987568E6}';

    TF_LBI_ICON = $00000001;
    TF_LBI_TEXT = $00000002;
    TF_LBI_TOOLTIP = $00000004;
    TF_LBI_STYLE_SHOWNINTRAY = $00000002;
    TF_LBI_STYLE_BTN_BUTTON = $00010000;
    TF_LBI_CLK_RIGHT = 1;
    TF_LBI_CLK_LEFT = 2;
    TF_LBI_DESC_MAXLEN = 32;

type
    TF_LANGBARITEMINFO = record
        clsidService: TGUID;
        guidItem: TGUID;
        dwStyle: DWORD;
        ulSort: ULONG;
        szDescription: array [0 .. TF_LBI_DESC_MAXLEN - 1] of WideChar;
    end;

    ITfLangBarItem = interface(IUnknown)
        ['{73540D69-EDEB-4EE9-96C9-23AA30B25916}']
        function GetInfo(out pInfo: TF_LANGBARITEMINFO): HResult; stdcall;
        function GetStatus(out pdwStatus: DWORD): HResult; stdcall;
        function Show(fShow: BOOL): HResult; stdcall;
        function GetTooltipString(out pbstrToolTip: WideString): HResult; stdcall;
    end;

    ITfLangBarItemButton = interface(ITfLangBarItem)
        ['{28C7F1D0-DE25-11D2-AFDD-00105A2799B5}']
        // click is TfLBIClick; pt is a POINT passed by value.
        function OnClick(click: DWORD; pt: TPoint; prcArea: PRect): HResult; stdcall;
        function InitMenu(const pMenu: IUnknown): HResult; stdcall;
        function OnMenuSelect(wID: UINT): HResult; stdcall;
        function GetIcon(out phIcon: HICON): HResult; stdcall;
        function GetText(out pbstrText: WideString): HResult; stdcall;
    end;

    ITfLangBarItemSink = interface(IUnknown)
        ['{57DBE1A0-DE25-11D2-AFDD-00105A2799B5}']
        function OnUpdate(dwFlags: DWORD): HResult; stdcall;
    end;

    IEnumTfLangBarItems = interface(IUnknown)
        ['{583F34D0-DE25-11D2-AFDD-00105A2799B5}']
        function Clone(out ppEnum: IEnumTfLangBarItems): HResult; stdcall;
        function Next(ulCount: ULONG; out ppItem: ITfLangBarItem; pcFetched: PULONG): HResult; stdcall;
        function Reset: HResult; stdcall;
        function Skip(ulCount: ULONG): HResult; stdcall;
    end;

    // The first four methods of the vtable; the item sinks that follow them
    // are not used.
    ITfLangBarItemMgr = interface(IUnknown)
        ['{BA468C55-9956-4FB1-A59D-52A7DD7CC6AA}']
        function EnumItems(out ppEnum: IEnumTfLangBarItems): HResult; stdcall;
        function GetItem(const rguid: TGUID; out ppItem: ITfLangBarItem): HResult; stdcall;
        function AddItem(const punk: ITfLangBarItem): HResult; stdcall;
        function RemoveItem(const punk: ITfLangBarItem): HResult; stdcall;
    end;

    ITfSystemDeviceTypeLangBarItem = interface(IUnknown)
        ['{45672EB9-9059-46A2-838D-4530355F6A77}']
        function SetIconMode(dwFlags: DWORD): HResult; stdcall;
        function GetIconMode(out pdwFlags: DWORD): HResult; stdcall;
    end;

    ITfSystemLangBarItem = interface(IUnknown)
        ['{1E13E9EC-6B33-4D4A-B5EB-8A92F029F356}']
        function SetIcon(hIcon: HICON): HResult; stdcall;
        function SetTooltipString(pchToolTip: PWideChar; cch: ULONG): HResult; stdcall;
    end;

    ITfSystemLangBarItemText = interface(IUnknown)
        ['{5C4CE0E5-BA49-4B52-AC6B-3B397B4F701F}']
        function SetItemText(pch: PWideChar; cch: ULONG): HResult; stdcall;
        function GetItemText(out pbstrText: WideString): HResult; stdcall;
    end;

    TncModeButtonClick = procedure of object;
    TncModeButtonLog = procedure(const debug: Boolean; const text: string) of object;

    // The owner keeps an interface reference beside the object reference and
    // calls remove on the thread that created the button before letting go.
    TncInputModeButton = class(TInterfacedObject, ITfLangBarItem, ITfLangBarItemButton, ITfSource)
    private
        m_clsid: TGUID;
        m_mode: TncInputMode;
        m_sink: ITfLangBarItemSink;
        m_item_mgr: ITfLangBarItemMgr;
        m_window: HWND;
        m_window_thread: DWORD;
        m_on_click: TncModeButtonClick;
        m_on_log: TncModeButtonLog;
        m_shown: Boolean;
        m_shown_light: Boolean;
        m_shown_size: Integer;
        procedure log(const debug: Boolean; const text: string);
        procedure notify(const flags: DWORD);
        procedure window_proc(var message: TMessage);
        procedure release_window;
    public
        constructor Create(const clsid: TGUID; const mode: TncInputMode;
            const on_click: TncModeButtonClick; const on_log: TncModeButtonLog);
        destructor Destroy; override;
        function add_to(const thread_mgr: ITfThreadMgr): HResult;
        procedure remove;
        procedure set_mode(const mode: TncInputMode);
        property mode: TncInputMode read m_mode;

        function GetInfo(out pInfo: TF_LANGBARITEMINFO): HResult; stdcall;
        function GetStatus(out pdwStatus: DWORD): HResult; stdcall;
        function Show(fShow: BOOL): HResult; stdcall;
        function GetTooltipString(out pbstrToolTip: WideString): HResult; stdcall;

        function OnClick(click: DWORD; pt: TPoint; prcArea: PRect): HResult; stdcall;
        function InitMenu(const pMenu: IUnknown): HResult; stdcall;
        function OnMenuSelect(wID: UINT): HResult; stdcall;
        function GetIcon(out phIcon: HICON): HResult; stdcall;
        function GetText(out pbstrText: WideString): HResult; stdcall;

        function AdviseSink(var riid: TGUID; const punk: IUnknown; out pdwCookie: LongWord): HResult; stdcall;
        function UnadviseSink(dwCookie: LongWord): HResult; stdcall;
    end;

function TF_CreateLangBarItemMgr(out pplbim: ITfLangBarItemMgr): HRESULT; stdcall;
    external 'msctf.dll' name 'TF_CreateLangBarItemMgr';

function nc_mode_icon_resource_name(const mode: TncInputMode; const light_taskbar: Boolean): string;
// system_uses_light_theme: SystemUsesLightTheme, or -1 where Windows has none.
function nc_mode_icon_light_taskbar(const system_uses_light_theme: Integer;
    const high_contrast: Boolean; const system_background: COLORREF): Boolean;
function nc_mode_icon_size_for_dpi(const dpi: UINT): Integer;
function nc_read_mode_icon_light_taskbar: Boolean;
function nc_read_mode_icon_size: Integer;

implementation

uses
    System.SysUtils,
    System.Math,
    System.Classes;

const
    c_sink_cookie = $4E434D42;
    c_connect_e_noconnection = HRESULT($80040200);
    c_connect_e_adviselimit = HRESULT($80040201);
    c_connect_e_cannotconnect = HRESULT($80040202);
    // zhong / ying
    c_text_chinese = #$4E2D;
    c_text_english = #$82F1;
    // "yanquan input mode"
    c_description = #$8A00#$6CC9#$8F93#$5165#$6A21#$5F0F;
    // "Chinese mode, click to switch to English" and the other way round
    c_tooltip_chinese = #$4E2D#$6587#$6A21#$5F0F#$FF0C#$5355#$51FB#$5207#$6362#$5230#$82F1#$6587;
    c_tooltip_english = #$82F1#$6587#$6A21#$5F0F#$FF0C#$5355#$51FB#$5207#$6362#$5230#$4E2D#$6587;

function nc_mode_icon_resource_name(const mode: TncInputMode; const light_taskbar: Boolean): string;
begin
    if mode = im_english then
        Result := 'NC_MODE_EN_'
    else
        Result := 'NC_MODE_ZH_';
    if light_taskbar then
        Result := Result + 'LIGHT'
    else
        Result := Result + 'DARK';
end;

function nc_mode_icon_light_taskbar(const system_uses_light_theme: Integer;
    const high_contrast: Boolean; const system_background: COLORREF): Boolean;
begin
    if (not high_contrast) and (system_uses_light_theme in [0, 1]) then
        Exit(system_uses_light_theme = 1);
    // Contrast themes override the ordinary light/dark preference, as for the
    // tray icon (nc_tray_icon_needs_backplate).
    Result := (299 * GetRValue(system_background) + 587 * GetGValue(system_background) +
        114 * GetBValue(system_background)) >= 128000;
end;

function nc_mode_icon_size_for_dpi(const dpi: UINT): Integer;
begin
    if dpi = 0 then
        Result := 16
    else
        Result := MulDiv(16, Integer(dpi), 96);
    Result := EnsureRange(Result, 16, 256);
end;

function nc_read_mode_icon_light_taskbar: Boolean;
const
    c_personalize_key = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize';
var
    key: HKEY;
    value, value_type, value_size: DWORD;
    light_theme: Integer;
    contrast: THighContrast;
    high_contrast: Boolean;
begin
    light_theme := -1;
    if RegOpenKeyEx(HKEY_CURRENT_USER, c_personalize_key, 0, KEY_QUERY_VALUE, key) = ERROR_SUCCESS then
    begin
        try
            value_size := SizeOf(value);
            if (RegQueryValueEx(key, 'SystemUsesLightTheme', nil, @value_type,
                @value, @value_size) = ERROR_SUCCESS) and (value_type = REG_DWORD) and
                (value_size = SizeOf(value)) and (value <= 1) then
                light_theme := Integer(value);
        finally
            RegCloseKey(key);
        end;
    end;
    FillChar(contrast, SizeOf(contrast), 0);
    contrast.cbSize := SizeOf(contrast);
    high_contrast := SystemParametersInfo(SPI_GETHIGHCONTRAST, SizeOf(contrast), @contrast, 0) and
        ((contrast.dwFlags and HCF_HIGHCONTRASTON) <> 0);
    Result := nc_mode_icon_light_taskbar(light_theme, high_contrast, GetSysColor(COLOR_BTNFACE));
end;

function nc_read_mode_icon_size: Integer;
type
    TncGetDpiForWindow = function(window: HWND): UINT; stdcall;
var
    get_dpi: TncGetDpiForWindow;
    taskbar: HWND;
    dpi: UINT;
begin
    // The taskbar draws the icon at its own DPI, whatever this process's DPI
    // awareness: ask for the DPI of its window.
    Result := GetSystemMetrics(SM_CXSMICON);
    @get_dpi := GetProcAddress(GetModuleHandle(user32), 'GetDpiForWindow');
    taskbar := FindWindow('Shell_TrayWnd', nil);
    if Assigned(get_dpi) and (taskbar <> 0) then
    begin
        dpi := get_dpi(taskbar);
        if dpi > 0 then
            Result := nc_mode_icon_size_for_dpi(dpi);
    end;
    Result := EnsureRange(Result, 16, 256);
end;

constructor TncInputModeButton.Create(const clsid: TGUID; const mode: TncInputMode;
    const on_click: TncModeButtonClick; const on_log: TncModeButtonLog);
begin
    inherited Create;
    m_clsid := clsid;
    m_mode := mode;
    m_on_click := on_click;
    m_on_log := on_log;
    try
        // A top-level window of this thread hears the taskbar's theme and
        // scale change (WM_SETTINGCHANGE "ImmersiveColorSet", WM_DPICHANGED).
        m_window := AllocateHWnd(window_proc);
        m_window_thread := GetCurrentThreadId;
    except
        m_window := 0;
    end;
end;

destructor TncInputModeButton.Destroy;
begin
    release_window;
    inherited Destroy;
end;

procedure TncInputModeButton.release_window;
var
    instance: Pointer;
begin
    if m_window = 0 then
        Exit;
    // DestroyWindow works only on the window's own thread, where remove runs.
    // Released elsewhere, the window stays to its thread without this object
    // behind it.
    if GetCurrentThreadId = m_window_thread then
        DeallocateHWnd(m_window)
    else
    begin
        instance := Pointer(GetWindowLongPtr(m_window, GWLP_WNDPROC));
        SetWindowLongPtr(m_window, GWLP_WNDPROC, LONG_PTR(@DefWindowProc));
        if instance <> nil then
            FreeObjectInstance(instance);
    end;
    m_window := 0;
end;

procedure TncInputModeButton.log(const debug: Boolean; const text: string);
begin
    if Assigned(m_on_log) then
    begin
        try
            m_on_log(debug, text);
        except
        end;
    end;
end;

procedure TncInputModeButton.notify(const flags: DWORD);
var
    sink: ITfLangBarItemSink;
begin
    sink := m_sink;
    if sink = nil then
        Exit;
    try
        sink.OnUpdate(flags);
    except
    end;
end;

procedure TncInputModeButton.window_proc(var message: TMessage);
var
    light: Boolean;
    size: Integer;
begin
    case message.Msg of
        WM_SETTINGCHANGE, WM_THEMECHANGED, WM_SYSCOLORCHANGE, WM_DISPLAYCHANGE, WM_DPICHANGED:
            begin
                try
                    if m_shown then
                    begin
                        light := nc_read_mode_icon_light_taskbar;
                        size := nc_read_mode_icon_size;
                        if (light <> m_shown_light) or (size <> m_shown_size) then
                        begin
                            log(False, Format('Mode button taskbar changed light=%d->%d size=%d->%d',
                                [Ord(m_shown_light), Ord(light), m_shown_size, size]));
                            m_shown_light := light;
                            m_shown_size := size;
                            notify(TF_LBI_ICON);
                        end;
                    end;
                except
                end;
            end;
    end;
    message.Result := DefWindowProc(m_window, message.Msg, message.WParam, message.LParam);
end;

function TncInputModeButton.add_to(const thread_mgr: ITfThreadMgr): HResult;
var
    item_mgr: ITfLangBarItemMgr;
begin
    Result := E_NOINTERFACE;
    if (thread_mgr = nil) or (not Supports(thread_mgr, ITfLangBarItemMgr, item_mgr)) then
        Exit;
    Result := item_mgr.AddItem(Self as ITfLangBarItem);
    if Succeeded(Result) then
        m_item_mgr := item_mgr;
end;

procedure TncInputModeButton.remove;
var
    item_mgr: ITfLangBarItemMgr;
begin
    m_on_click := nil;
    item_mgr := m_item_mgr;
    m_item_mgr := nil;
    if item_mgr <> nil then
    begin
        try
            item_mgr.RemoveItem(Self as ITfLangBarItem);
        except
        end;
    end;
    m_sink := nil;
    m_on_log := nil;
    release_window;
end;

procedure TncInputModeButton.set_mode(const mode: TncInputMode);
begin
    if mode = m_mode then
        Exit;
    m_mode := mode;
    notify(TF_LBI_ICON or TF_LBI_TEXT or TF_LBI_TOOLTIP);
end;

function TncInputModeButton.GetInfo(out pInfo: TF_LANGBARITEMINFO): HResult;
begin
    FillChar(pInfo, SizeOf(pInfo), 0);
    pInfo.clsidService := m_clsid;
    pInfo.guidItem := GUID_LBI_INPUTMODE;
    pInfo.dwStyle := TF_LBI_STYLE_BTN_BUTTON or TF_LBI_STYLE_SHOWNINTRAY;
    pInfo.ulSort := 0;
    StrPLCopy(@pInfo.szDescription[0], c_description, TF_LBI_DESC_MAXLEN - 1);
    Result := S_OK;
end;

function TncInputModeButton.GetStatus(out pdwStatus: DWORD): HResult;
begin
    pdwStatus := 0;
    Result := S_OK;
end;

function TncInputModeButton.Show(fShow: BOOL): HResult;
begin
    Result := E_NOTIMPL;
end;

function TncInputModeButton.GetTooltipString(out pbstrToolTip: WideString): HResult;
begin
    if m_mode = im_english then
        pbstrToolTip := c_tooltip_english
    else
        pbstrToolTip := c_tooltip_chinese;
    Result := S_OK;
end;

function TncInputModeButton.OnClick(click: DWORD; pt: TPoint; prcArea: PRect): HResult;
var
    on_click: TncModeButtonClick;
begin
    Result := S_OK;
    try
        log(False, Format('Mode button click=%d mode=%d', [click, Ord(m_mode)]));
        on_click := m_on_click;
        if (click = TF_LBI_CLK_LEFT) and Assigned(on_click) then
            on_click();
    except
        Result := E_FAIL;
    end;
end;

function TncInputModeButton.InitMenu(const pMenu: IUnknown): HResult;
begin
    Result := E_NOTIMPL;
end;

function TncInputModeButton.OnMenuSelect(wID: UINT): HResult;
begin
    Result := E_NOTIMPL;
end;

function TncInputModeButton.GetIcon(out phIcon: HICON): HResult;
var
    light: Boolean;
    size: Integer;
    name: string;
begin
    phIcon := 0;
    Result := E_FAIL;
    try
        light := nc_read_mode_icon_light_taskbar;
        size := nc_read_mode_icon_size;
        name := nc_mode_icon_resource_name(m_mode, light);
        // A new icon each time: the caller destroys it.
        phIcon := HICON(LoadImage(HInstance, PChar(name), IMAGE_ICON, size, size, LR_DEFAULTCOLOR));
        m_shown := True;
        m_shown_light := light;
        m_shown_size := size;
        if phIcon <> 0 then
            Result := S_OK;
        log(True, Format('Mode button icon mode=%d light=%d size=%d loaded=%d',
            [Ord(m_mode), Ord(light), size, Ord(phIcon <> 0)]));
    except
        phIcon := 0;
        Result := E_FAIL;
    end;
end;

function TncInputModeButton.GetText(out pbstrText: WideString): HResult;
begin
    if m_mode = im_english then
        pbstrText := c_text_english
    else
        pbstrText := c_text_chinese;
    Result := S_OK;
end;

function TncInputModeButton.AdviseSink(var riid: TGUID; const punk: IUnknown;
    out pdwCookie: LongWord): HResult;
var
    sink: ITfLangBarItemSink;
begin
    pdwCookie := 0;
    if not IsEqualGUID(riid, ITfLangBarItemSink) then
        Exit(c_connect_e_cannotconnect);
    if m_sink <> nil then
        Exit(c_connect_e_adviselimit);
    if (punk = nil) or (not Supports(punk, ITfLangBarItemSink, sink)) then
        Exit(E_NOINTERFACE);
    m_sink := sink;
    pdwCookie := c_sink_cookie;
    Result := S_OK;
end;

function TncInputModeButton.UnadviseSink(dwCookie: LongWord): HResult;
begin
    if (dwCookie <> c_sink_cookie) or (m_sink = nil) then
        Exit(c_connect_e_noconnection);
    m_sink := nil;
    Result := S_OK;
end;

end.
