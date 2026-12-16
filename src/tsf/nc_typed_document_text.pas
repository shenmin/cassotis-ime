unit nc_typed_document_text;

{ What the keys the input method lets through type into the document. In an
  application whose text the text service cannot read (EditPlus, a terminal)
  the engine's context is its own commits, and digits typed straight into the
  document were none of it: 24 then xiaoshi gave the input no context (the
  user, 2026-12-15), where after 24 the model writes 小时. The text service
  keeps the characters such keys produce and hands them to the host before the
  next key it asks about; the engine appends them to its session context
  (TncEngine.note_document_typed_text). A key that moves the caret or changes
  the text in a way no character tells ends what is known (c_typed_break: the
  arrows, Home, End, the page keys, Delete, Tab, and Ctrl, Alt or Win with a
  key), Backspace takes the last character back (c_typed_backspace when it
  reaches text the engine committed) and Enter ends the line. A click goes
  unseen where the application tells no edit; where it does, the text service
  breaks the context itself. }

interface

uses
    Winapi.Windows, nc_types;

const
    c_typed_break = #1;
    c_typed_backspace = #8;
    c_typed_max_length = 64;

type
    TncTypedDocumentText = record
    private
        m_text: string;
        m_tested_key: Word;
        m_tested: Boolean;
        procedure append(const value: Char);
    public
        procedure clear;
        { A key: passed when the input method did not take it and no
          composition is open. translated_char is the character the key types
          (#0 for none); from_test tells OnTestKeyDown's call from OnKeyDown's,
          which sees the same key again when the application asks both. }
        procedure observe(const key_code: Word; const state: TncKeyState;
            const win_down: Boolean; const translated_char: Char;
            const from_test, passed: Boolean);
        procedure break_context;
        function pending: Boolean;
        function take: string;
        property text: string read m_text;
    end;

implementation

procedure TncTypedDocumentText.clear;
begin
    m_text := '';
    m_tested := False;
    m_tested_key := 0;
end;

procedure TncTypedDocumentText.append(const value: Char);
begin
    m_text := m_text + value;
    // More than this many characters since the last break: the engine's
    // context is the typed text alone, and what came before it no longer
    // matters, a break or a Backspace among it neither.
    if Length(m_text) > c_typed_max_length then
        m_text := Copy(m_text, Length(m_text) - c_typed_max_length + 1, c_typed_max_length);
end;

procedure TncTypedDocumentText.break_context;
begin
    // Whatever came before is stale: the break alone is left to tell.
    m_text := c_typed_break;
end;

procedure TncTypedDocumentText.observe(const key_code: Word;
    const state: TncKeyState; const win_down: Boolean;
    const translated_char: Char; const from_test, passed: Boolean);
var
    last: Char;
begin
    if from_test then
    begin
        m_tested := passed;
        m_tested_key := key_code;
        if not passed then
            Exit;
    end
    else
    begin
        if m_tested and (m_tested_key = key_code) then
        begin
            m_tested := False;
            Exit;
        end;
        m_tested := False;
        if not passed then
            Exit;
    end;
    case key_code of
        VK_SHIFT, VK_CONTROL, VK_MENU, VK_LSHIFT, VK_RSHIFT, VK_LCONTROL,
        VK_RCONTROL, VK_LMENU, VK_RMENU, VK_LWIN, VK_RWIN, VK_CAPITAL,
        VK_NUMLOCK, VK_SCROLL, VK_ESCAPE, VK_F1..VK_F24, VK_PAUSE, VK_SNAPSHOT,
        VK_APPS, VK_PROCESSKEY, VK_PACKET:
            Exit;
    end;
    // AltGr is Ctrl+Alt and types characters on some layouts.
    if (win_down or state.ctrl_down or state.alt_down) and
        not (state.ctrl_down and state.alt_down and (translated_char >= ' ')) then
    begin
        break_context;
        Exit;
    end;
    case key_code of
        VK_BACK:
            begin
                if m_text <> '' then
                    last := m_text[Length(m_text)]
                else
                    last := #0;
                if (last <> #0) and (last <> c_typed_break) and (last <> c_typed_backspace) then
                    Delete(m_text, Length(m_text), 1)
                else
                    append(c_typed_backspace);
                Exit;
            end;
        VK_RETURN:
            begin
                append(#10);
                Exit;
            end;
        VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN, VK_HOME, VK_END, VK_PRIOR, VK_NEXT,
        VK_DELETE, VK_INSERT, VK_TAB, VK_CLEAR:
            begin
                break_context;
                Exit;
            end;
    end;
    if (translated_char >= ' ') and (translated_char <> #127) then
        append(translated_char);
end;

function TncTypedDocumentText.pending: Boolean;
begin
    Result := m_text <> '';
end;

function TncTypedDocumentText.take: string;
begin
    Result := m_text;
    m_text := '';
end;

end.
