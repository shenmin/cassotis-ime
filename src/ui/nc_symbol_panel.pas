unit nc_symbol_panel;

interface

uses
    System.Classes, System.Types, System.SysUtils, System.Math,
    Winapi.Windows, Winapi.Messages, Winapi.GDIPOBJ, Winapi.GDIPAPI,
    Vcl.Forms, Vcl.Graphics, Vcl.Controls, Vcl.ExtCtrls,
    nc_types, nc_candidate_theme;

const
    c_symbol_columns = 8;
    c_symbol_rows = 6;
    c_symbol_cells = c_symbol_columns * c_symbol_rows;
    WM_SYMBOL_KEY = WM_APP + $371;

type
    TncSymbolGroup = (sg_recent, sg_special, sg_number, sg_math, sg_arrow,
        sg_unit, sg_mark, sg_greek, sg_pinyin, sg_line);
    TncSymbolPick = function(const text: string): Boolean of object;

    TncSymbolPanel = class(TForm)
    private
        m_target, m_focus: HWND;
        m_watch: TTimer;
        m_key_hook: HHOOK;
        m_key_epoch: LPARAM;
        m_held: set of Byte;
        m_yield_keys: Boolean;
        m_esc_registered: Boolean;
        m_theme: TncCandidateColorTheme;
        m_skin: TGPBitmap;
        m_dpi: Integer;
        m_traditional: Boolean;
        m_titles, m_commands: array[TncSymbolGroup] of string;
        m_symbols: array[TncSymbolGroup] of TArray<string>;
        m_recent: TArray<string>;
        m_group: TncSymbolGroup;
        m_hot, m_pressed, m_selected: Integer;
        m_pointer: TPoint;
        m_failed: Boolean;
        m_on_pick: TncSymbolPick;
        function px(const value: Integer): Integer;
        function bounds_of(const item: Integer): TRect;
        function item_at(const pt: TPoint): Integer;
        function focused_control: HWND;
        procedure track(const item: Integer);
        procedure select_group(const group: TncSymbolGroup);
        procedure pick_selected;
        procedure remember(const text: string);
        procedure build_groups;
        procedure check_target(Sender: TObject);
        procedure WMSymbolKey(var msg: TMessage); message WM_SYMBOL_KEY;
        procedure WMHotKey(var msg: TMessage); message WM_HOTKEY;
        procedure WMMouseActivate(var msg: TMessage); message WM_MOUSEACTIVATE;
        procedure CMMouseLeave(var msg: TMessage); message CM_MOUSELEAVE;
    protected
        class function target_matches(const target, focus, foreground, current_focus: HWND): Boolean; static;
        // modified: Ctrl, Alt or a Windows key held; shifted: Shift held.
        function queue_key(const key: DWORD; const down, modified: Boolean;
            const shifted: Boolean = False): Boolean;
        procedure draw(const surface: TCanvas);
        procedure CreateParams(var Params: TCreateParams); override;
        procedure Paint; override;
        procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
        procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
        procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    public
        constructor Create(AOwner: TComponent); override;
        destructor Destroy; override;
        procedure configure(const scheme, dpi: Integer; const traditional: Boolean);
        procedure open_at(const target: HWND; const anchor: TPoint;
            const scheme: Integer; const traditional: Boolean);
        procedure dismiss;
        function target_is_current: Boolean; virtual;
        function send_literal(const text: string): Boolean;
        property on_pick: TncSymbolPick read m_on_pick write m_on_pick;
    end;

implementation

uses
    nc_candidate_window, nc_quick_input;

const
    c_width = 536;
    c_height = 412;
    c_head = 56;
    c_body = 64;
    c_foot = 372;
    c_nav = 132;
    c_none = -1;
    c_close = -2;
    c_first_cell = Ord(High(TncSymbolGroup)) + 1;
    c_esc_id = 130;

threadvar
    active_panel: TncSymbolPanel;

constructor TncSymbolPanel.Create(AOwner: TComponent);
begin
    inherited CreateNew(AOwner);
    BorderStyle := bsNone;
    DefaultMonitor := dmDesktop;
    Position := poDesigned;
    Scaled := False;
    DoubleBuffered := True;
    ControlStyle := ControlStyle - [csDoubleClicks];
    m_watch := TTimer.Create(Self);
    m_watch.Enabled := False;
    m_watch.Interval := 35;
    m_watch.OnTimer := check_target;
    m_group := sg_special;
    m_hot := c_none;
    m_pressed := c_none;
    m_selected := c_none;
end;

destructor TncSymbolPanel.Destroy;
begin
    dismiss;
    m_skin.Free;
    inherited;
end;

procedure TncSymbolPanel.CreateParams(var Params: TCreateParams);
begin
    inherited;
    Params.ExStyle := (Params.ExStyle or WS_EX_NOACTIVATE or WS_EX_TOOLWINDOW)
        and not WS_EX_APPWINDOW;
    Params.WindowClass.style := Params.WindowClass.style or CS_DROPSHADOW;
end;

procedure TncSymbolPanel.WMMouseActivate(var msg: TMessage);
begin
    msg.Result := MA_NOACTIVATE;
end;

procedure TncSymbolPanel.build_groups;
var
    menu, items: TncCandidateList;
    g: TncSymbolGroup;
    i: Integer;

    procedure append(const group: TncSymbolGroup; const extra: string);
    var ch: Char;
    begin
        for ch in extra do
            m_symbols[group] := m_symbols[group] + [string(ch)];
    end;

begin
    // Reuse the menu's labels, command keys, order and multi-character items.
    menu := nc_quick_input_candidates('u', m_traditional, Now);
    for g := sg_special to High(TncSymbolGroup) do m_symbols[g] := nil;
    for g := sg_special to sg_mark do
    begin
        i := Ord(g) - Ord(sg_special);
        m_titles[g] := menu[i].comment;
        m_commands[g] := menu[i].text;
        items := nc_quick_input_candidates(m_commands[g], m_traditional, Now);
        for i := 0 to High(items) do
            m_symbols[g] := m_symbols[g] + [items[i].text];
    end;
    append(sg_special, '♥♡♠♣♦♩♪♫♬☀☁☂☏☎☑☒✦✧✿');
    append(sg_number, 'ⅪⅫ');
    append(sg_math, '∝∽≌≮≯⊃⊇∮∟⊿∧∨∓¹');
    append(sg_arrow, '↤↦↥↧↰↱↲↳↴↵↶↷↺↻⇄⇆⇅⇵⇋⇌⇠⇢⇡⇣⇦⇨⇧⇩➔➜➝');
    m_symbols[sg_unit] := m_symbols[sg_unit] + ['¥','₩','₽','₹','₫','฿','₱','₿',
        'mm','cm','km','m²','m³','mg','kg','mL/h','Hz','kHz','MHz','V','mA',
        'W','kW','Pa','MPa','mol','dB'];
    append(sg_mark, '～﹏‥‧•‖‵′″〃〆〖〗﹙﹚﹝﹞﹛﹜／');
    append(sg_greek, 'αβγδεζηθικλμνξοπρστυφχψωΑΒΓΔΕΖΗΘΙΚΛΜΝΞΟΠΡΣΤΥΦΧΨΩ');
    append(sg_pinyin, 'āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜüêńňǹḿɑɡ');
    append(sg_line, '─│┌┐└┘├┤┬┴┼━┃┏┓┗┛┣┫┳┻╋═║╔╗╚╝╠╣╦╩╬╭╮╰╯╱╲╳┄┅┆┇░▒▓█');
    m_titles[sg_recent] := '最近使用';
    m_titles[sg_greek] := '希腊字母';
    m_titles[sg_pinyin] := '拼音音标';
    m_titles[sg_line] := '制表符号';
    if m_traditional then
    begin
        m_titles[sg_greek] := '希臘字母';
        m_titles[sg_pinyin] := '拼音音標';
        m_titles[sg_line] := '製表符號';
    end;
end;

procedure TncSymbolPanel.remember(const text: string);
var
    i: Integer;
begin
    for i := 0 to High(m_recent) do
        if m_recent[i] = text then
        begin
            Delete(m_recent, i, 1);
            Break;
        end;
    m_recent := [text] + m_recent;
    if Length(m_recent) > c_symbol_cells then SetLength(m_recent, c_symbol_cells);
end;

procedure TncSymbolPanel.select_group(const group: TncSymbolGroup);
begin
    m_group := group;
    // Do not move a target under the pointer or selection while inserting repeatedly.
    if group = sg_recent then m_symbols[sg_recent] := Copy(m_recent);
    m_selected := c_none; // Stay in the category list until the user enters the grid.
    m_failed := False;
    Invalidate;
end;

procedure TncSymbolPanel.pick_selected;
var
    value: string;
begin
    if m_selected < c_first_cell then Exit;
    value := m_symbols[m_group][m_selected - c_first_cell];
    m_failed := not Assigned(m_on_pick) or not m_on_pick(value);
    if not m_failed then remember(value);
    Invalidate;
end;

function TncSymbolPanel.px(const value: Integer): Integer;
begin
    Result := MulDiv(value, m_dpi, 96);
end;

procedure TncSymbolPanel.configure(const scheme, dpi: Integer; const traditional: Boolean);
var
    h: Integer;
begin
    m_dpi := dpi;
    m_traditional := traditional;
    m_theme := nc_candidate_color_theme(scheme);
    m_hot := c_none;
    m_pressed := c_none;
    m_pointer := Point(-1, -1);
    Cursor := crDefault;
    m_failed := False;
    Caption := nc_symbol_panel_title(traditional);
    Color := m_theme.background_color;
    ClientWidth := px(c_width);
    ClientHeight := px(c_height);
    build_groups;
    if Length(m_recent) > 0 then select_group(sg_recent)
    else select_group(sg_special);
    FreeAndNil(m_skin);
    if m_theme.skin_resource <> '' then
    begin
        h := MulDiv(px(c_head - 4), m_theme.skin_height_percent, 100);
        m_skin := scaled_candidate_bitmap(m_theme.skin_resource, h);
    end;
end;

function TncSymbolPanel.focused_control: HWND;
var
    info: TGUIThreadInfo;
begin
    info := Default(TGUIThreadInfo);
    info.cbSize := SizeOf(info);
    if GetGUIThreadInfo(GetWindowThreadProcessId(m_target, nil), info) then
        Result := info.hwndFocus
    else
        Result := 0;
end;

class function TncSymbolPanel.target_matches(const target, focus, foreground, current_focus: HWND): Boolean;
begin
    Result := (target <> 0) and (focus <> 0) and (target = foreground) and (focus = current_focus);
end;

function TncSymbolPanel.target_is_current: Boolean;
begin
    Result := (m_target <> 0) and target_matches(m_target, m_focus, GetForegroundWindow, focused_control);
end;

function symbol_key_hook(code: Integer; message_id: WPARAM; data: LPARAM): LRESULT; stdcall;
var
    key: DWORD;
    modified: Boolean;
begin
    if (code = HC_ACTION) and Assigned(active_panel) and
        ((message_id = WM_KEYDOWN) or (message_id = WM_KEYUP) or (message_id = WM_SYSKEYUP)) then
    begin
        key := PDWORD(data)^; // vkCode, the first field of KBDLLHOOKSTRUCT.
        modified := (GetAsyncKeyState(VK_CONTROL) < 0) or
            (GetAsyncKeyState(VK_MENU) < 0) or (GetAsyncKeyState(VK_LWIN) < 0) or
            (GetAsyncKeyState(VK_RWIN) < 0);
        if active_panel.queue_key(key, message_id = WM_KEYDOWN, modified,
            GetAsyncKeyState(VK_SHIFT) < 0) then Exit(1);
    end;
    Result := CallNextHookEx(0, code, message_id, data);
end;

function TncSymbolPanel.queue_key(const key: DWORD; const down, modified: Boolean;
    const shifted: Boolean): Boolean;
begin
    Result := False;
    if m_yield_keys then Exit;
    case key of
        VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN, VK_RETURN, VK_SPACE, VK_ESCAPE:
            begin
                if not down then
                begin
                    Result := (key in m_held) and target_is_current;
                    Exclude(m_held, key);
                    Exit;
                end;
                if modified or shifted or not target_is_current then Exit;
                if (key in m_held) and (key in [VK_RETURN, VK_SPACE, VK_ESCAPE]) then Exit(True);
                // Never enter the host lock or send input from the keyboard hook.
                Result := PostMessage(Handle, WM_SYMBOL_KEY, key, m_key_epoch);
                if Result then Include(m_held, key);
            end;
        VK_TAB, VK_BACK, VK_DELETE, Ord('0')..Ord('9'), Ord('A')..Ord('Z'):
            // Resume typing in the editor; its next Space must be its own. A
            // capital or a mark typed with Shift is typing as well; with Ctrl,
            // Alt or a Windows key the key is a shortcut and the panel stays.
            if down and not modified and target_is_current then
                m_yield_keys := PostMessage(Handle, WM_SYMBOL_KEY, VK_ESCAPE, m_key_epoch);
    end;
end;

procedure TncSymbolPanel.WMSymbolKey(var msg: TMessage);
var
    last, col: Integer;
begin
    if (msg.LParam <> m_key_epoch) or not target_is_current then Exit;
    if msg.WParam = VK_ESCAPE then
    begin
        dismiss;
        Exit;
    end;
    m_failed := False;
    m_pressed := c_none;
    track(c_none);
    last := c_first_cell + High(m_symbols[m_group]);
    if m_selected = c_none then
    begin
        case msg.WParam of
            VK_UP:   if m_group > Low(TncSymbolGroup) then select_group(Pred(m_group));
            VK_DOWN: if m_group < High(TncSymbolGroup) then select_group(Succ(m_group));
            VK_RIGHT, VK_SPACE, VK_RETURN:
                if last >= c_first_cell then m_selected := c_first_cell;
        end;
    end
    else
    begin
        col := (m_selected - c_first_cell) mod c_symbol_columns;
        case msg.WParam of
            VK_LEFT:
                if col = 0 then m_selected := c_none else Dec(m_selected);
            VK_RIGHT:
                if (col < c_symbol_columns - 1) and (m_selected < last) then Inc(m_selected);
            VK_UP:
                if m_selected >= c_first_cell + c_symbol_columns then Dec(m_selected, c_symbol_columns);
            VK_DOWN:
                if m_selected - col + c_symbol_columns <= last then
                    m_selected := Min(last, m_selected + c_symbol_columns);
            VK_RETURN, VK_SPACE: pick_selected;
        end;
    end;
    Invalidate;
end;

procedure TncSymbolPanel.open_at(const target: HWND; const anchor: TPoint;
    const scheme: Integer; const traditional: Boolean);
var
    work: TRect;
    x, y, dpi: Integer;
    region: HRGN;
begin
    dismiss;
    if (target = 0) or (GetForegroundWindow <> target) then Exit;
    work := Screen.MonitorFromPoint(anchor).WorkareaRect;
    dpi := Min(nc_candidate_target_dpi(anchor, target),
        Min(work.Width * 96 div c_width, work.Height * 96 div c_height));
    if dpi < 48 then Exit;
    configure(scheme, dpi, traditional);
    m_target := target;
    m_focus := focused_control;
    if m_focus = 0 then
    begin
        dismiss;
        Exit;
    end;
    x := EnsureRange(anchor.X, work.Left, work.Right - Width);
    y := anchor.Y + px(4);
    if y + Height > work.Bottom then y := anchor.Y - Height - px(28);
    y := EnsureRange(y, work.Top, work.Bottom - Height);
    SetWindowPos(Handle, HWND_TOPMOST, x, y, Width, Height,
        SWP_NOACTIVATE or SWP_NOOWNERZORDER);
    region := CreateRoundRectRgn(0, 0, Width + 1, Height + 1, px(22), px(22));
    if (region <> 0) and (SetWindowRgn(Handle, region, False) = 0) then DeleteObject(region);
    if not target_is_current then
    begin
        dismiss;
        Exit;
    end;
    // Showing the panel under a stationary pointer can generate WM_MOUSEMOVE.
    m_pointer := ScreenToClient(Mouse.CursorPos);
    ShowWindow(Handle, SW_SHOWNOACTIVATE);
    Invalidate;
    // Keep the editor focused. Only the open panel needs a keyboard hook, which
    // takes the panel's keys only while its editor has the focus. Without one Esc
    // closes the panel through the watch's poll and still reaches the application:
    // a hot key took it from every program while the panel was open (a review,
    // 2026-12-23).
    m_key_hook := SetWindowsHookEx(WH_KEYBOARD_LL, symbol_key_hook, HInstance, 0);
    if m_key_hook <> 0 then active_panel := Self;
    m_esc_registered := False;
    m_watch.Enabled := True;
end;

procedure TncSymbolPanel.dismiss;
begin
    if active_panel = Self then active_panel := nil;
    if m_key_hook <> 0 then UnhookWindowsHookEx(m_key_hook);
    m_key_hook := 0;
    Inc(m_key_epoch);
    m_held := [];
    m_yield_keys := False;
    if m_watch <> nil then m_watch.Enabled := False;
    if m_esc_registered and HandleAllocated then UnregisterHotKey(Handle, c_esc_id);
    m_esc_registered := False;
    if HandleAllocated then ShowWindow(Handle, SW_HIDE);
    m_target := 0;
    m_focus := 0;
end;

procedure TncSymbolPanel.check_target(Sender: TObject);
var
    pt: TPoint;
begin
    if not target_is_current or ((m_key_hook = 0) and (GetAsyncKeyState(VK_ESCAPE) < 0)) or
        (((GetAsyncKeyState(VK_LBUTTON) < 0) or (GetAsyncKeyState(VK_RBUTTON) < 0)) and
        GetCursorPos(pt) and not PtInRect(BoundsRect, pt)) then dismiss;
end;

procedure TncSymbolPanel.WMHotKey(var msg: TMessage);
begin
    if msg.WParam = c_esc_id then dismiss else inherited;
end;

function TncSymbolPanel.send_literal(const text: string): Boolean;
var
    events: TArray<TInput>;
    i: Integer;
begin
    if text = '' then Exit(False);
    SetLength(events, Length(text) * 2);
    for i := 0 to High(events) do
    begin
        events[i].Itype := INPUT_KEYBOARD;
        events[i].ki.wScan := Ord(text[i div 2 + 1]);
        events[i].ki.dwFlags := KEYEVENTF_UNICODE;
        if Odd(i) then events[i].ki.dwFlags := KEYEVENTF_UNICODE or KEYEVENTF_KEYUP;
    end;
    Result := target_is_current and
        (SendInput(Length(events), events[0], SizeOf(TInput)) = UINT(Length(events)));
end;

function TncSymbolPanel.bounds_of(const item: Integer): TRect;
var
    x, y: Integer;
begin
    if item = c_close then
        Exit(Rect(px(490), px(10), px(526), px(46)));
    if item < c_first_cell then
    begin
        y := c_body + item * 30;
        Exit(Rect(px(10), px(y), px(c_nav - 10), px(y + 30)));
    end;
    x := c_nav + 12 + (item - c_first_cell) mod c_symbol_columns * 47;
    y := c_body + (item - c_first_cell) div c_symbol_columns * 50;
    Result := Rect(px(x), px(y), px(x + 47), px(y + 50));
end;

function TncSymbolPanel.item_at(const pt: TPoint): Integer;
var
    i: Integer;
begin
    if PtInRect(bounds_of(c_close), pt) then Exit(c_close);
    for i := 0 to c_first_cell + Length(m_symbols[m_group]) - 1 do
        if PtInRect(bounds_of(i), pt) then Exit(i);
    Result := c_none;
end;

procedure TncSymbolPanel.track(const item: Integer);
begin
    if (m_hot = item) and ((item < c_first_cell) or (m_selected = item)) then Exit;
    m_hot := item;
    if item >= c_first_cell then m_selected := item;
    if item = c_none then Cursor := crDefault else Cursor := crHandPoint;
    Invalidate;
end;

procedure TncSymbolPanel.CMMouseLeave(var msg: TMessage);
begin
    inherited;
    m_pointer := Point(-1, -1);
    track(c_none);
end;

procedure TncSymbolPanel.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
    inherited;
    if (m_pointer.X = X) and (m_pointer.Y = Y) then Exit;
    m_pointer := Point(X, Y);
    track(item_at(m_pointer));
end;

procedure TncSymbolPanel.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
    inherited;
    if Button <> mbLeft then Exit;
    track(item_at(Point(X, Y)));
    m_pressed := m_hot;
    Invalidate;
end;

procedure TncSymbolPanel.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
    item: Integer;
begin
    inherited;
    if Button <> mbLeft then Exit;
    item := m_pressed;
    m_pressed := c_none;
    Invalidate;
    if (item = c_none) or (item <> item_at(Point(X, Y))) then Exit;
    if item = c_close then
    begin
        dismiss;
        Exit;
    end;
    if item < c_first_cell then
        select_group(TncSymbolGroup(item))
    else
    begin
        m_selected := item;
        pick_selected;
    end;
end;

procedure TncSymbolPanel.draw(const surface: TCanvas);
const
    icons: array[TncSymbolGroup] of string = ('', '☆', '①', '±', '→',
        '℃', '。', 'Ω', 'ā', '╬');
var
    g: TncSymbolGroup;
    i, item: Integer;
    r: TRect;
    fg, accent, muted, bg: TColor;
    value, hint, help, face: string;

    procedure label_at(const s: string; area: TRect; const size: Integer;
        const ink: TColor; const align: Cardinal = DT_CENTER;
        const font_name: string = 'Microsoft YaHei UI'; const bold: Boolean = False);
    begin
        surface.Font.Name := font_name;
        surface.Font.Height := -px(size);
        surface.Font.Color := ink;
        if bold then surface.Font.Style := [fsBold] else surface.Font.Style := [];
        surface.Brush.Style := bsClear;
        DrawText(surface.Handle, PChar(s), Length(s), area,
            DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or align);
    end;

    procedure fill(const area: TRect; const color: TColor);
    begin
        surface.Brush.Style := bsSolid;
        surface.Brush.Color := color;
        surface.FillRect(area);
    end;

    procedure tile(area: TRect; const color: TColor);
    begin
        InflateRect(area, -px(1), -px(1));
        surface.Brush.Style := bsSolid;
        surface.Brush.Color := color;
        surface.Pen.Color := color;
        surface.RoundRect(area.Left, area.Top, area.Right, area.Bottom, px(12), px(12));
    end;

    procedure header;
    var
        graphics: TGPGraphics;
        w, h, x, y, left, right: Integer;

        procedure fade_edge(const edge, span: Integer; const reverse: Boolean);
        var
            fade: TGPLinearGradientBrush;
            color: COLORREF;
            a, b: ARGB;
        begin
            color := ColorToRGB(bg);
            a := MakeColor(255, GetRValue(color), GetGValue(color), GetBValue(color));
            b := MakeColor(0, GetRValue(color), GetGValue(color), GetBValue(color));
            if reverse then
                fade := TGPLinearGradientBrush.Create(MakeRect(edge, y, span, h),
                    b, a, LinearGradientModeHorizontal)
            else
                fade := TGPLinearGradientBrush.Create(MakeRect(edge, y, span, h),
                    a, b, LinearGradientModeHorizontal);
            try
                graphics.FillRectangle(fade, edge, y, span, h);
            finally
                fade.Free;
            end;
        end;
    begin
        if Assigned(m_skin) then
        begin
            w := m_skin.GetWidth;
            h := m_skin.GetHeight;
            left := px(120);
            right := px(492);
            x := right - w;
            y := px(c_head) - h;
            graphics := TGPGraphics.Create(surface.Handle);
            try
                graphics.SetClip(MakeRect(left, 0, right - left, px(c_head)));
                graphics.DrawImage(m_skin, x, y, w, h);
                if x < left then fade_edge(left - 2, px(85), False);
                fade_edge(right - px(36), px(36) + 2, True);
            finally
                graphics.Free;
            end;
        end;
        label_at('◈', Rect(px(16), 0, px(39), px(c_head)), 21, accent,
            DT_CENTER, 'Segoe UI Symbol');
        label_at(nc_symbol_panel_title(m_traditional),
            Rect(px(46), 0, px(132), px(c_head)), 17, fg, DT_LEFT, 'Microsoft YaHei UI', True);
        if m_hot = c_close then tile(bounds_of(c_close), m_theme.active_row_background_color);
        label_at('×', bounds_of(c_close), 22, fg, DT_CENTER, 'Segoe UI');
    end;

begin
    bg := m_theme.background_color;
    fg := m_theme.text_color;
    muted := m_theme.muted_text_color;
    accent := m_theme.active_row_indicator_color;
    fill(Rect(0, 0, px(c_width), px(c_height)), bg);
    header;
    fill(Rect(0, px(c_head), px(c_width), px(c_head) + 1), m_theme.border_color);
    fill(Rect(px(c_nav), px(c_head), px(c_nav) + 1, px(c_foot)), m_theme.border_color);
    fill(Rect(0, px(c_foot), px(c_width), px(c_foot) + 1), m_theme.border_color);
    for g := Low(TncSymbolGroup) to High(TncSymbolGroup) do
    begin
        r := bounds_of(Ord(g));
        if g = m_group then
        begin
            if m_selected = c_none then tile(r, m_theme.selected_background_color)
            else tile(r, m_theme.active_row_background_color);
            fill(Rect(r.Left + px(2), r.Top + px(8), r.Left + px(5),
                r.Bottom - px(8)), accent);
            fg := m_theme.selected_text_color;
        end
        else
        begin
            if m_hot = Ord(g) then tile(r, m_theme.active_row_background_color);
            fg := m_theme.text_color;
        end;
        if g = sg_recent then
            label_at(#$E81C, Rect(px(20), r.Top, px(44), r.Bottom), 14, fg,
                DT_CENTER, 'Segoe MDL2 Assets')
        else
            label_at(icons[g], Rect(px(20), r.Top, px(44), r.Bottom), 15, fg,
                DT_CENTER, 'Segoe UI Symbol');
        r.Left := px(51);
        label_at(m_titles[g], r, 13, fg, DT_LEFT);
    end;
    if Length(m_symbols[m_group]) = 0 then
    begin
        hint := '使用过的符号会显示在这里';
        if m_traditional then hint := '使用過的符號會顯示在這裡';
        label_at(hint, Rect(px(c_nav), px(c_head), px(c_width), px(c_foot)), 14, muted);
    end;
    for i := 0 to High(m_symbols[m_group]) do
    begin
        item := c_first_cell + i;
        r := bounds_of(item);
        value := m_symbols[m_group][i];
        fg := m_theme.text_color;
        if m_selected = item then
        begin
            if m_pressed = item then tile(r, m_theme.active_row_background_color)
            else tile(r, m_theme.selected_background_color);
            fg := m_theme.selected_text_color;
        end;
        face := 'Segoe UI Symbol';
        if m_group in [sg_pinyin, sg_greek] then face := 'Segoe UI';
        if (Ord(value[1]) >= $3000) or (Length(value) > 1) then face := 'Microsoft YaHei UI';
        label_at(value, r, IfThen(Length(value) > 1, 15, 20), fg, DT_CENTER, face);
    end;
    hint := m_titles[m_group];
    if m_commands[m_group] <> '' then hint := hint + '   ' + m_commands[m_group];
    if m_selected >= c_first_cell then
    begin
        value := m_symbols[m_group][m_selected - c_first_cell];
        hint := value;
        for i := 1 to Length(value) do hint := hint + '   U+' + IntToHex(Ord(value[i]), 4);
    end;
    help := '方向键选择    回车插入    Esc 关闭';
    if m_traditional then help := '方向鍵選擇    Enter 插入    Esc 關閉';
    if m_selected = c_none then
    begin
        help := '↑↓ 切换分类    → 选择符号    Esc 关闭';
        if m_traditional then help := '↑↓ 切換分類    → 選擇符號    Esc 關閉';
    end;
    if m_failed then
    begin
        help := '未能插入，请检查输入位置';
        if m_traditional then help := '未能插入，請檢查輸入位置';
    end;
    r := Rect(px(20), px(c_foot), px(c_width - 20), px(c_height));
    label_at(hint, r, 13, muted, DT_LEFT);
    label_at(help, r, 13, muted, DT_RIGHT);
    surface.Brush.Style := bsClear;
    surface.Pen.Color := m_theme.border_color;
    surface.RoundRect(0, 0, px(c_width), px(c_height), px(22), px(22));
end;

procedure TncSymbolPanel.Paint;
begin
    draw(Canvas);
end;

end.
