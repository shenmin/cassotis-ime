unit nc_word_frequency_evidence;

interface

type
    TncWordFrequencyLookup = reference to function(const text: string): Integer;
    TncWordFrequencyEvidence = array[0..5] of Double;

// Corpus support for non-overlapping words, independent of how a lattice
// happened to segment a candidate. Lookup returns 100 * log10(1 + count).
function nc_build_word_frequency_evidence(const text: string;
    const lookup: TncWordFrequencyLookup): TncWordFrequencyEvidence;

// The words of that segmentation, one entry a code point: the code point, the
// word that covers it and the word's score ('' and 0 where none does).
procedure nc_word_frequency_cover(const text: string;
    const lookup: TncWordFrequencyLookup; out chars, words: TArray<string>;
    out scores: TArray<Integer>);

// Where choice differs from first, a word of that segmentation of choice that
// ends in a modal particle (呀 啊 吧 嘛 呗 啦 呢 吗 哦 咯 喽 哟, the traditional
// 嗎 唄 嘍 喲 too) and has more of the text after it, in the place of a word of
// first that does not (first's word under the particle), which the general
// text writes no more often than that word and conversation no more often
// either: how far below it the general text puts it (scores of 100 * log10(1 +
// occurrences): 100 is ten times less often), the largest of such places with
// the two words; -1 where there is none (texts of another length too).
function nc_mid_particle_word_gap(const first, choice: string;
    const general, conversation: TncWordFrequencyLookup;
    out first_word, choice_word: string): Integer;

implementation

uses System.SysUtils, System.Math;

function nc_build_word_frequency_evidence(const text: string;
    const lookup: TncWordFrequencyLookup): TncWordFrequencyEvidence;
var
    offsets, value, covered, segments, minimum: TArray<Integer>;
    idx, count, finish, size, score, proposal, pair_sum, longest: Integer;
begin
    Result := Default(TncWordFrequencyEvidence);
    if (text = '') or not Assigned(lookup) then
        Exit;
    SetLength(offsets, Length(text) + 1);
    count := 0;
    idx := 1;
    while idx <= Length(text) do
    begin
        offsets[count] := idx;
        Inc(count);
        if (text[idx] >= #$D800) and (text[idx] <= #$DBFF) and
            (idx < Length(text)) and (text[idx + 1] >= #$DC00) and
            (text[idx + 1] <= #$DFFF) then
            Inc(idx);
        Inc(idx);
    end;
    offsets[count] := Length(text) + 1;
    SetLength(value, count + 1);
    SetLength(covered, count + 1);
    SetLength(segments, count + 1);
    SetLength(minimum, count + 1);
    pair_sum := 0;
    longest := 0;
    for finish := 1 to count do
    begin
        value[finish] := value[finish - 1];
        covered[finish] := covered[finish - 1];
        segments[finish] := segments[finish - 1];
        minimum[finish] := minimum[finish - 1];
        for size := Min(4, finish) downto 2 do
        begin
            score := Max(0, lookup(Copy(text, offsets[finish - size],
                offsets[finish] - offsets[finish - size])));
            if size = 2 then
                Inc(pair_sum, score);
            if score > 0 then
                longest := Max(longest, size);
            proposal := value[finish - size] + score * size;
            if (score > 0) and (proposal > value[finish]) then
            begin
                value[finish] := proposal;
                covered[finish] := covered[finish - size] + size;
                segments[finish] := segments[finish - size] + 1;
                if segments[finish - size] > 0 then
                    minimum[finish] := Min(minimum[finish - size], score)
                else
                    minimum[finish] := score;
            end;
        end;
    end;
    Result[0] := value[count] / count;
    Result[1] := covered[count] / count;
    Result[2] := minimum[count];
    Result[3] := segments[count] / count;
    Result[4] := longest;
    Result[5] := pair_sum / Max(1, count - 1);
end;

procedure nc_word_frequency_cover(const text: string;
    const lookup: TncWordFrequencyLookup; out chars, words: TArray<string>;
    out scores: TArray<Integer>);
var
    offsets, value, taken, word_score: TArray<Integer>;
    idx, count, finish, size, score, proposal: Integer;
    word: string;
begin
    chars := nil;
    words := nil;
    scores := nil;
    if text = '' then
        Exit;
    SetLength(offsets, Length(text) + 1);
    count := 0;
    idx := 1;
    while idx <= Length(text) do
    begin
        offsets[count] := idx;
        Inc(count);
        if (text[idx] >= #$D800) and (text[idx] <= #$DBFF) and
            (idx < Length(text)) and (text[idx + 1] >= #$DC00) and
            (text[idx + 1] <= #$DFFF) then
            Inc(idx);
        Inc(idx);
    end;
    offsets[count] := Length(text) + 1;
    SetLength(chars, count);
    SetLength(words, count);
    SetLength(scores, count);
    for idx := 0 to count - 1 do
        chars[idx] := Copy(text, offsets[idx], offsets[idx + 1] - offsets[idx]);
    if not Assigned(lookup) then
        Exit;
    // The segmentation of nc_build_word_frequency_evidence, with the size of
    // the word that ends at each place (0: the character stands alone).
    SetLength(value, count + 1);
    SetLength(taken, count + 1);
    SetLength(word_score, count + 1);
    for finish := 1 to count do
    begin
        value[finish] := value[finish - 1];
        for size := Min(4, finish) downto 2 do
        begin
            score := Max(0, lookup(Copy(text, offsets[finish - size],
                offsets[finish] - offsets[finish - size])));
            proposal := value[finish - size] + score * size;
            if (score > 0) and (proposal > value[finish]) then
            begin
                value[finish] := proposal;
                taken[finish] := size;
                word_score[finish] := score;
            end;
        end;
    end;
    finish := count;
    while finish > 0 do
    begin
        size := taken[finish];
        if size = 0 then
        begin
            Dec(finish);
            Continue;
        end;
        word := Copy(text, offsets[finish - size],
            offsets[finish] - offsets[finish - size]);
        for idx := finish - size to finish - 1 do
        begin
            words[idx] := word;
            scores[idx] := word_score[finish];
        end;
        Dec(finish, size);
    end;
end;

// 呀 啊 吧 嘛 呗 啦 呢 吗 哦 咯 喽 哟, and 嗎 唄 嘍 喲 of the traditional variant.
function nc_ends_in_modal_particle(const word: string): Boolean;
begin
    Result := False;
    if word <> '' then
        case Ord(word[Length(word)]) of
            $5440, $554A, $5427, $561B, $5457, $5566, $5462, $5417, $54E6, $54AF,
            $55BD, $54DF, $55CE, $5504, $560D, $55B2:
                Result := True;
        end;
end;

function nc_mid_particle_word_gap(const first, choice: string;
    const general, conversation: TncWordFrequencyLookup;
    out first_word, choice_word: string): Integer;
var
    first_chars, first_words, choice_chars, choice_words: TArray<string>;
    first_scores, choice_scores: TArray<Integer>;
    start, finish, pos, gap: Integer;
    spelled: string;
    differs: Boolean;
begin
    Result := -1;
    first_word := '';
    choice_word := '';
    if not Assigned(general) or not Assigned(conversation) then
        Exit;
    nc_word_frequency_cover(first, general, first_chars, first_words, first_scores);
    nc_word_frequency_cover(choice, general, choice_chars, choice_words, choice_scores);
    if (Length(first_chars) = 0) or (Length(first_chars) <> Length(choice_chars)) then
        Exit;
    start := 0;
    while start < Length(choice_chars) do
    begin
        if choice_scores[start] <= 0 then
        begin
            Inc(start);
            Continue;
        end;
        // The word that begins here: as many code points as spell it.
        finish := start;
        spelled := choice_chars[start];
        differs := first_chars[start] <> choice_chars[start];
        while (Length(spelled) < Length(choice_words[start])) and
            (finish + 1 < Length(choice_chars)) do
        begin
            Inc(finish);
            spelled := spelled + choice_chars[finish];
            differs := differs or (first_chars[finish] <> choice_chars[finish]);
        end;
        pos := finish;
        if differs and (pos < High(choice_chars)) and
            nc_ends_in_modal_particle(choice_words[start]) and
            (first_scores[pos] > 0) and not nc_ends_in_modal_particle(first_words[pos]) then
        begin
            gap := first_scores[pos] - choice_scores[pos];
            if (gap >= 0) and (gap > Result) and
                (conversation(choice_words[pos]) <= conversation(first_words[pos])) then
            begin
                Result := gap;
                first_word := first_words[pos];
                choice_word := choice_words[pos];
            end;
        end;
        start := finish + 1;
    end;
end;

end.
