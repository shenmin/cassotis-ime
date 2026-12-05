unit nc_emoji;

{ Emoji that follow a word on the candidate page ([engine] emoji_candidates,
  off by default). The tables are the lexicon's data/generated/emoji_sc.txt
  and emoji_tc.txt (scripts/build_emoji_table.py, from the Chinese annotations
  of Unicode CLDR): a word, an emoji and the Emoji version that brought it, a
  word's emoji in their order. An emoji newer than the system's emoji font
  draws is left out (nc_emoji_max_version). A page shows two at most, each
  right after its word (nc_insert_emoji_into_pages). They are read when first
  asked for and have nothing to do with the pinyin dictionaries. }

interface

uses
    System.SysUtils, System.Classes, System.Generics.Collections, nc_types;

const
    c_emoji_page_limit = 2;

type
    TncEmojiTable = class
    private
        // A word's emoji in the table's order, and the version of each
        // (major * 100 + minor: 15.1 is 1501).
        m_emoji: TDictionary<string, TArray<string>>;
        m_versions: TDictionary<string, TArray<Integer>>;
    public
        constructor Create;
        destructor Destroy; override;
        procedure load_from_lines(const lines: TStrings);
        function load_from_file(const path: string): Boolean;
        function word_count: Integer;
        // The word's emoji that a font of max_version draws, in order.
        function lookup(const word: string; const max_version: Integer): TArray<string>;
    end;

    // The emoji a candidate of the pool takes, none for a candidate that
    // takes none.
    TncEmojiOfCandidate = reference to function(const candidate: TncCandidate): TArray<string>;

// '15.1' as 1501, -1 for anything else.
function nc_parse_emoji_version(const text: string): Integer;
// The newest Emoji version Segoe UI Emoji draws on a Windows build: Windows
// 10 12.0, Windows 11 21H2 13.1, 22H2 and 23H2 15.0 (14.0 before the update
// of September 2023, build revision 2361), 24H2 and later 15.1.
function nc_emoji_max_version_for_build(const build, revision: Cardinal): Integer;
// The same for this system.
function nc_emoji_max_version: Integer;
// One table a path for the whole process, read when first asked for; nil
// when the file cannot be read.
function nc_emoji_shared_table(const path: string): TncEmojiTable;
// The emoji as a candidate: committed as it is, nothing learned.
function nc_emoji_candidate(const emoji: string): TncCandidate;
// Puts the emoji into the pool of pages (page_size candidates a page): on
// each page at most c_emoji_page_limit, the first emoji of each word that has
// one, in the page's order, and where only one word has any, its second as
// well; each right after its word, an emoji used before on the page skipped.
// The candidates an emoji displaces go to the next page. An emoji that would
// not fit on its word's page is left out. The candidate at first_page_last,
// if it is on the first page, stays its last (a syllable's split word: 激昂
// for jiang) and takes no emoji; the first page holds one candidate fewer
// before it. Returns whether any went in.
function nc_insert_emoji_into_pages(var candidates: TncCandidateList;
    var sources: TArray<Integer>; const page_size: Integer;
    const emoji_of: TncEmojiOfCandidate; const first_page_last: Integer = -1): Boolean;

implementation

uses
    System.SyncObjs, System.Math, Winapi.Windows;

var
    g_shared_lock: TCriticalSection;
    g_shared_tables: TObjectDictionary<string, TncEmojiTable>;
    g_max_version: Integer = -1;

constructor TncEmojiTable.Create;
begin
    inherited Create;
    m_emoji := TDictionary<string, TArray<string>>.Create;
    m_versions := TDictionary<string, TArray<Integer>>.Create;
end;

destructor TncEmojiTable.Destroy;
begin
    m_versions.Free;
    m_emoji.Free;
    inherited Destroy;
end;

function nc_parse_emoji_version(const text: string): Integer;
var
    dot, major, minor: Integer;
begin
    Result := -1;
    dot := Pos('.', text);
    if dot <= 1 then Exit;
    if not TryStrToInt(Copy(text, 1, dot - 1), major) then Exit;
    if not TryStrToInt(Copy(text, dot + 1, MaxInt), minor) then Exit;
    if (major < 0) or (minor < 0) or (minor > 99) then Exit;
    Result := major * 100 + minor;
end;

procedure TncEmojiTable.load_from_lines(const lines: TStrings);
var
    idx, version: Integer;
    line: string;
    fields: TArray<string>;
    listed: TArray<string>;
    versions: TArray<Integer>;
begin
    m_emoji.Clear;
    m_versions.Clear;
    for idx := 0 to lines.Count - 1 do
    begin
        line := lines[idx];
        if (line = '') or (line[1] = '#') then Continue;
        fields := line.Split([#9]);
        if Length(fields) < 3 then Continue;
        version := nc_parse_emoji_version(Trim(fields[2]));
        if (Trim(fields[0]) = '') or (Trim(fields[1]) = '') or (version < 0) then Continue;
        if not m_emoji.TryGetValue(fields[0], listed) then
        begin
            listed := nil;
            versions := nil;
        end
        else
            versions := m_versions[fields[0]];
        listed := listed + [Trim(fields[1])];
        versions := versions + [version];
        m_emoji.AddOrSetValue(fields[0], listed);
        m_versions.AddOrSetValue(fields[0], versions);
    end;
end;

function TncEmojiTable.load_from_file(const path: string): Boolean;
var
    lines: TStringList;
begin
    Result := False;
    if (path = '') or not FileExists(path) then Exit;
    lines := TStringList.Create;
    try
        try
            lines.LoadFromFile(path, TEncoding.UTF8);
        except
            Exit;
        end;
        load_from_lines(lines);
        Result := m_emoji.Count > 0;
    finally
        lines.Free;
    end;
end;

function TncEmojiTable.word_count: Integer;
begin
    Result := m_emoji.Count;
end;

function TncEmojiTable.lookup(const word: string; const max_version: Integer): TArray<string>;
var
    listed: TArray<string>;
    versions: TArray<Integer>;
    idx: Integer;
begin
    Result := nil;
    if not m_emoji.TryGetValue(word, listed) then Exit;
    versions := m_versions[word];
    for idx := 0 to High(listed) do
        if versions[idx] <= max_version then
            Result := Result + [listed[idx]];
end;

function nc_emoji_max_version_for_build(const build, revision: Cardinal): Integer;
begin
    if build < 22000 then
        Result := 1200
    else if build < 22621 then
        Result := 1301
    else if build < 26100 then
    begin
        if (build < 22631) and (revision < 2361) then
            Result := 1400
        else
            Result := 1500;
    end
    else
        Result := 1501;
end;

type
    TncOsVersionInfo = record
        size: DWORD;
        major: DWORD;
        minor: DWORD;
        build: DWORD;
        platform: DWORD;
        service_pack: array[0..127] of WideChar;
    end;
    TncRtlGetVersion = function(var info: TncOsVersionInfo): LongInt; stdcall;

function read_build_revision: Cardinal;
var
    key: HKEY;
    value, size, kind: DWORD;
begin
    Result := 0;
    if RegOpenKeyExW(HKEY_LOCAL_MACHINE, 'SOFTWARE\Microsoft\Windows NT\CurrentVersion', 0,
        KEY_QUERY_VALUE or KEY_WOW64_64KEY, key) <> ERROR_SUCCESS then Exit;
    try
        size := SizeOf(value);
        if (RegQueryValueExW(key, 'UBR', nil, @kind, @value, @size) = ERROR_SUCCESS) and
            (kind = REG_DWORD) then
            Result := value;
    finally
        RegCloseKey(key);
    end;
end;

function nc_emoji_max_version: Integer;
var
    ntdll: HMODULE;
    get_version: TncRtlGetVersion;
    info: TncOsVersionInfo;
begin
    if g_max_version >= 0 then Exit(g_max_version);
    Result := 1200;
    // RtlGetVersion: GetVersionEx answers by the manifest, not the system.
    ntdll := GetModuleHandle('ntdll.dll');
    if ntdll <> 0 then
    begin
        @get_version := GetProcAddress(ntdll, 'RtlGetVersion');
        if Assigned(get_version) then
        begin
            FillChar(info, SizeOf(info), 0);
            info.size := SizeOf(info);
            if (get_version(info) = 0) and (info.major >= 10) then
                Result := nc_emoji_max_version_for_build(info.build, read_build_revision);
        end;
    end;
    g_max_version := Result;
end;

function nc_emoji_shared_table(const path: string): TncEmojiTable;
var
    key: string;
    table: TncEmojiTable;
begin
    Result := nil;
    if path = '' then Exit;
    key := LowerCase(ExpandFileName(path));
    g_shared_lock.Enter;
    try
        if g_shared_tables.TryGetValue(key, Result) then Exit;
        table := TncEmojiTable.Create;
        if table.load_from_file(path) then
        begin
            g_shared_tables.Add(key, table);
            Result := table;
        end
        else
            table.Free;
    finally
        g_shared_lock.Leave;
    end;
end;

function nc_emoji_candidate(const emoji: string): TncCandidate;
begin
    Result := Default(TncCandidate);
    Result.text := emoji;
    Result.source := cs_emoji;
end;

function nc_insert_emoji_into_pages(var candidates: TncCandidateList;
    var sources: TArray<Integer>; const page_size: Integer;
    const emoji_of: TncEmojiOfCandidate; const first_page_last: Integer): Boolean;
var
    lists: TArray<TArray<string>>;
    chosen: TArray<TArray<string>>;
    words: TncCandidateList;
    word_sources: TArray<Integer>;
    output: TncCandidateList;
    output_sources: TArray<Integer>;
    used: TList<string>;
    next_idx, window_end, idx, slot, assigned, first_word, emoji_idx, capacity: Integer;
    any_emoji, keep_last, first_page: Boolean;
    last_candidate: TncCandidate;
    last_source: Integer;

    function first_unused(const listed: TArray<string>; const skip: Integer): string;
    var at, seen: Integer;
    begin
        Result := '';
        seen := 0;
        for at := 0 to High(listed) do
            if not used.Contains(listed[at]) then
            begin
                if seen = skip then Exit(listed[at]);
                Inc(seen);
            end;
    end;

    procedure append(const candidate: TncCandidate; const source: Integer);
    begin
        output := output + [candidate];
        output_sources := output_sources + [source];
    end;
begin
    Result := False;
    if (page_size < 2) or (Length(candidates) = 0) or
        (Length(candidates) <> Length(sources)) then Exit;
    for idx := 0 to High(candidates) do
        if candidates[idx].source = cs_emoji then Exit;
    words := Copy(candidates);
    word_sources := Copy(sources);
    keep_last := (first_page_last >= 0) and
        (first_page_last < Min(page_size, Length(candidates)));
    last_source := -1;
    if keep_last then
    begin
        last_candidate := words[first_page_last];
        last_source := word_sources[first_page_last];
        Delete(words, first_page_last, 1);
        Delete(word_sources, first_page_last, 1);
    end;
    SetLength(lists, Length(words));
    any_emoji := False;
    for idx := 0 to High(words) do
    begin
        lists[idx] := emoji_of(words[idx]);
        any_emoji := any_emoji or (Length(lists[idx]) > 0);
    end;
    if not any_emoji then Exit;

    used := TList<string>.Create;
    try
        output := nil;
        output_sources := nil;
        next_idx := 0;
        first_page := True;
        while (next_idx <= High(words)) or (keep_last and first_page) do
        begin
            // The candidates the page would hold without emoji.
            capacity := page_size;
            if keep_last and first_page then
                capacity := page_size - 1;
            window_end := Min(High(words), next_idx + capacity - 1);
            SetLength(chosen, window_end - next_idx + 1);
            used.Clear;
            assigned := 0;
            first_word := -1;
            for idx := next_idx to window_end do
            begin
                chosen[idx - next_idx] := nil;
                if (assigned >= c_emoji_page_limit) or (Length(lists[idx]) = 0) then Continue;
                if first_unused(lists[idx], 0) = '' then Continue;
                chosen[idx - next_idx] := [first_unused(lists[idx], 0)];
                used.Add(chosen[idx - next_idx][0]);
                if first_word < 0 then first_word := idx - next_idx;
                Inc(assigned);
            end;
            // One word alone on the page: its second emoji too.
            if (assigned = 1) and (assigned < c_emoji_page_limit) and
                (first_unused(lists[next_idx + first_word], 0) <> '') then
            begin
                chosen[first_word] := chosen[first_word] +
                    [first_unused(lists[next_idx + first_word], 0)];
            end;
            slot := 0;
            idx := next_idx;
            while (idx <= window_end) and (slot < capacity) do
            begin
                append(words[idx], word_sources[idx]);
                Inc(slot);
                for emoji_idx := 0 to High(chosen[idx - next_idx]) do
                    if slot < capacity then
                    begin
                        append(nc_emoji_candidate(chosen[idx - next_idx][emoji_idx]), -1);
                        Inc(slot);
                        Result := True;
                    end;
                Inc(idx);
            end;
            if keep_last and first_page then
                append(last_candidate, last_source);
            first_page := False;
            next_idx := idx;
        end;
    finally
        used.Free;
    end;
    if not Result then Exit;
    candidates := output;
    sources := output_sources;
end;

initialization
    g_shared_lock := TCriticalSection.Create;
    g_shared_tables := TObjectDictionary<string, TncEmojiTable>.Create([doOwnsValues]);

finalization
    g_shared_tables.Free;
    g_shared_lock.Free;

end.
