unit nc_typed_memory;

{ What the user typed before, for the Tab continuation: where the same two or
  three characters went on with the same character three times, that
  character is offered the next time (names, terms, set phrases).

  A gram is an anchor of two or three characters and the character behind it.
  The grams of the text typed in this session are kept in memory only
  (c_session_chars characters, then they are forgotten). A gram typed a second
  time while the first is still there becomes known: from then on it is
  counted exactly, and so is every time its anchor is followed by a
  character. Only known grams and their anchors reach the user dictionary
  (dict_user_typed_gram): text typed once never does.

  A continuation is the character most of an anchor's occurrences went on
  with: counted c_min_count times at least, and half of the times the anchor
  was followed by anything; then the next one the same way, six in ten. The
  longer anchor is asked first. Fitted on texts typed in order
  (out/tab_next_20261128, mem_sim2.py): a novel of 219,400 characters gets
  7.3% of its characters so, 61% of the continuations offered right; chat
  messages (73,000 characters) 2.2% and 57%. Two counts instead of three
  were right four times in ten, and votes among remembered stretches alone,
  without the anchors' counts, two in ten.

  One memory serves every session of the process that opens the same user
  dictionary. }

interface

uses
    System.SysUtils, System.Math, System.Generics.Collections,
    System.Generics.Defaults, System.SyncObjs;

type
    { A row of the user dictionary: a gram's text with how often it was typed
      since it became known (count), and, for a text that is an anchor, how
      often a character followed it (followed). }
    TncTypedGram = record
        text: string;
        count: Integer;
        followed: Integer;
        last_used: Int64;
    end;

    TncTypedContinuation = record
        // What follows the typed text.
        suffix: string;
        // The anchor's length for the first character, how often that
        // character followed it, and how often anything did.
        anchor_chars: Integer;
        support: Integer;
        total: Integer;
    end;

    TncTypedMemory = class
    private
        type
            TRow = record
                count: Integer;
                followed: Integer;
                last_used: Int64;
            end;
        var
            m_lock: TCriticalSection;
            // Known grams and anchors by their packed text.
            m_rows: TDictionary<UInt64, TRow>;
            // An anchor to the characters known behind it.
            m_next: TDictionary<UInt64, string>;
            m_changed: TDictionary<UInt64, Boolean>;
            // The session's text: how often each gram was typed and each
            // anchor was followed.
            m_session_grams: TDictionary<UInt64, Integer>;
            m_session_anchors: TDictionary<UInt64, Integer>;
            m_session_chars: Integer;
            m_loaded: Boolean;
            // Rows kept by the last drop the dictionary has not followed yet.
            m_pruned_to: Integer;
        procedure add_next(const anchor: UInt64; const ch: Char);
        procedure rebuild_next;
        procedure drop_oldest;
    public
        constructor Create;
        destructor Destroy; override;
        procedure clear;
        // The rows the user dictionary kept.
        procedure load(const rows: TArray<TncTypedGram>);
        // A run of typed text (characters of nc_typed_memory_char only); its
        // characters from new_from on (1-based) are newly typed, those before
        // it stood there already.
        procedure learn(const run: string; const new_from: Integer; const now: Int64);
        // The rows changed since the last call, for the dictionary to keep.
        function take_changed: TArray<TncTypedGram>;
        // True once after the oldest rows were dropped: the dictionary keeps
        // as many (the most recent ones) as well.
        function take_pruned(out keep: Integer): Boolean;
        // What follows the end of typed. With allowed_first the first
        // character has to be one of those (the characters a syllable still
        // being typed can be): the letters confirm what is offered, they do
        // not choose among the characters that read them.
        function continue_text(const typed, allowed_first: string;
            out continuation: TncTypedContinuation): Boolean;
        function row_count: Integer;
        property loaded: Boolean read m_loaded;
    end;

const
    c_typed_gram_limit = 80000;

{ The memory of a user dictionary (by its path), one for the process. }
function nc_typed_memory_for(const user_dictionary_path: string): TncTypedMemory;
{ True for a character a run is made of. }
function nc_typed_memory_char(const value: Char): Boolean;

implementation

const
    c_min_anchor_chars = 2;
    c_max_anchor_chars = 3;
    c_max_suffix_chars = 8;
    c_min_count = 3;
    // The session's grams are forgotten after this many characters: they
    // only tell that a gram is typed a second time.
    c_session_chars = 32768;

var
    g_memories: TObjectDictionary<string, TncTypedMemory>;
    g_memories_lock: TCriticalSection;

function nc_typed_memory_char(const value: Char): Boolean;
begin
    Result := (Ord(value) >= $3400) and (Ord(value) <= $9FFF);
end;

function nc_typed_memory_for(const user_dictionary_path: string): TncTypedMemory;
var
    key: string;
begin
    key := LowerCase(Trim(user_dictionary_path));
    g_memories_lock.Acquire;
    try
        if not g_memories.TryGetValue(key, Result) then
        begin
            Result := TncTypedMemory.Create;
            g_memories.Add(key, Result);
        end;
    finally
        g_memories_lock.Release;
    end;
end;

// Up to four characters of a text as one number; no character is #0, so the
// length is in it.
function gram_key(const text: string; const start, size: Integer): UInt64;
var
    idx: Integer;
begin
    Result := 0;
    for idx := 0 to size - 1 do
        Result := Result or (UInt64(Ord(text[start + idx])) shl (16 * idx));
end;

function gram_text(const key: UInt64): string;
var
    value: UInt64;
begin
    Result := '';
    value := key;
    while value <> 0 do
    begin
        Result := Result + Char(value and $FFFF);
        value := value shr 16;
    end;
end;

function packed_length(const key: UInt64): Integer;
begin
    if key shr 48 <> 0 then Exit(4);
    if key shr 32 <> 0 then Exit(3);
    if key shr 16 <> 0 then Exit(2);
    if key <> 0 then Exit(1);
    Result := 0;
end;

constructor TncTypedMemory.Create;
begin
    inherited Create;
    m_lock := TCriticalSection.Create;
    m_rows := TDictionary<UInt64, TRow>.Create;
    m_next := TDictionary<UInt64, string>.Create;
    m_changed := TDictionary<UInt64, Boolean>.Create;
    m_session_grams := TDictionary<UInt64, Integer>.Create;
    m_session_anchors := TDictionary<UInt64, Integer>.Create;
end;

destructor TncTypedMemory.Destroy;
begin
    m_session_anchors.Free;
    m_session_grams.Free;
    m_changed.Free;
    m_next.Free;
    m_rows.Free;
    m_lock.Free;
    inherited;
end;

procedure TncTypedMemory.clear;
begin
    m_lock.Acquire;
    try
        m_rows.Clear;
        m_next.Clear;
        m_changed.Clear;
        m_session_grams.Clear;
        m_session_anchors.Clear;
        m_session_chars := 0;
        m_pruned_to := 0;
        m_loaded := False;
    finally
        m_lock.Release;
    end;
end;

procedure TncTypedMemory.add_next(const anchor: UInt64; const ch: Char);
var
    chars: string;
begin
    if not m_next.TryGetValue(anchor, chars) then
        chars := '';
    if Pos(ch, chars) = 0 then
        m_next.AddOrSetValue(anchor, chars + ch);
end;

procedure TncTypedMemory.rebuild_next;
var
    pair: TPair<UInt64, TRow>;
    size: Integer;
begin
    m_next.Clear;
    for pair in m_rows do
    begin
        size := packed_length(pair.Key);
        if (pair.Value.count > 0) and (size > c_min_anchor_chars) then
            add_next(pair.Key and ((UInt64(1) shl (16 * (size - 1))) - 1),
                Char((pair.Key shr (16 * (size - 1))) and $FFFF));
    end;
end;

procedure TncTypedMemory.load(const rows: TArray<TncTypedGram>);
var
    item: TncTypedGram;
    row: TRow;
    size, idx: Integer;
    usable: Boolean;
begin
    m_lock.Acquire;
    try
        m_rows.Clear;
        m_changed.Clear;
        for item in rows do
        begin
            size := Length(item.text);
            usable := (size >= c_min_anchor_chars) and (size <= c_max_anchor_chars + 1) and
                (m_rows.Count < c_typed_gram_limit);
            for idx := 1 to size do
                usable := usable and nc_typed_memory_char(item.text[idx]);
            if not usable then
                Continue;
            row.count := Max(0, item.count);
            row.followed := Max(0, item.followed);
            row.last_used := item.last_used;
            m_rows.AddOrSetValue(gram_key(item.text, 1, size), row);
        end;
        rebuild_next;
        m_loaded := True;
    finally
        m_lock.Release;
    end;
end;

function TncTypedMemory.row_count: Integer;
begin
    m_lock.Acquire;
    try
        Result := m_rows.Count;
    finally
        m_lock.Release;
    end;
end;

procedure TncTypedMemory.drop_oldest;
var
    keys: TArray<UInt64>;
    rows: TDictionary<UInt64, TRow>;
    idx, kept: Integer;
begin
    // The tenth used longest ago goes; the dictionary prunes its table by
    // the same order.
    rows := m_rows;
    keys := m_rows.Keys.ToArray;
    TArray.Sort<UInt64>(keys, TComparer<UInt64>.Construct(
        function(const left, right: UInt64): Integer
        var
            a, b: TRow;
        begin
            a := rows[left];
            b := rows[right];
            if a.last_used <> b.last_used then
            begin
                if a.last_used > b.last_used then Exit(-1);
                Exit(1);
            end;
            if a.count <> b.count then
                Exit(b.count - a.count);
            if left < right then Exit(-1);
            if left > right then Exit(1);
            Result := 0;
        end));
    kept := c_typed_gram_limit - c_typed_gram_limit div 10;
    for idx := kept to High(keys) do
    begin
        m_rows.Remove(keys[idx]);
        m_changed.Remove(keys[idx]);
    end;
    m_pruned_to := kept;
    rebuild_next;
end;

function TncTypedMemory.take_pruned(out keep: Integer): Boolean;
begin
    m_lock.Acquire;
    try
        keep := m_pruned_to;
        Result := keep > 0;
        m_pruned_to := 0;
    finally
        m_lock.Release;
    end;
end;

procedure TncTypedMemory.learn(const run: string; const new_from: Integer; const now: Int64);
var
    position, width, first_new, session_count, new_chars: Integer;
    anchor, gram: UInt64;
    row, anchor_row: TRow;
    anchor_known: Boolean;
begin
    first_new := Max(1, new_from);
    if first_new > Length(run) then
        Exit;
    for position := 1 to Length(run) do
        if not nc_typed_memory_char(run[position]) then
            Exit;
    m_lock.Acquire;
    try
        // A gram is counted when its last character is typed.
        for position := Max(first_new, c_min_anchor_chars + 1) to Length(run) do
            for width := c_min_anchor_chars to c_max_anchor_chars do
            begin
                if position - width < 1 then
                    Break;
                anchor := gram_key(run, position - width, width);
                gram := gram_key(run, position - width, width + 1);
                anchor_known := m_rows.TryGetValue(anchor, anchor_row) and
                    (anchor_row.followed > 0);
                if anchor_known then
                begin
                    Inc(anchor_row.followed);
                    anchor_row.last_used := now;
                    m_rows.AddOrSetValue(anchor, anchor_row);
                    m_changed.AddOrSetValue(anchor, True);
                end;
                if m_rows.TryGetValue(gram, row) and (row.count > 0) then
                begin
                    Inc(row.count);
                    row.last_used := now;
                    m_rows.AddOrSetValue(gram, row);
                    m_changed.AddOrSetValue(gram, True);
                end
                else if m_session_grams.TryGetValue(gram, session_count) and
                    (session_count > 0) then
                begin
                    // Typed before in this session: known from now on.
                    if not m_rows.TryGetValue(gram, row) then
                        row := Default(TRow);
                    row.count := session_count + 1;
                    row.last_used := now;
                    m_rows.AddOrSetValue(gram, row);
                    m_changed.AddOrSetValue(gram, True);
                    add_next(anchor, run[position]);
                    if not anchor_known then
                    begin
                        // How often the anchor went on at all, as far as the
                        // session's text tells.
                        if not m_rows.TryGetValue(anchor, anchor_row) then
                            anchor_row := Default(TRow);
                        if not m_session_anchors.TryGetValue(anchor, session_count) then
                            session_count := 0;
                        anchor_row.followed := Max(2, session_count + 1);
                        anchor_row.last_used := now;
                        m_rows.AddOrSetValue(anchor, anchor_row);
                        m_changed.AddOrSetValue(anchor, True);
                    end;
                end;
                if not m_session_grams.TryGetValue(gram, session_count) then
                    session_count := 0;
                m_session_grams.AddOrSetValue(gram, session_count + 1);
                if not m_session_anchors.TryGetValue(anchor, session_count) then
                    session_count := 0;
                m_session_anchors.AddOrSetValue(anchor, session_count + 1);
            end;
        new_chars := Length(run) - first_new + 1;
        Inc(m_session_chars, new_chars);
        if m_session_chars > c_session_chars then
        begin
            m_session_grams.Clear;
            m_session_anchors.Clear;
            m_session_chars := 0;
        end;
        if m_rows.Count > c_typed_gram_limit then
            drop_oldest;
    finally
        m_lock.Release;
    end;
end;

function TncTypedMemory.take_changed: TArray<TncTypedGram>;
var
    key: UInt64;
    row: TRow;
    item: TncTypedGram;
    count: Integer;
begin
    m_lock.Acquire;
    try
        SetLength(Result, m_changed.Count);
        count := 0;
        for key in m_changed.Keys do
            if m_rows.TryGetValue(key, row) then
            begin
                item.text := gram_text(key);
                item.count := row.count;
                item.followed := row.followed;
                item.last_used := row.last_used;
                Result[count] := item;
                Inc(count);
            end;
        SetLength(Result, count);
        m_changed.Clear;
    finally
        m_lock.Release;
    end;
end;

function TncTypedMemory.continue_text(const typed, allowed_first: string;
    out continuation: TncTypedContinuation): Boolean;
var
    tail, chars: string;
    start, width, idx, best_count, sum, total, count: Integer;
    anchor: UInt64;
    row: TRow;
    best, ch: Char;
    found: Boolean;
begin
    Result := False;
    continuation := Default(TncTypedContinuation);
    // The end of the text, as far back as its characters are of a run.
    start := Length(typed);
    while (start > 0) and (Length(typed) - start < c_max_anchor_chars) and
        nc_typed_memory_char(typed[start]) do
        Dec(start);
    tail := Copy(typed, start + 1, MaxInt);
    if Length(tail) < c_min_anchor_chars then
        Exit;
    m_lock.Acquire;
    try
        while Length(continuation.suffix) < c_max_suffix_chars do
        begin
            found := False;
            for width := Min(c_max_anchor_chars, Length(tail)) downto c_min_anchor_chars do
            begin
                anchor := gram_key(tail, Length(tail) - width + 1, width);
                if not m_next.TryGetValue(anchor, chars) then
                    Continue;
                best := #0;
                best_count := 0;
                sum := 0;
                for idx := 1 to Length(chars) do
                begin
                    ch := chars[idx];
                    if not m_rows.TryGetValue(anchor or (UInt64(Ord(ch)) shl (16 * width)), row) then
                        Continue;
                    count := row.count;
                    Inc(sum, count);
                    if (count > best_count) or ((count = best_count) and (ch < best)) then
                    begin
                        best := ch;
                        best_count := count;
                    end;
                end;
                total := sum;
                if m_rows.TryGetValue(anchor, row) then
                    total := Max(total, row.followed);
                if (best_count < c_min_count) or
                    ((continuation.suffix = '') and (best_count * 2 < total)) or
                    ((continuation.suffix <> '') and (best_count * 10 < total * 6)) then
                    Continue;
                if (continuation.suffix = '') and (allowed_first <> '') and
                    (Pos(best, allowed_first) = 0) then
                    Continue;
                if continuation.suffix = '' then
                begin
                    continuation.anchor_chars := width;
                    continuation.support := best_count;
                    continuation.total := total;
                end;
                continuation.suffix := continuation.suffix + best;
                tail := tail + best;
                if Length(tail) > c_max_anchor_chars then
                    Delete(tail, 1, Length(tail) - c_max_anchor_chars);
                found := True;
                Break;
            end;
            if not found then
                Break;
        end;
        Result := continuation.suffix <> '';
    finally
        m_lock.Release;
    end;
end;

initialization
    g_memories_lock := TCriticalSection.Create;
    g_memories := TObjectDictionary<string, TncTypedMemory>.Create([doOwnsValues]);

finalization
    g_memories.Free;
    g_memories_lock.Free;

end.
