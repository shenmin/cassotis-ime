unit nc_quick_input;

interface

uses
    System.SysUtils, nc_types;

type
    // qik_address: an e-mail address or a URL kept as typed (nc_address_input).
    // qik_strokes and qik_components: a character typed by its strokes or its
    // components after u (nc_shape_input).
    TncQuickInputKind = (qik_none, qik_symbols, qik_number, qik_date_alias,
        qik_symbol_prefix, qik_literal, qik_address, qik_strokes, qik_components);
    TncQuickInputState = record
        // Retain the Shift entry while editing an invalid command back to valid.
        explicit_entry: Boolean;
        explicit_mode: Boolean;
        kind: TncQuickInputKind;
        generated: TncCandidateList;
        pending_commit: Boolean;
        // An address of the document before the input, which the input goes
        // on with (123456@ before gmail): it is not committed again.
        address_before: string;
        // The address began at a dot after letters that read as no pinyin,
        // right after an @ of the document (@ gmail .).
        address_after_at: Boolean;
        // English letters and the period kept after them (dot. before
        // tang@gmail.com): typed on as an address until committed.
        address_after_word: Boolean;
        procedure clear;
        function exclusive: Boolean;
    end;

const
    c_quick_input_max_length = 40;

function nc_quick_input_kind(const text: string; const scheme: TncPinyinInputScheme;
    const explicit_mode: Boolean = False): TncQuickInputKind;
// The menu of u (the command empty): six symbol categories, the date, time
// and weekday on one page (urq), and the strokes (ubh) and the components
// (ucz) of a character. urq gives the date, then the time and the weekday;
// the alias rq of full pinyin the date alone.
function nc_quick_input_candidates(const text: string; const traditional: Boolean;
    const timestamp: TDateTime): TncCandidateList;
// The keys of a character's strokes or components after u (or uu), without
// the command ubh or ucz before them: uhs and ubhhs both give hs.
function nc_shape_input_keys(const text: string): string;
// The page of ubh or ucz before any key: the five strokes as the characters
// of one stroke, their keys beside them, and characters by the readings of
// their components. They commit as any character of the page does.
function nc_shape_input_guide(const strokes: Boolean; const traditional: Boolean): TncCandidateList;
// The address as typed, then its completions.
function nc_quick_address_candidates(const text: string;
    const completions: TArray<string>): TncCandidateList;
function nc_quick_number_key(const key_code: Word; const state: TncKeyState;
    out ch: Char): Boolean;
function nc_symbol_panel_title(const traditional: Boolean): string;
function nc_quick_input_command(const text: string): string;
function nc_quick_input_commit(const query: string; const candidate: TncCandidate;
    const previous: TncCandidateList; const traditional: Boolean;
    const timestamp: TDateTime): string;
procedure nc_insert_quick_candidates(var candidates: TncCandidateList;
    var sources: TArray<Integer>; const additions: TncCandidateList);

implementation

uses
    System.Math, Winapi.Windows, nc_address_input, nc_shape_input;

procedure TncQuickInputState.clear;
begin
    Self := Default(TncQuickInputState);
end;

function TncQuickInputState.exclusive: Boolean;
begin
    Result := kind in [qik_symbols, qik_number, qik_symbol_prefix, qik_literal, qik_address,
        qik_strokes, qik_components];
end;

const
    // The commands of strokes and components (笔画, 拆字). No stroke key is
    // b and no syllable begins cz, so the keys after u never begin so.
    c_stroke_command = 'bh';
    c_component_command = 'cz';

function nc_symbol_panel_title(const traditional: Boolean): string;
begin
    if traditional then Result := '符號大全' else Result := '符号大全';
end;

function nc_quick_input_command(const text: string): string;
begin
    Result := LowerCase(text);
    if (Result <> '') and (Result[1] = 'u') then Delete(Result, 1, 1);
    if (Result <> '') and (Result[1] = 'u') then Delete(Result, 1, 1);
end;

function nc_shape_input_keys(const text: string): string;
begin
    Result := nc_quick_input_command(text);
    if Result.StartsWith(c_stroke_command) or Result.StartsWith(c_component_command) then
        Delete(Result, 1, 2);
end;

function nc_shape_input_guide(const strokes: Boolean; const traditional: Boolean): TncCandidateList;

    procedure add(const text, comment: string);
    var item: TncCandidate;
    begin
        item := Default(TncCandidate);
        item.text := text;
        item.comment := comment;
        item.source := cs_quick_input;
        Result := Result + [item];
    end;

begin
    Result := nil;
    if strokes then
    begin
        if traditional then
        begin
            add('一', '橫 h'); add('丨', '豎 s'); add('丿', '撇 p'); add('丶', '點 n'); add('乙', '折 z');
        end
        else
        begin
            add('一', '横 h'); add('丨', '竖 s'); add('丿', '撇 p'); add('丶', '点 n'); add('乙', '折 z');
        end;
    end
    else
    begin
        // Each is the first character its keys give, in both variants.
        add('明', 'riyue'); add('好', 'nvzi'); add('森', 'mumumu');
        add('品', 'koukoukou'); add('犇', 'niuniuniu');
    end;
end;

function nc_quick_input_kind(const text: string; const scheme: TncPinyinInputScheme;
    const explicit_mode: Boolean): TncQuickInputKind;
var key: string; idx: Integer; shape: Boolean;
begin
    Result := qik_none;
    // In every scheme: the keys that begin an address read as no syllable.
    if nc_is_address_input(text) then Exit(qik_address);
    if (text = '') or ((scheme <> pis_full_pinyin) and not explicit_mode) then Exit;
    case text[1] of
        'u', 'U':
            begin
                key := nc_quick_input_command(text);
                if (key = '') or (key = 'fh') or (key = 'xh') or
                    (key = 'sx') or (key = 'jt') or (key = 'dw') or
                    (key = 'bd') or (key = 'rq') or (key = 'sj') or
                    (key = 'xq') then Exit(qik_symbols);
                // ubh and ucz, from the menu or typed, and the keys after
                // them; in every scheme, as the other commands.
                if key.StartsWith(c_stroke_command) and
                    ((Length(key) = 2) or nc_is_stroke_keys(Copy(key, 3, MaxInt))) then
                    Exit(qik_strokes);
                if key.StartsWith(c_component_command) and
                    ((Length(key) = 2) or nc_is_component_keys(Copy(key, 3, MaxInt))) then
                    Exit(qik_components);
                // Strokes (h s p n z) have no vowel, the readings of
                // components always one, and no pinyin begins with u: us is
                // 竖 now, usx still the command. Double pinyin reads u as an
                // initial, and Shift+U before a letter still decodes so
                // (Uh is shang in Xiaohe): there strokes and components
                // follow Uu, the menu.
                shape := (scheme = pis_full_pinyin) or
                    ((Length(text) >= 2) and CharInSet(text[2], ['u', 'U']));
                if shape and nc_is_stroke_keys(key) then Exit(qik_strokes);
                if (scheme = pis_full_pinyin) and (Length(key) = 1) and
                    CharInSet(key[1], ['f', 'x', 's',
                    'j', 'd', 'b', 'r', 'c']) then Exit(qik_symbol_prefix);
                if shape and nc_is_component_keys(key) then Exit(qik_components);
            end;
        'i', 'I', 'v', 'V':
            begin
                // Partial numeric input must still accept digits, but ordinary
                // English abbreviations such as id/vip use the normal fallback.
                for idx := 2 to Length(text) do
                    if not CharInSet(text[idx], ['0'..'9', '.', '-']) then Exit;
                Exit(qik_number);
            end;
    end;
    if (scheme = pis_full_pinyin) and
        ((text = 'rq') or (text = 'sj') or (text = 'xq')) then
        Result := qik_date_alias;
end;

function nc_quick_number_key(const key_code: Word; const state: TncKeyState;
    out ch: Char): Boolean;
begin
    ch := #0;
    Result := False;
    if state.ctrl_down or state.alt_down or state.shift_down then Exit;
    case key_code of
        Ord('0')..Ord('9'): ch := Char(key_code);
        VK_NUMPAD0..VK_NUMPAD9: ch := Char(Ord('0') + key_code - VK_NUMPAD0);
        VK_OEM_PERIOD, VK_DECIMAL: ch := '.';
        VK_OEM_MINUS, VK_SUBTRACT: ch := '-';
    end;
    Result := ch <> #0;
end;

function chinese_integer(const digits: string; const financial,
    traditional: Boolean): string;
var
    alphabet, units: string;
    groups: array[0..3] of string;
    group, idx, n, power, group_index, group_count: Integer;
    pending_zero: Boolean;
    piece, significant: string;
begin
    alphabet := '零一二三四五六七八九';
    units := '十百千';
    groups[0] := ''; groups[1] := '万'; groups[2] := '亿'; groups[3] := '万';
    if traditional then
    begin
        groups[1] := '萬'; groups[2] := '億'; groups[3] := '兆';
    end;
    if financial then
    begin
        alphabet := '零壹贰叁肆伍陆柒捌玖';
        if traditional then alphabet := '零壹貳參肆伍陸柒捌玖';
        units := '拾佰仟';
    end;
    significant := digits;
    while (Length(significant) > 1) and (significant[1] = '0') do
        Delete(significant, 1, 1);
    if significant = '0' then Exit(alphabet[1]);
    Result := '';
    pending_zero := False;
    group_count := (Length(significant) + 3) div 4;
    for group_index := group_count - 1 downto 0 do
    begin
        idx := Length(significant) - group_index * 4;
        piece := Copy(significant, Max(1, idx - 3), Min(4, idx));
        group := StrToInt(piece);
        if group = 0 then
        begin
            // The upper two groups share one yi, even when its lower group is zero.
            if not traditional and (group_index = 2) and (group_count = 4) then
                Result := Result + groups[2];
            pending_zero := Result <> '';
            Continue;
        end;
        if (Result <> '') and (pending_zero or (group < 1000)) then
            Result := Result + alphabet[1];
        pending_zero := False;
        for idx := 1 to Length(piece) do
        begin
            n := Ord(piece[idx]) - Ord('0');
            power := Length(piece) - idx;
            if n = 0 then
            begin
                pending_zero := Result <> '';
                Continue;
            end;
            if pending_zero and (Result <> '') and (Result[Length(Result)] <> alphabet[1]) then
                Result := Result + alphabet[1];
            pending_zero := False;
            if not ((not financial) and (Result = '') and (n = 1) and (power = 1)) then
                Result := Result + alphabet[n + 1];
            if power > 0 then Result := Result + units[power];
        end;
        Result := Result + groups[group_index];
        pending_zero := False;
    end;
end;

function nc_quick_input_candidates(const text: string; const traditional: Boolean;
    const timestamp: TDateTime): TncCandidateList;
var
    key, body, integer_part, fraction, lower_text, upper_text, money,
        negative, upper_digits, lower_digits, decimal_point, digit_text: string;
    idx, dot, digit, jiao, fen: Integer;
    year, month, day: Word;
    all_zero, negative_input: Boolean;

    procedure add(const value: string);
    var item: TncCandidate; existing: TncCandidate;
    begin
        if value = '' then Exit;
        for existing in Result do
            if existing.text = value then Exit;
        item := Default(TncCandidate);
        item.text := value;
        item.source := cs_quick_input;
        Result := Result + [item];
    end;

    procedure symbols(const values: string);
    var value: string;
    begin
        for value in values.Split(['|']) do add(value);
    end;

    procedure dates;
    begin
        DecodeDate(timestamp, year, month, day);
        add(Format('%d年%d月%d日', [year, month, day]));
        add(FormatDateTime('yyyy-mm-dd', timestamp));
        add(FormatDateTime('yyyy"/"mm"/"dd', timestamp));
    end;

    procedure times;
    begin
        add(FormatDateTime('hh":"nn":"ss', timestamp));
        add(FormatDateTime('yyyy-mm-dd hh":"nn":"ss', timestamp));
    end;

    procedure weekdays;
    var names: string;
    begin
        names := '日一二三四五六';
        add('星期' + names[DayOfWeek(timestamp)]);
        if traditional then add('週' + names[DayOfWeek(timestamp)])
        else add('周' + names[DayOfWeek(timestamp)]);
    end;

    procedure set_comment(const index: Integer; const simplified, traditional_text: string);
    begin
        if traditional then Result[index].comment := traditional_text
        else Result[index].comment := simplified;
    end;

begin
    Result := nil;
    if nc_is_address_input(text) then
        Exit(nc_quick_address_candidates(text, nc_address_input_completions(text)));
    if (text = '') or (Length(text) > c_quick_input_max_length) then Exit;
    key := nc_quick_input_command(text);
    if key = '' then
    begin
        // Nine entries, a page of the default size: usj and uxq are still
        // typed, their pages being part of urq's.
        for body in ['fh', 'xh', 'sx', 'jt', 'dw', 'bd', 'rq', c_stroke_command,
            c_component_command] do
            add('u' + body);
        set_comment(0, '特殊符号', '特殊符號'); set_comment(1, '数字序号', '數字序號');
        set_comment(2, '数学符号', '數學符號'); set_comment(3, '箭头', '箭頭');
        set_comment(4, '单位', '單位'); set_comment(5, '标点', '標點');
        set_comment(6, '日期时间', '日期時間');
        set_comment(7, '笔画', '筆畫'); set_comment(8, '拆字', '拆字');
    end
    else if key = 'fh' then
        symbols('★|☆|●|○|◆|◇|■|□|▲|△|▼|▽|✓|✗|√|×|※|∞|©|®|™|…|§|¶|·|◎|⊙|⊕|⊗')
    else if key = 'xh' then
        symbols('①|②|③|④|⑤|⑥|⑦|⑧|⑨|⑩|⑪|⑫|⑬|⑭|⑮|⑯|⑰|⑱|⑲|⑳|一、|二、|三、|四、|五、|六、|七、|八、|九、|十、|Ⅰ|Ⅱ|Ⅲ|Ⅳ|Ⅴ|Ⅵ|Ⅶ|Ⅷ|Ⅸ|Ⅹ')
    else if key = 'sx' then
        symbols('±|×|÷|≠|≈|≡|≤|≥|∞|√|∑|∏|∫|∂|∆|∇|∈|∉|⊂|⊆|∪|∩|∅|∀|∃|∴|∵|∠|⊥|∥|°|π|²|³')
    else if key = 'jt' then
        symbols('←|→|↑|↓|↔|↕|↖|↗|↙|↘|⇐|⇒|⇔|⇑|⇓|↩|↪')
    else if key = 'dw' then
        symbols('℃|℉|°|‰|％|㎡|㎥|㎜|㎝|㎞|㎎|㎏|μm|mL|kWh|Ω|μ|￥|€|£|¢')
    else if key = 'bd' then
        symbols('，|。|、|；|：|？|！|“|”|‘|’|（|）|《|》|〈|〉|【|】|〔|〕|「|」|『|』|…|—|·')
    else if key = 'rq' then
    begin
        dates;
        // urq is the menu's page of the date and the time; the alias rq
        // adds the date alone to pinyin's page.
        if CharInSet(text[1], ['u', 'U']) then
        begin
            times;
            weekdays;
        end;
    end
    else if key = 'sj' then
        times
    else if key = 'xq' then
        weekdays
    else if CharInSet(text[1], ['i', 'I', 'v', 'V']) then
    begin
        body := Copy(text, 2, MaxInt);
        if body = '' then
        begin
            add(text);
            Result[0].comment := '输入数字；a/b/c/d 选词';
            if traditional then Result[0].comment := '輸入數字；a/b/c/d 選詞';
            Exit;
        end;
        negative_input := body[1] = '-';
        if negative_input then Delete(body, 1, 1);
        if body = '' then Exit;
        dot := 0;
        all_zero := True;
        for idx := 1 to Length(body) do
            if body[idx] = '.' then
            begin
                if dot <> 0 then Exit;
                dot := idx;
            end
            else
            begin
                if not CharInSet(body[idx], ['0'..'9']) then Exit;
                all_zero := all_zero and (body[idx] = '0');
            end;
        if dot = 0 then
        begin
            integer_part := body;
            fraction := '';
        end
        else
        begin
            if (dot = 1) or (dot = Length(body)) then Exit;
            integer_part := Copy(body, 1, dot - 1);
            fraction := Copy(body, dot + 1, MaxInt);
        end;
        // String arithmetic: never round money or pass it through floating point.
        if (Length(integer_part) > 16) or (Length(fraction) > 8) then Exit;
        negative := '';
        if negative_input and not all_zero then
            if traditional then negative := '負' else negative := '负';
        lower_digits := '零一二三四五六七八九';
        upper_digits := '零壹贰叁肆伍陆柒捌玖';
        decimal_point := '点';
        if traditional then
        begin
            upper_digits := '零壹貳參肆伍陸柒捌玖';
            decimal_point := '點';
        end;
        lower_text := negative + chinese_integer(integer_part, False, traditional);
        upper_text := negative + chinese_integer(integer_part, True, traditional);
        money := upper_text + '元';
        if fraction <> '' then
        begin
            lower_text := lower_text + decimal_point;
            upper_text := upper_text + decimal_point;
            for idx := 1 to Length(fraction) do
            begin
                digit := Ord(fraction[idx]) - Ord('0');
                lower_text := lower_text + lower_digits[digit + 1];
                upper_text := upper_text + upper_digits[digit + 1];
            end;
        end;
        add(lower_text);
        add(upper_text);
        if Length(fraction) <= 2 then
        begin
            jiao := 0; fen := 0;
            if Length(fraction) >= 1 then jiao := Ord(fraction[1]) - Ord('0');
            if Length(fraction) = 2 then fen := Ord(fraction[2]) - Ord('0');
            if (jiao = 0) and (fen = 0) then money := money + '整'
            else
            begin
                if chinese_integer(integer_part, True, traditional) = '零' then
                    money := negative;
                if jiao > 0 then money := money + upper_digits[jiao + 1] + '角'
                else if (money <> '') and (money <> negative) then money := money + '零';
                if fen > 0 then money := money + upper_digits[fen + 1] + '分'
                else money := money + '整';
            end;
            add(money);
        end;
        if fraction = '' then
        begin
            digit_text := negative;
            lower_digits := '〇一二三四五六七八九';
            for idx := 1 to Length(integer_part) do
                digit_text := digit_text + lower_digits[Ord(integer_part[idx]) - Ord('0') + 1];
            add(digit_text);
        end;
    end;
end;

function nc_quick_address_candidates(const text: string;
    const completions: TArray<string>): TncCandidateList;
var
    values: TArray<string>;
    value: string;
    existing, item: TncCandidate;
    seen: Boolean;
begin
    Result := nil;
    values := [text] + completions;
    for value in values do
    begin
        if value = '' then Continue;
        seen := False;
        for existing in Result do
            if existing.text = value then seen := True;
        if seen then Continue;
        item := Default(TncCandidate);
        item.text := value;
        item.source := cs_quick_input;
        Result := Result + [item];
    end;
end;

function nc_quick_input_commit(const query: string; const candidate: TncCandidate;
    const previous: TncCandidateList; const traditional: Boolean;
    const timestamp: TDateTime): string;
var key: string; idx: Integer; refreshed: TncCandidateList;
begin
    Result := candidate.text;
    if candidate.source <> cs_quick_input then Exit;
    key := nc_quick_input_command(query);
    if (key <> 'rq') and (key <> 'sj') and (key <> 'xq') then Exit;
    refreshed := nc_quick_input_candidates(query, traditional, timestamp);
    for idx := 0 to Min(High(previous), High(refreshed)) do
        if previous[idx].text = candidate.text then Exit(refreshed[idx].text);
end;

procedure nc_insert_quick_candidates(var candidates: TncCandidateList;
    var sources: TArray<Integer>; const additions: TncCandidateList);
var idx, at: Integer;
begin
    if Length(additions) = 0 then Exit;
    for idx := 0 to High(candidates) do
        if candidates[idx].source = cs_quick_input then Exit;
    at := Min(2, Length(candidates));
    Insert(additions, candidates, at);
    for idx := 0 to High(additions) do Insert(-1, sources, at);
end;

end.
