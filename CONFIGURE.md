# Configuration Guide (`cassotis_ime.ini`)

English | [简体中文](CONFIGURE.CN.md)

This document explains all `cassotis_ime.ini` options: meaning, valid values, defaults, and examples.
Source of truth in code: `src/common/nc_config.pas`, `src/common/nc_types.pas`.

## Config File Location

Default path:

```
%LOCALAPPDATA%\CassotisIme\cassotis_ime.ini
```

Notes:

- The file is created automatically with defaults on first run.
- If an older config is found at legacy locations (next to the host executable, or under `config\`), it is migrated automatically.
- The `[log]` section's `log_path` field is the only path that is not resolved relative to the host executable directory — use an absolute path or leave it as the default.

---

## `[meta]`

| Key | Meaning | Allowed values | Default | Notes |
| --- | --- | --- | --- | --- |
| `version` | Config schema version | Integer | `16` | Internal migration marker. Updated automatically on save. Do not edit manually. |

---

## `[engine]`

| Key | Meaning | Allowed values | Default | Example | Notes |
| --- | --- | --- | --- | --- | --- |
| `input_mode` | Initial input mode | `0` = Chinese, `1` = English | `0` | `input_mode=0` | Any value other than `1` defaults to Chinese. Can be toggled at runtime with the Shift key. |
| `pinyin_scheme` | Pinyin input scheme | `full-pinyin` / `microsoft-shuangpin` / `xiaohe-shuangpin` / `ziranma-shuangpin` / `sogou-shuangpin` / `ziguang-shuangpin` / `pinyinjiajia-shuangpin` / `zhinengabc-shuangpin` | `full-pinyin` | `pinyin_scheme=microsoft-shuangpin` | Selects Full Pinyin or one of seven Double Pinyin layouts. Unknown values fall back to Full Pinyin. |
| `wubi_mixed` | Wubi mixed input | `true` / `false` | `false` | `wubi_mixed=true` | Wubi 86 codes and Full Pinyin typed in one mode; `pinyin_scheme` is read as Full Pinyin meanwhile. Simplified only: together with `variant=traditional` in `[dictionary]` the scheme wins and the variant goes back to simplified. Also under Settings > General > Input > Input scheme (五笔混输（86）). |
| `wubi_context_order` | Order a Wubi code's entries by the context | `true` / `false` | `true` | `wubi_context_order=false` | In the Wubi mixed scheme only: after a context the language model puts the entry that fits it best first, the others keep the table's order; off, the table's order always. The check box beside the input scheme in the settings. |
| `wubi_auto_commit` | Wubi automatic commits | `true` / `false` | `true` | `wubi_auto_commit=false` | In the Wubi mixed scheme only: a code of four keys with one entry commits itself, and the key after four keys commits the code's first entry. Off, a code commits with Space, a digit or a mark, and keys beyond four go on in the composition, so that an English word can be typed in Chinese mode (bitcoin, whose bitc is the code of one rare character). Settings > Keys > Candidate keys (五笔上屏). |
| `tab_memory` | Remember what was typed | `true` / `false` | `true` | `tab_memory=false` | Two or three characters with the character behind them, typed twice, are kept in the user dictionary and counted from then on; where the same characters went on with the same character three times or more, and in at least half of the times they went on at all, the completion area offers that character the next time, with what follows it the same way. Text typed once is not written to disk (it stays in memory for the session, to recognise the second time); letters, digits and punctuation are not recorded. Off, nothing is recorded and nothing recorded is used; clearing the user dictionary clears this as well. The check box beside the completion key under Settings > Keys > One-key completion (记住打过的话). |
| `emoji_candidates` | Emoji in the candidates | `true` / `false` | `true` | `emoji_candidates=false` | On, a word that has an emoji is followed on the candidate page by its emoji, at most two a page; a word that is the only one with an emoji on its page may take two. The emoji come from the Chinese annotations of Unicode CLDR, and only those the system's emoji font can draw are shown; choosing one commits the emoji alone and teaches nothing. Simplified and traditional alike; not on Wubi codes, quick input or English. The check box under Settings > General > Input (候选中显示 Emoji 表情). |
| `full_width_mode` | Full-width output | `true` / `false` | `false` | `full_width_mode=false` | When enabled, ASCII characters are mapped to full-width forms. Toggle at runtime with Shift+Space. |
| `punctuation_full_width` | Chinese punctuation style | `true` / `false` | `true` | `punctuation_full_width=true` | Uses Chinese punctuation, except for the half-width symbols in `[punctuation]`. Toggle at runtime with Ctrl+Period. |
| `decimal_period_after_digit` | Decimal point after consecutively typed digits | `true` / `false` | `true` | `decimal_period_after_digit=true` | In Chinese punctuation mode, pressing the period key immediately after typing a digit produces `.` rather than `。`. Existing or pasted text is not considered; moving the caret or pressing another key cancels the conversion. The checkbox is disabled in English punctuation mode without clearing the saved preference. |
| `debug` | Debug mode | `0` / `1` | `0` | `debug=1` | Shows candidate scores and path info in the candidate window. |

> **Note:** Candidate count, candidate appearance, and shortcuts can be changed in Settings. Shortcut values are stored in `[shortcuts]`.

In Settings > General, edit **保持半角的符号** (symbols to keep in ASCII), or select **Markdown 预设** (Markdown preset) or **标准中文标点** (standard Chinese punctuation). The default preset keeps these symbols in ASCII while commas, periods, question marks, exclamation marks, parentheses and quotation marks retain their Chinese forms, and the backslash gives the enumeration comma `、`:

```text
-#*+_=`~[]<>|@
```

The list is inactive and cannot be edited in English punctuation or full-width input mode, but its saved value is preserved. Candidate paging, completion and Pinyin separator shortcuts still take precedence during composition.

Double Pinyin follows these rules:

- Changing the scheme takes effect immediately and clears any active composition to avoid mixing layouts.
- Candidate lookup and user learning use decoded canonical Full Pinyin, so all Pinyin schemes share ranking and user data.
- The candidate window shows the typed keys by default. With a Double Pinyin scheme selected under Settings > General, the **双拼显示全拼音节** check box beside the scheme list shows the decoded syllables instead: in Xiaohe, `svj` shows `sui j`, and `sui ji` once `i` is typed. An invalid pair stays as typed and is marked red.
- Backspace still deletes one key at a time, and Enter still commits the typed keys rather than the expanded Full Pinyin.
- An apostrophe explicitly separates syllables. In Microsoft, Sogou, and Ziguang Double Pinyin, semicolon represents the `ing` final only as the second key of a pair; elsewhere it remains punctuation.
- Zhineng ABC Double Pinyin puts `zh`, `ch`, and `sh` on `a`, `e`, and `v`, and every zero-initial syllable begins with `o` (`ol` = ai, `or` = er). `üe` shares the `m` key with `ue` (`lm` = lüe, `lv` = lü).
- The status widget uses `拼`, `微`, `鹤`, `自`, `搜`, `紫`, `加`, and `智` for Full Pinyin, Microsoft, Xiaohe, Ziranma, Sogou, Ziguang, Pinyin Jiajia, and Zhineng ABC respectively, and `五` for Wubi mixed input.

Wubi mixed input follows these rules:

- The code table is SUN Haifeng's Wubi 86 table, kept apart as `wubi86_table.txt` in the base dictionary folder and loaded only in this scheme; the Pinyin dictionaries and the other schemes are not affected.
- Letters that read as no Full Pinyin show Wubi entries only; with one to three keys, the first entry of each code one key longer follows, with that key. A code of four keys with one entry commits at once, and a fifth key after which the letters no longer read as Full Pinyin commits the first entry and starts the next code.
- Letters that also read as Full Pinyin show the code's common characters and words before Pinyin's candidates and its other entries after Pinyin's first candidate; the fifth key commits only the former or an entry the user selected. An apostrophe in the input keeps it Pinyin.
- An empty code is Pinyin's, abbreviations included; one of initials alone shows the Pinyin abbreviation first and the hints of the codes one key longer after it, and the completion key still finishes a Wubi word.
- With two or three keys the completion key finishes a word whose code begins with them (chosen by the language model with the context); the first Pinyin candidate shows the Wubi code that types it.
- Text committed by Wubi codes is the context of what follows and is not learned.
- In the scheme the status widget's variant button and the tray's variant item are unavailable.

---

## `[punctuation]`

| Key | Meaning | Allowed values | Default | Example | Notes |
| --- | --- | --- | --- | --- | --- |
| `ascii_symbols` | Symbols to keep in ASCII | ASCII punctuation list; may be empty | Markdown preset | `ascii_symbols=-#*` | Applies only with Chinese punctuation and half-width input. Clear the list for standard Chinese punctuation, or remove individual symbols: removing `#` restores `＃`. Older configurations without this key also use the Markdown preset. |

---

## `[input]`

| Key | Meaning | Allowed values | Default | Example | Notes |
| --- | --- | --- | --- | --- | --- |
| `auto_english` | English recognition in Chinese mode | `true` / `false` | `true` | `auto_english=false` | Applies only in Chinese mode with Full Pinyin and half-width input. English words and names, input typed with a capital, and letters committed as letters before can appear before the numbered candidates, and Space commits them as typed; when the input also has a Chinese reading, the language model weighs the two with the preceding text. When off, this candidate is not shown. It can also be cleared in Settings > General > 输入 (input) as **识别英文单词，空格直接上屏** (recognize English words, Space commits them). Double Pinyin is not affected. |

---

## `[custom_phrases]`

Manage shortcut codes and phrase text in **Settings > 自定义短语** (Custom phrases), immediately before the Advanced page. Add, edit, delete, reorder, or import/export a JSON file. Imports append to the existing list rather than replacing it.

An exact shortcut match appears by default in the **one-key completion area**, using the normal text color. Press the completion key (Tab by default) to insert the literal phrase. Numbered candidates and Space are unchanged. Typing beyond the shortcut ends the match; automatic completion resumes when no custom phrase matches.

A single-line phrase of up to four characters can be marked **作为首选** (as the first candidate). For example, map `ee` to 嗯嗯 and mark it: typing `ee` and pressing Space or `1` inserts it. The other candidates move down one place, the completion area does not repeat the phrase, and the completion key still inserts it. Longer phrases, or phrases containing line breaks or tabs, use the completion area only.

Codes contain 1–32 ASCII letters and are case-insensitive. Full Pinyin and Double Pinyin both match the actual typed letters, without fuzzy matching. Duplicate codes are allowed, but Settings warns that only the first listed phrase appears; use Move up/Move down to change that priority. Up to 1,024 phrases are supported, each up to 4,096 characters. These manually defined phrases are separate from learned user words and do not train ordinary word ranking. Long previews are shortened without truncating the inserted text.

| Key | Meaning | Default | Example |
| --- | --- | --- | --- |
| `items` | Ordered JSON array of `[shortcut, phrase text]` pairs; an optional third item `true` makes the phrase the first candidate | `[]` | `items=[["ee","嗯嗯",true],["cx","春眠不觉晓，处处闻啼鸟"]]` |

---

## `[pinyin]`

| Key | Meaning | Allowed values | Default | Notes |
| --- | --- | --- | --- | --- |
| `fuzzy_enabled` | Master fuzzy-Pinyin switch | `true` / `false` | `false` | When enabled, only rules listed in `fuzzy_rules` are applied. |
| `fuzzy_rules` | Enabled fuzzy-Pinyin rules | Comma-separated rule names | Empty | Supports `z-zh`, `c-ch`, `s-sh`, `l-n`, `f-h`, `r-l`, `an-ang`, `en-eng`, `in-ing`, `ian-iang`, and `uan-uang`. Every language-model stage keeps working: sentences, phrases, short words and single characters compare the spelling the rules make of the keys with the spelling typed, and the respelled reading goes first only where it reads clearly better. |

---

## `[appearance]`

| Key | Meaning | Allowed values | Default | Notes |
| --- | --- | --- | --- | --- |
| `candidate_font_name` | Candidate font | Installed font family | `Microsoft YaHei UI` | Can also be selected in Settings. |
| `candidate_font_size` | Candidate font size | `7` through `18` | `12` | Settings uses predefined levels; INI values are clamped to the valid range. |
| `candidate_page_size` | Candidates per page | `3` through `9` | `9` | Changes page size without reducing the total candidate pool. |
| `shuangpin_full_pinyin` | Show Double Pinyin as full syllables | `true` / `false` | `false` | In Double Pinyin only, the Pinyin line of the candidate window shows the decoded syllables separated by spaces; apostrophes typed by the user are kept. |
| `candidate_vertical` | Vertical candidate list | `true` / `false` | `false` | One candidate per line, current page only; Up/Down move one item at a time and the page keys turn pages. When on, rows no longer expand on paging (`candidate_expand_on_paging` reads as `false`). In the settings it and the next option are one choice, **排列** (Layout): horizontal, horizontal with rows expanded on paging, or vertical. |
| `candidate_expand_on_paging` | Expand candidate rows when paging | `true` / `false` | `false` | Press Up/Down or page forward to expand up to three pages. Up/Down and page keys move between rows while keeping the selected number, or selecting the last item if the target row is shorter. Up on the first row expands without wrapping to the last page. While Pinyin is being typed, Left/Right move the caret by syllable and `Shift+Left` / `Shift+Right` move by one item. Only the active row shows numbers; other rows reserve the same space so words do not shift when switching rows. Number keys select from the active row only; the Tab area is unchanged. |
| `candidate_color_scheme` | Candidate window theme | `clear-white` / `moon-white` / `celadon` / `clear-blue` / `pine-ink` / `indigo-night` / `tea-sprig` / `peach-blossom` / `moon-ridge` / `blue-sail` / `gilt-fans` | `clear-white` | The first six are solid light and dark themes; the last five are illustrated skins. A skin's illustration is drawn in the free space to the right of the pinyin row: it gives way as the pinyin grows, fading where it is cut, and never covers the pinyin, the candidates or the Tab area; the window keeps the size of a solid theme. The illustrations are compiled into the program's resources; no image file is read. Set under Settings > Appearance > Theme, with a live preview. The numbers 0 to 5 saved by older versions still select the six solid themes. |
| `candidate_reading_hint` | Pinyin after rare characters | `true` / `false` | `true` | A rare character typed by its Wubi code, and a single character that only fuzzy Pinyin matched to the keys, show their Pinyin after them in a muted colour (readings of a polyphonic character separated by `/`). In the settings: General > Input, **生僻字后显示拼音**. |
| `input_mode_hint` | Mode label beside the caret | `true` / `false` | `true` | Briefly shows 中 or 英 above the caret when the mode is switched or Cassotis is switched to; a field that takes the focus gets it in English mode only. Not shown in password fields or where the caret cannot be located. |
| `candidate_at_input_start` | Candidate window at the start of the input | `true` / `false` | `true` | The window's left edge lines up with the start of the text being typed and stays there for the whole input; `false` makes it follow the caret. |

---

## `[shortcuts]`

| Key | Meaning | Allowed values | Default | Notes |
| --- | --- | --- | --- | --- |
| `input_mode_toggle` | Chinese/English mode toggle | Shortcut text | `Shift` | Press Shift alone to toggle. |
| `punctuation_toggle` | Chinese/English punctuation toggle | Shortcut text | `Ctrl+.` | Toggles full-width Chinese and English punctuation. |
| `dictionary_variant_toggle` | Simplified/Traditional dictionary toggle | Shortcut text | `Ctrl+Shift+T` | Switches between simplified and traditional dictionaries. |
| `full_width_toggle` | Full-width mode toggle | Shortcut text | `Shift+Space` | Toggles half-width and full-width ASCII output. |
| `open_settings` | Open Settings | Shortcut text | `Ctrl+Shift+F10` | Opens the Settings window. |
| `candidate_page_keys` | Candidate paging key scheme | `minus-plus` / `brackets` / `comma-period` / `semicolon-quote` / `shift-tab` | `minus-plus` | Represents `-/=`, `[/]`, `,/.`, `;/'`, or `Shift+Tab/Tab`. |
| `one_key_completion_key` | One-key completion trigger | `tab` / `backtick` | `tab` | Accepts the single result in the one-key completion area. An exact custom-phrase match takes priority over automatic completion and has no syllable-count requirement. Otherwise, the existing predictive completion applies. `backtick` means the `` ` `` key. With Shift held, the trigger commits only the first word of the hint. |
| `second_third_candidate_keys` | Keys for the second and third candidate | `none` / `semicolon-quote` / `minus-plus` / `brackets` / `comma-period` | `none` | While pinyin is being typed, the left key of the pair picks the second candidate and the right key the third (`semicolon-quote`: `;` and `'`); the digit keys still work. Without a composition both keys type punctuation as before. With `semicolon-quote`, `'` no longer separates syllables; in Microsoft, Sogou and Ziguang double pinyin a `;` after an initial is still the final ing. With Shift they stay punctuation. |
| `select_character_keys` | Keys for a character of the candidate | `none` / `brackets` / `minus-plus` / `comma-period` / `semicolon-quote` | `none` | While pinyin is being typed, the left key of the pair commits the first character of the selected candidate and the right key its last (`brackets`: type ciku, press `[`, get 词); the rest of the input is dropped, and the character is not learned. Without a composition both keys type punctuation as before. With Shift they stay punctuation. |

When `one_key_completion_key=tab`, `candidate_page_keys=shift-tab` conflicts with completion. Settings therefore hides that paging option, and an INI file containing both values is normalized to `minus-plus`.

Paging, the second and third candidate and a character of the candidate share four pairs of keys (`-/=`, `[/]`, `,/.`, `;/'`) in that order of priority: a pair paging takes is not available to the other two, and one the second and third candidate take is not available to a character of the candidate. Settings lists only the pairs the rows above leave, and an INI file giving one pair to two of them sets the later one to `none`. With `,/.` the comma and the full stop no longer commit the first candidate with punctuation while pinyin is being typed; with `;/'` the `'` no longer separates syllables. The keys for paging, the second and third candidate, a character of the candidate and one-key completion can also be changed in **Settings > 按键** (Keys).

---

## `[dictionary]`

| Key | Meaning | Allowed values | Default | Example | Notes |
| --- | --- | --- | --- | --- | --- |
| `variant` | Dictionary variant | `simplified` / `traditional` / `tc` | `simplified` | `variant=simplified` | `traditional` and `tc` are equivalent. Toggle at runtime with Ctrl+Shift+T. |

Installed base dictionaries ship with each runtime version and are read-only for all Windows accounts. Learned words remain private to each account. These paths are not configurable:

| File | Path |
| --- | --- |
| Simplified base dictionary file | `<current installed runtime>\base_dict\dict_sc.db` |
| Traditional base dictionary file | `<current installed runtime>\base_dict\dict_tc.db` |
| Stroke and component tables (simplified / traditional) | `<current installed runtime>\base_dict\shape_input_sc.txt`, `shape_input_tc.txt` |
| Emoji tables (simplified / traditional) | `<current installed runtime>\base_dict\emoji_sc.txt`, `emoji_tc.txt` |
| User dictionary file | `%LOCALAPPDATA%\CassotisIme\data\user_dict.db` |

Development builds, which have no `base_dict` beside the program, and earlier installed versions use `dict_sc.db` and `dict_tc.db` under `%LOCALAPPDATA%\CassotisIme\data`. Once a new version is installed, the copies of these two base dictionaries that earlier versions left there in each account are removed (except development dictionaries built by `out\rebuild_dict.ps1`); user dictionaries and learned data are neither removed nor shared between accounts.

---

## `[log]`

Logging options are in **Settings > 高级 > 调试与日志** (Advanced > Debugging and logging), below the user dictionary and above Configuration tools.

| Key | Meaning | Allowed values | Default | Example | Notes |
| --- | --- | --- | --- | --- | --- |
| `enabled` | Enable file logging | `true` / `false` | `false` | `enabled=true` | When `false`, no log file is written. |
| `level` | Log verbosity | `0`=DEBUG, `1`=INFO, `2`=WARN, `3`=ERROR | `1` | `level=1` | Out-of-range values fall back to INFO. |
| `max_size_kb` | Rotation threshold (KB) | Integer | `1024` | `max_size_kb=2048` | When `>0`, the log rotates to `.1` at the size limit. `<=0` disables rotation. |
| `log_path` | Log file path | File path | `<host_exe_dir>\logs\cassotis_ime.log` | `log_path=D:\logs\cassotis_ime.log` | Absolute path recommended. |

---

## Full Example

```ini
[meta]
version=16

[engine]
input_mode=0
pinyin_scheme=full-pinyin
wubi_mixed=false
wubi_context_order=true
wubi_auto_commit=true
tab_memory=true
emoji_candidates=true
full_width_mode=false
punctuation_full_width=true
decimal_period_after_digit=true
debug=0

[punctuation]
ascii_symbols=-#*+_=`~[]<>|@

[input]
auto_english=true

[custom_phrases]
items=[]

[pinyin]
fuzzy_enabled=false
fuzzy_rules=

[appearance]
candidate_font_name=Microsoft YaHei UI
candidate_font_size=12
candidate_page_size=9
candidate_expand_on_paging=false
candidate_vertical=false
shuangpin_full_pinyin=false
candidate_reading_hint=true
candidate_color_scheme=clear-white
input_mode_hint=true
candidate_at_input_start=true

[dictionary]
variant=simplified

[shortcuts]
input_mode_toggle=Shift
punctuation_toggle=Ctrl+.
dictionary_variant_toggle=Ctrl+Shift+T
full_width_toggle=Shift+Space
open_settings=Ctrl+Shift+F10
candidate_page_keys=minus-plus
one_key_completion_key=tab
second_third_candidate_keys=none
select_character_keys=none

[log]
enabled=false
level=1
max_size_kb=1024
```

---

## Common Templates

### Enable debug logging

```ini
[log]
enabled=true
level=0
max_size_kb=4096
log_path=D:\logs\cassotis_ime.log
```

### Use traditional Chinese dictionary

```ini
[dictionary]
variant=traditional
```

### Start in English mode

```ini
[engine]
input_mode=1
```

### Use Ziguang Double Pinyin

```ini
[engine]
pinyin_scheme=ziguang-shuangpin
```

### Use Pinyin Jiajia

```ini
[engine]
pinyin_scheme=pinyinjiajia-shuangpin
```

### Use Zhineng ABC Double Pinyin

```ini
[engine]
pinyin_scheme=zhinengabc-shuangpin
```
