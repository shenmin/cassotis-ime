unit nc_shape_input;

{ Typing a character whose reading the user does not know, after u in Chinese
  mode: by its strokes (u and h s p n z for 横 竖 撇 点 折: uhs gives 十) or
  by its components (u and the readings of its parts: uniuniuniu gives 犇).
  The tables are the lexicon's data/generated/shape_input_sc.txt and _tc.txt
  (scripts/build_shape_input_table.py): its single characters, heaviest
  first, with their weights, readings, stroke orders (the mainland's in the
  simplified table, Taiwan's in the traditional one) and decompositions, and
  the readings each component is typed by. They are read when first asked
  for and have nothing to do with the pinyin dictionaries. }

interface

uses
    System.SysUtils, System.Classes, System.Generics.Collections, nc_types;

const
    c_shape_candidate_limit = 512;

type
    TncShapeTable = class
    private
        // In the table's order: the heaviest character first.
        m_chars: TArray<string>;
        m_weights: TArray<Integer>;
        m_readings: TArray<string>;
        m_strokes: TArray<string>;
        // Decomposition d is of character m_decomposition_chars[d], its
        // components m_decomposition_parts[d] (indices of m_component_readings).
        m_decomposition_chars: TArray<Integer>;
        m_decomposition_parts: TArray<TArray<Integer>>;
        m_component_readings: TArray<TArray<string>>;
        // The decompositions by each reading of their first component.
        m_by_first_reading: TDictionary<string, TArray<Integer>>;
        // A character's index in the table.
        m_char_index: TDictionary<string, Integer>;
        function component_rank(const keys: string; const parts: TArray<Integer>): Integer;
    public
        constructor Create;
        destructor Destroy; override;
        procedure load_from_lines(const lines: TStrings);
        function load_from_file(const path: string): Boolean;
        function char_count: Integer;
        function char_text(const index: Integer): string;
        function char_strokes(const index: Integer): string;
        // A character's weight and readings (the heavier ones, at most three,
        // separated by spaces); False for one the table lacks.
        function find_char(const text: string; out weight: Integer;
            out readings: string): Boolean;
        // The characters whose strokes the keys spell (h s p n z), in this
        // order: the whole order, then its beginning, each heaviest first;
        // then, while fewer than limit, the same where 竖 and 折 count as one
        // and two neighbouring strokes may be swapped (the mainland's and
        // Taiwan's orders differ so, and so do people's).
        function stroke_matches(const keys: string; const limit: Integer): TArray<Integer>;
        // The characters whose components the keys read in order (the last
        // reading may be unfinished): every component read, then fewer
        // components than the character has, each heaviest first.
        function component_matches(const keys: string; const limit: Integer): TArray<Integer>;
        // The characters as quick-input candidates, their readings as the
        // comment.
        function candidates(const matches: TArray<Integer>): TncCandidateList;
    end;

// The keys after u that spell strokes: only h, s, p, n and z.
function nc_is_stroke_keys(const keys: string): Boolean;
// The keys after u that read as components: full pinyin syllables, the last
// one possibly unfinished, and a vowel among them (u and a consonant alone
// stay what they were: ud before udw).
function nc_is_component_keys(const keys: string): Boolean;
// h s p n z as the digits 1 to 5 of the stroke classes.
function nc_stroke_digits(const keys: string): string;
// Readings as the window shows them: ü for v, a slash between them.
function nc_shape_reading_display(const readings: string): string;
// One table a path for the whole process, read when first asked for; nil
// when the file cannot be read.
function nc_shape_shared_table(const path: string): TncShapeTable;

implementation

uses
    System.SyncObjs, System.StrUtils, nc_pinyin_parser;

const
    c_rank_none = MaxInt;

var
    g_shared_lock: TCriticalSection;
    g_shared_tables: TObjectDictionary<string, TncShapeTable>;

function nc_is_stroke_keys(const keys: string): Boolean;
var
    ch: Char;
begin
    Result := keys <> '';
    for ch in keys do
        if not CharInSet(ch, ['h', 's', 'p', 'n', 'z']) then
            Exit(False);
end;

function nc_is_component_keys(const keys: string): Boolean;
var
    ch: Char;
    has_vowel: Boolean;

    function splits_from(const position: Integer): Boolean;
    var
        size: Integer;
        piece: string;
    begin
        if position > Length(keys) then Exit(True);
        for size := 1 to 6 do
        begin
            if position + size - 1 > Length(keys) then
            begin
                // The rest begins a syllable still being typed.
                piece := Copy(keys, position, MaxInt);
                Exit(nc_canonical_pinyin_syllable_begins_with(piece));
            end;
            piece := Copy(keys, position, size);
            if nc_is_canonical_pinyin_syllable(piece) and splits_from(position + size) then
                Exit(True);
        end;
        Result := False;
    end;

begin
    Result := False;
    if (keys = '') or (Length(keys) > 36) then Exit;
    has_vowel := False;
    for ch in keys do
    begin
        if not CharInSet(ch, ['a'..'z']) then Exit;
        if CharInSet(ch, ['a', 'e', 'i', 'o', 'u', 'v']) then has_vowel := True;
    end;
    Result := has_vowel and splits_from(1);
end;

function nc_stroke_digits(const keys: string): string;
var
    idx: Integer;
begin
    SetLength(Result, Length(keys));
    for idx := 1 to Length(keys) do
        case keys[idx] of
            'h': Result[idx] := '1';
            's': Result[idx] := '2';
            'p': Result[idx] := '3';
            'n': Result[idx] := '4';
        else
            Result[idx] := '5';
        end;
end;

function nc_shape_reading_display(const readings: string): string;
begin
    Result := StringReplace(StringReplace(Trim(readings), 'v', #$00FC, [rfReplaceAll]),
        ' ', '/', [rfReplaceAll]);
end;

constructor TncShapeTable.Create;
begin
    inherited Create;
    m_by_first_reading := TDictionary<string, TArray<Integer>>.Create;
    m_char_index := TDictionary<string, Integer>.Create;
end;

destructor TncShapeTable.Destroy;
begin
    m_by_first_reading.Free;
    m_char_index.Free;
    inherited Destroy;
end;

// A component's readings with the other spelling of ü that pinyin input takes
// as the same syllable (nc_normalize_umlaut_spelling): the table writes lve
// and nve (略, 虐), typed lue and nue as well, and ju, que, xuan, typed jv,
// qve, xvan as well. An alias, not a rewrite of the keys: nue also reads nu e.
function with_umlaut_spellings(const readings: TArray<string>): TArray<string>;
var
    reading, other: string;
begin
    Result := Copy(readings);
    for reading in readings do
    begin
        other := '';
        if (Length(reading) = 3) and CharInSet(reading[1], ['l', 'n']) and
            (Copy(reading, 2, 2) = 've') then
            other := reading[1] + 'ue'
        else if (Length(reading) >= 2) and CharInSet(reading[1], ['j', 'q', 'x']) and
            (reading[2] = 'u') then
            other := reading[1] + 'v' + Copy(reading, 3, MaxInt);
        if (other <> '') and (IndexStr(other, Result) < 0) then
            Result := Result + [other];
    end;
end;

procedure TncShapeTable.load_from_lines(const lines: TStrings);
var
    idx, char_count_value, decomposition_count, part_idx, reading_idx: Integer;
    line, description, part: string;
    fields, parts: TArray<string>;
    component_ids: TDictionary<string, Integer>;
    pending: TList<TArray<string>>;
    pending_chars: TList<Integer>;
    component_readings: TDictionary<string, TArray<string>>;
    ids: TArray<Integer>;
    readings: TArray<string>;
    buckets: TDictionary<string, TList<Integer>>;
    bucket: TList<Integer>;
    pair: TPair<string, TList<Integer>>;
    known: Boolean;
begin
    m_by_first_reading.Clear;
    SetLength(m_chars, lines.Count);
    SetLength(m_weights, lines.Count);
    SetLength(m_readings, lines.Count);
    SetLength(m_strokes, lines.Count);
    char_count_value := 0;
    component_ids := TDictionary<string, Integer>.Create;
    component_readings := TDictionary<string, TArray<string>>.Create;
    pending := TList<TArray<string>>.Create;
    pending_chars := TList<Integer>.Create;
    buckets := TDictionary<string, TList<Integer>>.Create;
    try
        for idx := 0 to lines.Count - 1 do
        begin
            line := lines[idx];
            if (line = '') or (line[1] = '#') then Continue;
            fields := line.Split([#9]);
            if (fields[0] = 'P') and (Length(fields) >= 3) then
            begin
                component_readings.AddOrSetValue(fields[1], with_umlaut_spellings(
                    fields[2].Split([' '], TStringSplitOptions.ExcludeEmpty)));
                Continue;
            end;
            if (fields[0] <> 'C') or (Length(fields) < 6) or (fields[1] = '') then Continue;
            m_chars[char_count_value] := fields[1];
            m_weights[char_count_value] := StrToIntDef(fields[2], 0);
            m_readings[char_count_value] := fields[3];
            m_strokes[char_count_value] := fields[4];
            if Length(fields) >= 7 then
                for description in fields[6].Split(['|'], TStringSplitOptions.ExcludeEmpty) do
                begin
                    pending.Add(description.Split([' '], TStringSplitOptions.ExcludeEmpty));
                    pending_chars.Add(char_count_value);
                end;
            Inc(char_count_value);
        end;
        SetLength(m_chars, char_count_value);
        SetLength(m_weights, char_count_value);
        SetLength(m_readings, char_count_value);
        SetLength(m_strokes, char_count_value);
        m_char_index.Clear;
        for idx := 0 to char_count_value - 1 do
            m_char_index.TryAdd(m_chars[idx], idx);

        // Components are numbered as the decompositions first use them; one
        // without readings leaves its decomposition out.
        SetLength(m_decomposition_chars, pending.Count);
        SetLength(m_decomposition_parts, pending.Count);
        m_component_readings := nil;
        decomposition_count := 0;
        for idx := 0 to pending.Count - 1 do
        begin
            parts := pending[idx];
            if Length(parts) < 2 then Continue;
            SetLength(ids, Length(parts));
            known := True;
            for part_idx := 0 to High(parts) do
            begin
                part := parts[part_idx];
                if not component_ids.TryGetValue(part, ids[part_idx]) then
                begin
                    if (not component_readings.TryGetValue(part, readings)) or
                        (Length(readings) = 0) then
                    begin
                        known := False;
                        Break;
                    end;
                    ids[part_idx] := Length(m_component_readings);
                    component_ids.Add(part, ids[part_idx]);
                    m_component_readings := m_component_readings + [readings];
                end;
            end;
            if not known then Continue;
            m_decomposition_chars[decomposition_count] := pending_chars[idx];
            m_decomposition_parts[decomposition_count] := Copy(ids);
            for reading_idx := 0 to High(m_component_readings[ids[0]]) do
            begin
                if not buckets.TryGetValue(m_component_readings[ids[0]][reading_idx], bucket) then
                begin
                    bucket := TList<Integer>.Create;
                    buckets.Add(m_component_readings[ids[0]][reading_idx], bucket);
                end;
                bucket.Add(decomposition_count);
            end;
            Inc(decomposition_count);
        end;
        SetLength(m_decomposition_chars, decomposition_count);
        SetLength(m_decomposition_parts, decomposition_count);
        for pair in buckets do
            m_by_first_reading.Add(pair.Key, pair.Value.ToArray);
    finally
        for bucket in buckets.Values do
            bucket.Free;
        buckets.Free;
        pending_chars.Free;
        pending.Free;
        component_readings.Free;
        component_ids.Free;
    end;
end;

function TncShapeTable.load_from_file(const path: string): Boolean;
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
        Result := Length(m_chars) > 0;
    finally
        lines.Free;
    end;
end;

function TncShapeTable.char_count: Integer;
begin
    Result := Length(m_chars);
end;

function TncShapeTable.char_text(const index: Integer): string;
begin
    Result := m_chars[index];
end;

function TncShapeTable.char_strokes(const index: Integer): string;
begin
    Result := m_strokes[index];
end;

function TncShapeTable.stroke_matches(const keys: string; const limit: Integer): TArray<Integer>;
var
    digits, strokes: string;
    variants: TArray<string>;
    ranks: TArray<Integer>;
    idx, position, rank, count: Integer;
    swapped: string;

    function same_class(const a, b: Char): Boolean;
    begin
        Result := (a = b) or (CharInSet(a, ['2', '5']) and CharInSet(b, ['2', '5']));
    end;

    function loosely_begins(const typed, order: string): Boolean;
    var
        at: Integer;
    begin
        if Length(order) < Length(typed) then Exit(False);
        for at := 1 to Length(typed) do
            if not same_class(typed[at], order[at]) then Exit(False);
        Result := True;
    end;

begin
    Result := nil;
    digits := nc_stroke_digits(keys);
    if (digits = '') or (limit <= 0) then Exit;
    SetLength(ranks, Length(m_chars));
    count := 0;
    for idx := 0 to High(m_chars) do
    begin
        strokes := m_strokes[idx];
        ranks[idx] := c_rank_none;
        if (Length(strokes) >= Length(digits)) and
            CompareMem(PChar(strokes), PChar(digits), Length(digits) * SizeOf(Char)) then
        begin
            if Length(strokes) = Length(digits) then ranks[idx] := 0 else ranks[idx] := 1;
            Inc(count);
        end;
    end;
    if count < limit then
    begin
        variants := [digits];
        for position := 1 to Length(digits) - 1 do
            if digits[position] <> digits[position + 1] then
            begin
                swapped := digits;
                swapped[position] := digits[position + 1];
                swapped[position + 1] := digits[position];
                variants := variants + [swapped];
            end;
        for idx := 0 to High(m_chars) do
        begin
            if ranks[idx] <> c_rank_none then Continue;
            strokes := m_strokes[idx];
            for swapped in variants do
                if loosely_begins(swapped, strokes) then
                begin
                    if Length(strokes) = Length(digits) then ranks[idx] := 2 else ranks[idx] := 3;
                    Break;
                end;
        end;
    end;
    count := 0;
    SetLength(Result, limit);
    for rank := 0 to 3 do
        for idx := 0 to High(m_chars) do
            if ranks[idx] = rank then
            begin
                if count >= limit then Break;
                Result[count] := idx;
                Inc(count);
            end;
    SetLength(Result, count);
end;

function TncShapeTable.component_rank(const keys: string; const parts: TArray<Integer>): Integer;

    // The best rank from position of the keys on, with components index on
    // still to read: 0 all read, the last one whole; 1 all read, the last one
    // unfinished; 2 the keys end before the components do.
    function walk(const position, index: Integer): Integer;
    var
        reading, rest: string;
        found: Integer;
    begin
        if position > Length(keys) then
        begin
            if index = Length(parts) then Exit(0);
            Exit(2);
        end;
        if index = Length(parts) then Exit(c_rank_none);
        Result := c_rank_none;
        rest := Copy(keys, position, MaxInt);
        for reading in m_component_readings[parts[index]] do
        begin
            if (Length(reading) <= Length(rest)) and rest.StartsWith(reading) then
                found := walk(position + Length(reading), index + 1)
            else if (Length(reading) > Length(rest)) and reading.StartsWith(rest) then
            begin
                if index = High(parts) then found := 1 else found := 2;
            end
            else
                Continue;
            if found < Result then Result := found;
            if Result = 0 then Exit;
        end;
    end;

begin
    Result := walk(1, 0);
end;

function TncShapeTable.component_matches(const keys: string; const limit: Integer): TArray<Integer>;
var
    ranks: TArray<Integer>;
    pair: TPair<string, TArray<Integer>>;
    decomposition, char_index, rank, idx, count: Integer;
begin
    Result := nil;
    if (keys = '') or (limit <= 0) or (Length(m_chars) = 0) then Exit;
    SetLength(ranks, Length(m_chars));
    for idx := 0 to High(ranks) do
        ranks[idx] := c_rank_none;
    for pair in m_by_first_reading do
    begin
        if not (keys.StartsWith(pair.Key) or pair.Key.StartsWith(keys)) then Continue;
        for decomposition in pair.Value do
        begin
            char_index := m_decomposition_chars[decomposition];
            if ranks[char_index] = 0 then Continue;
            rank := component_rank(keys, m_decomposition_parts[decomposition]);
            if rank < ranks[char_index] then ranks[char_index] := rank;
        end;
    end;
    count := 0;
    SetLength(Result, limit);
    for rank := 0 to 2 do
        for idx := 0 to High(ranks) do
            if ranks[idx] = rank then
            begin
                if count >= limit then Break;
                Result[count] := idx;
                Inc(count);
            end;
    SetLength(Result, count);
end;

function TncShapeTable.candidates(const matches: TArray<Integer>): TncCandidateList;
var
    idx: Integer;
begin
    SetLength(Result, Length(matches));
    for idx := 0 to High(matches) do
    begin
        Result[idx] := Default(TncCandidate);
        Result[idx].text := m_chars[matches[idx]];
        Result[idx].comment := nc_shape_reading_display(m_readings[matches[idx]]);
        Result[idx].source := cs_quick_input;
    end;
end;

function TncShapeTable.find_char(const text: string; out weight: Integer;
    out readings: string): Boolean;
var
    index: Integer;
begin
    weight := 0;
    readings := '';
    Result := m_char_index.TryGetValue(text, index);
    if Result then
    begin
        weight := m_weights[index];
        readings := m_readings[index];
    end;
end;

function nc_shape_shared_table(const path: string): TncShapeTable;
var
    key: string;
    table: TncShapeTable;
begin
    Result := nil;
    if path = '' then Exit;
    key := LowerCase(ExpandFileName(path));
    g_shared_lock.Enter;
    try
        if g_shared_tables.TryGetValue(key, Result) then Exit;
        table := TncShapeTable.Create;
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

initialization
    g_shared_lock := TCriticalSection.Create;
    g_shared_tables := TObjectDictionary<string, TncShapeTable>.Create([doOwnsValues]);

finalization
    g_shared_tables.Free;
    g_shared_lock.Free;

end.
