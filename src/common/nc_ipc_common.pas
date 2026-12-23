unit nc_ipc_common;

interface

const
    c_nc_pipe_base = '\\.\pipe\cassotis_ime_engine_v2';
    c_nc_host_mutex_base = 'Local\cassotis_ime_engine_host_v2';
    c_nc_active_event_base = 'Local\cassotis_ime_engine_active_v1';
    c_nc_inactive_event_base = 'Local\cassotis_ime_engine_inactive_v1';
    c_nc_open_settings_message_name = 'CassotisIme.OpenSettings.v1';
    // The window class of the tray host's hidden form, which owns the menu.
    c_nc_tray_host_window_class = 'TncTrayHost';
    c_nc_engine_host_window_class = 'TncEngineHostApp';

function encode_ipc_text(const value: string): string;
function decode_ipc_text(const value: string): string;
function bool_to_flag(const value: Boolean): string;
function flag_to_bool(const value: string): Boolean;
function get_nc_pipe_name: string;
function get_nc_host_mutex: string;
function get_nc_active_event: string;
function get_nc_inactive_event: string;
function get_nc_open_settings_message: Cardinal;
function get_nc_candidate_click_message: Cardinal;
function get_nc_show_tray_menu_message: Cardinal;
function get_nc_show_symbols_message: Cardinal;

implementation

uses
    Winapi.Windows,
    System.SysUtils,
    System.Classes,
    System.NetEncoding;

var
    g_scope_suffix: string = '';
    g_scope_ready: Boolean = False;
    g_open_settings_message: Cardinal = 0;
    g_candidate_click_message: Cardinal = 0;
    g_show_tray_menu_message: Cardinal = 0;
    g_show_symbols_message: Cardinal = 0;

function get_process_scope_suffix: string;
var
    session_id: DWORD;
begin
    if g_scope_ready then
    begin
        Result := g_scope_suffix;
        Exit;
    end;

    session_id := 0;
    if not ProcessIdToSessionId(GetCurrentProcessId, session_id) then
    begin
        session_id := 0;
    end;
    g_scope_suffix := Format('_s%d', [session_id]);
    g_scope_ready := True;
    Result := g_scope_suffix;
end;

function get_nc_pipe_name: string;
begin
    Result := c_nc_pipe_base + get_process_scope_suffix;
end;

function get_nc_host_mutex: string;
begin
    Result := c_nc_host_mutex_base + get_process_scope_suffix;
end;

function get_nc_active_event: string;
begin
    Result := c_nc_active_event_base + get_process_scope_suffix;
end;

function get_nc_inactive_event: string;
begin
    Result := c_nc_inactive_event_base + get_process_scope_suffix;
end;

function get_nc_open_settings_message: Cardinal;
begin
    if g_open_settings_message = 0 then
    begin
        g_open_settings_message := RegisterWindowMessage(c_nc_open_settings_message_name);
    end;
    Result := g_open_settings_message;
end;

function encode_ipc_text(const value: string): string;
begin
    if value = '' then
    begin
        Result := '';
        Exit;
    end;

    Result := TNetEncoding.Base64.EncodeBytesToString(TEncoding.UTF8.GetBytes(value));
end;

function get_nc_candidate_click_message: Cardinal;
begin
    if g_candidate_click_message = 0 then
        g_candidate_click_message := RegisterWindowMessage('CassotisIme.CandidateClick.v1');
    Result := g_candidate_click_message;
end;

function get_nc_show_symbols_message: Cardinal;
begin
    if g_show_symbols_message = 0 then
        g_show_symbols_message := RegisterWindowMessage('CassotisIme.ShowSymbols.v1');
    Result := g_show_symbols_message;
end;

function get_nc_show_tray_menu_message: Cardinal;
begin
    if g_show_tray_menu_message = 0 then
        g_show_tray_menu_message := RegisterWindowMessage('CassotisIme.ShowTrayMenu.v1');
    Result := g_show_tray_menu_message;
end;

function decode_ipc_text(const value: string): string;
begin
    if value = '' then
    begin
        Result := '';
        Exit;
    end;

    Result := TEncoding.UTF8.GetString(TNetEncoding.Base64.DecodeStringToBytes(value));
end;

function bool_to_flag(const value: Boolean): string;
begin
    if value then
    begin
        Result := '1';
    end
    else
    begin
        Result := '0';
    end;
end;

function flag_to_bool(const value: string): Boolean;
begin
    Result := (value = '1') or SameText(value, 'true') or SameText(value, 'yes');
end;

end.
