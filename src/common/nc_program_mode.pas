unit nc_program_mode;

{ The input mode by program. The mode is the host's and global; the text
  service of the program that gets the keyboard focus names its process
  (GET_STATE with the program), and the host switches the mode for it:

  - a program of the list (`[programs] english`; by default the terminals)
    gets English, and the mode the other programs had comes back when the
    focus leaves it: a switch made inside such a program is not kept;
  - with `[programs] remember_mode` each program keeps the mode it had when
    the focus left it, a listed one too, for as long as the host runs; a
    program not seen before gets English if it is listed, else the mode of
    the programs that are not;
  - every other program shares one mode, the mode as before.

  A program is its executable's file name, lower case (windowsterminal.exe;
  a console window of cmd or PowerShell is conhost.exe). A name in the list
  without an extension takes .exe. }

interface

uses
    System.SysUtils, System.Generics.Collections, nc_types;

const
    // Windows Terminal, its console host, and the console window of cmd and
    // PowerShell (the text service runs in conhost.exe there).
    c_default_english_programs = 'windowsterminal.exe,openconsole.exe,conhost.exe';

type
    TncProgramModeTracker = class
    private
        m_program: string;
        m_program_listed: Boolean;
        m_shared_mode: TncInputMode;
        m_remembered: TDictionary<string, TncInputMode>;
    public
        constructor Create;
        destructor Destroy; override;
        // The focus enters program_name with the mode as it stands. True with
        // the mode to switch to where it differs; False where the program is
        // the one that had the focus, or unnamed.
        function focus(const program_name: string; const current_mode: TncInputMode;
            const english_programs: string; const remember: Boolean;
            out target: TncInputMode): Boolean;
        procedure clear;
        property current_program: string read m_program;
    end;

// The program's name as the list holds it: the file name, lower case, .exe
// where it has no extension.
function nc_normalize_program_name(const value: string): string;
// The list's names, normalized, separated by commas (a list may separate them
// by commas, semicolons, spaces or line breaks); duplicates go.
function nc_normalize_program_list(const value: string): string;
function nc_program_in_list(const program_name, english_programs: string): Boolean;

implementation

function nc_normalize_program_name(const value: string): string;
begin
    Result := LowerCase(Trim(ExtractFileName(Trim(value))));
    if (Result <> '') and (ExtractFileExt(Result) = '') then
        Result := Result + '.exe';
end;

function nc_normalize_program_list(const value: string): string;
var
    part, name: string;
    seen: TList<string>;
begin
    Result := '';
    seen := TList<string>.Create;
    try
        // A file name may hold spaces (Code - Insiders.exe): only commas,
        // semicolons, tabs and line breaks separate the names.
        for part in value.Split([',', ';', #9, #13, #10, #$3001, #$FF0C, #$FF1B]) do
        begin
            name := nc_normalize_program_name(part);
            if (name = '') or seen.Contains(name) then
                Continue;
            seen.Add(name);
            if Result <> '' then
                Result := Result + ',';
            Result := Result + name;
        end;
    finally
        seen.Free;
    end;
end;

function nc_program_in_list(const program_name, english_programs: string): Boolean;
var
    name, part: string;
begin
    Result := False;
    name := nc_normalize_program_name(program_name);
    if name = '' then
        Exit;
    for part in nc_normalize_program_list(english_programs).Split([',']) do
        if part = name then
            Exit(True);
end;

constructor TncProgramModeTracker.Create;
begin
    inherited Create;
    m_remembered := TDictionary<string, TncInputMode>.Create;
    m_shared_mode := im_chinese;
end;

destructor TncProgramModeTracker.Destroy;
begin
    m_remembered.Free;
    inherited;
end;

procedure TncProgramModeTracker.clear;
begin
    m_program := '';
    m_program_listed := False;
    m_remembered.Clear;
end;

function TncProgramModeTracker.focus(const program_name: string; const current_mode: TncInputMode;
    const english_programs: string; const remember: Boolean; out target: TncInputMode): Boolean;
var
    name: string;
    remembered: TncInputMode;
begin
    target := current_mode;
    name := nc_normalize_program_name(program_name);
    if (name = '') or (name = m_program) then
        Exit(False);
    // What the program the focus leaves had: the mode of every program not
    // listed, and its own where programs keep theirs. The listed program's
    // switch is dropped otherwise, as it was the list's (judged by the list
    // the program was entered with, so a list changed meanwhile drops nothing).
    if m_program = '' then
        m_shared_mode := current_mode
    else
    begin
        if remember then
            m_remembered.AddOrSetValue(m_program, current_mode);
        if not m_program_listed then
            m_shared_mode := current_mode;
    end;
    m_program := name;
    m_program_listed := nc_program_in_list(name, english_programs);
    if not remember then
        m_remembered.Clear;
    if remember and m_remembered.TryGetValue(name, remembered) then
        target := remembered
    else if m_program_listed then
        target := im_english
    else
        target := m_shared_mode;
    Result := target <> current_mode;
end;

end.
