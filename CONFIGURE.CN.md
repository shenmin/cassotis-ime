# 配置说明（`cassotis_ime.ini`）

[English](CONFIGURE.md) | 简体中文

本文档说明 `cassotis_ime.ini` 的全部配置项含义、可取值、默认值和示例。
配置解析代码来源：`src/common/nc_config.pas`、`src/common/nc_types.pas`。

## 配置文件位置

默认路径：

```
%LOCALAPPDATA%\CassotisIme\cassotis_ime.ini
```

说明：

- 首次运行时按默认值自动创建。
- 若在旧位置（host 可执行文件同目录，或 `config\` 子目录）发现旧配置文件，会自动迁移。
- `[log]` 段的 `log_path` 字段不按 host 可执行文件目录解析，建议写绝对路径或保留默认值。

---

## `[meta]` 段

| 键 | 含义 | 可取值 | 默认值 | 说明 |
| --- | --- | --- | --- | --- |
| `version` | 配置结构版本号 | 整数 | `16` | 内部升级标记，保存时自动更新，无需手工修改。 |

---

## `[engine]` 段

| 键 | 含义 | 可取值 | 默认值 | 示例 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `input_mode` | 初始输入模式 | `0`=中文, `1`=英文 | `0` | `input_mode=0` | 非 `1` 的值均回退为中文模式。运行时可按 Shift 键切换。 |
| `pinyin_scheme` | 拼音输入方案 | `full-pinyin` / `microsoft-shuangpin` / `xiaohe-shuangpin` / `ziranma-shuangpin` / `sogou-shuangpin` / `ziguang-shuangpin` / `pinyinjiajia-shuangpin` / `zhinengabc-shuangpin` | `full-pinyin` | `pinyin_scheme=microsoft-shuangpin` | 可选择全拼或七种双拼方案，无法识别的值回退为全拼。 |
| `wubi_mixed` | 五笔混输 | `true` / `false` | `false` | `wubi_mixed=true` | 开启后五笔 86 编码与全拼在同一模式下混打，`pinyin_scheme` 按全拼处理。只用简体：与 `[dictionary]` 的 `variant=traditional` 同时出现时以五笔混输为准、改回简体。也可在“设置 > 常规 > 输入 > 输入方案”中选“五笔混输（86）”。 |
| `wubi_context_order` | 五笔重码按上下文排序 | `true` / `false` | `true` | `wubi_context_order=false` | 仅在五笔混输下生效：有前文时，语言模型把最合前文的重码排到首位，其余保持码表顺序；关闭后始终按码表顺序。对应设置中“输入方案”右侧的“重码按上下文排序”。 |
| `wubi_auto_commit` | 五笔自动上屏 | `true` / `false` | `true` | `wubi_auto_commit=false` | 仅在五笔混输下生效：四码只有一个候选时自动上屏，第五个键把前四码的首个候选顶上屏。关闭后编码不自动上屏，按空格、数字或标点上屏；超过四个字母时接着输入，在中文状态下也能直接打出英文单词（如 bitcoin，其中 bitc 是一个生僻字的编码）。对应“设置 > 按键 > 候选按键”中的“五笔上屏”。 |
| `tab_memory` | 记住打过的话 | `true` / `false` | `true` | `tab_memory=false` | 打过两次的片段（两三个字和它后面的一个字）记入用户词库并从此计数；同样的前文后面三次以上接同一个字、且占这段前文各种接法的一半以上时，以后打到这里，补全区就提示这个字和照此接下去的内容。只打过一次的内容不写入磁盘（本次开机期间留在内存里，用来认出第二次），字母、数字和标点不记录。关闭后不再记录，也不使用已记录的内容；清空用户词库时一并清除。对应“设置 > 按键 > 一键补全”中的“记住打过的话”。 |
| `emoji_candidates` | 候选中显示 Emoji 表情 | `true` / `false` | `true` | `emoji_candidates=false` | 开启后，有对应表情（emoji）的词在候选页上后面跟着显示它的表情，每页最多两个；一页上只有一个词有表情时，它可以带两个。表情来自 Unicode CLDR 的中文注释，只显示系统表情字体画得出的版本；选中表情只上屏表情本身，不计入学习。简体、繁体都有，五笔码、快捷输入和英文不显示。对应“设置 > 常规 > 输入”中的“候选中显示 Emoji 表情”。 |
| `full_width_mode` | 全角输出模式 | `true` / `false` | `false` | `full_width_mode=false` | 开启后 ASCII 字符映射为全角形式。运行时可按 Shift+Space 切换。 |
| `punctuation_full_width` | 中文标点风格 | `true` / `false` | `true` | `punctuation_full_width=true` | 开启后标点键按中文习惯输出，半角例外见 `[punctuation]` 段。运行时可按 Ctrl+句号 切换。 |
| `decimal_period_after_digit` | 连续输入数字后使用小数点 | `true` / `false` | `true` | `decimal_period_after_digit=true` | 中文标点模式下，连续键入数字后紧接着按句号键，输出 `.` 而不是 `。`；不根据光标前已有或粘贴的文本判断，移动光标或输入其他按键后不再转换。设置中选为英文标点时，此选项不可操作，但保留勾选状态。 |
| `debug` | 调试模式 | `0` / `1` | `0` | `debug=1` | 开启后候选窗显示得分与分词路径信息。 |

> **说明：** 候选数量、候选外观和快捷键均可通过设置界面修改；快捷键统一保存在 `[shortcuts]` 段。

“设置 > 常规 > 保持半角的符号”可直接编辑例外列表，也可选择“Markdown 预设”或“标准中文标点”。默认预设保留以下符号的 ASCII 写法，逗号、句号、问号、感叹号、圆括号及引号仍按中文习惯输入，反斜杠输入顿号 `、`：

```text
-#*+_=`~[]<>|@
```

切换到英文标点或全角输入时，该列表暂不生效且不能编辑，但已保存的内容不会丢失。候选窗口中的翻页、补全和拼音分隔按键仍按原有快捷键规则处理。

双拼输入遵循以下规则：

- 修改方案后立即生效，并清空未上屏内容，避免混用新旧键位。
- 候选查询和用户学习统一使用解码后的标准全拼，因此所有拼音方案共享候选排序和用户数据。
- 默认显示原始编码。在“设置 > 常规”选择双拼方案后，可勾选“输入方案”右侧的“双拼显示全拼音节”。以小鹤双拼为例，输入 `svj` 时显示 `sui j`，补上 `i` 后显示 `sui ji`。无效的双键编码保留原样并标红。
- 退格仍逐键删除，按 Enter 仍上屏原始输入码，而不是展开后的全拼。
- 单引号可显式分隔音节。微软、搜狗和紫光双拼中的分号仅在作为双拼码第二键时表示 `ing`，其他位置仍作为标点。
- 智能ABC双拼的 `zh`、`ch`、`sh` 在 `a`、`e`、`v` 键，零声母音节固定以 `o` 开头（`ol` = ai，`or` = er）。`üe` 与 `ue` 同在 `m` 键（`lm` = lüe，`lv` = lü）。
- 状态浮窗以 `拼`、`微`、`鹤`、`自`、`搜`、`紫`、`加`、`智` 分别表示全拼、微软、小鹤、自然码、搜狗、紫光、拼音加加和智能ABC，以 `五` 表示五笔混输。

五笔混输遵循以下规则：

- 码表为孙海峰的五笔 86 码表，单独存放在基础词库目录的 `wubi86_table.txt`，只在五笔混输下载入；拼音词库与其他方案不受影响。
- 读不成全拼的字母只出五笔候选，一到三码时附出多一键的各编码的首选及该键；四码唯一即上屏，第五键使字母读不成全拼时顶出首选并开始下一码。
- 同时读得成全拼的字母，五笔的常用字和词排在拼音候选之前，其余五笔候选排在拼音首选之后，第五键只顶出前者或用户选中的候选；输入中有隔音符时不顶字。
- 空码按拼音处理（含简拼）；全是声母的空码以拼音简拼为首选，多一键的提示排在其后，补全键仍补五笔词。
- 两三码时补全键可补全以这几码开头的词（由语言模型结合前文选出）；拼音的首选旁显示打出它的五笔编码。
- 五笔上屏的文字作为前文，不写入用户学习数据。
- 五笔混输时状态浮窗的简繁按钮与托盘菜单的简繁切换不可用。

---

## `[punctuation]` 段

| 键 | 含义 | 可取值 | 默认值 | 示例 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `ascii_symbols` | 中文标点中保持半角的符号 | ASCII 标点列表，可留空 | Markdown 预设 | `ascii_symbols=-#*` | 仅在中文标点、半角输入时生效。清空恢复标准中文标点；移除某个符号即可恢复它的中文映射，例如移除 `#` 后输出 `＃`。缺少此键的旧配置也使用 Markdown 预设。 |

---

## `[input]` 段

| 键 | 含义 | 可取值 | 默认值 | 示例 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `auto_english` | 中文模式下识别英文 | `true` / `false` | `true` | `auto_english=false` | 仅在中文模式、全拼、半角输入时生效。开启后，英文单词和名称、带大写字母的输入以及曾按字母上屏的输入可显示在编号候选之前，空格原样上屏；输入同时有中文读法时由语言模型结合上文权衡。关闭后不再显示这一候选。也可在“设置 > 常规 > 输入”中取消“识别英文单词，空格直接上屏”。双拼不受影响。 |

---

## `[custom_phrases]` 段

在“设置 > 自定义短语”（位于“高级”前）中管理快捷码和短语内容，可新增、编辑、删除、调整顺序，并以 JSON 文件导入导出。导入会追加到现有列表，不会覆盖已有内容。

完整输入快捷码时，短语默认显示在**一键补全区**，按一键补全键（默认 Tab）原样上屏，不影响普通候选和空格选词。继续输入其他字母后不再匹配该码；没有匹配时恢复自动补全。

不超过 4 个字符的单行短语可勾选**作为首选**。例如，将 `ee` 设为“嗯嗯”并勾选后，输入 `ee`，按空格或数字 `1` 即可上屏。其他候选依次后移，一键补全区不重复显示，补全键仍可使用。超过 4 个字符或含换行、制表符的短语只能使用一键补全。

快捷码为 1–32 个英文字母，不区分大小写；全拼和双拼均匹配实际键入的字母，不做模糊匹配。重复快捷码可以保存，界面会提示只显示列表中的第一条，可通过上移、下移调整。每条短语最多 4096 个字符，最多保存 1024 条。短语独立于用户学习词库保存，不参与普通词学习；长内容只缩略预览，不截断上屏内容。

| 键 | 含义 | 默认值 | 示例 |
| --- | --- | --- | --- |
| `items` | 有序的 `[快捷码, 短语内容]` JSON 数组；可选第三项 `true` 表示作为首选 | `[]` | `items=[["ee","嗯嗯",true],["cx","春眠不觉晓，处处闻啼鸟"]]` |

---

## `[pinyin]` 段

| 键 | 含义 | 可取值 | 默认值 | 说明 |
| --- | --- | --- | --- | --- |
| `fuzzy_enabled` | 模糊拼音总开关 | `true` / `false` | `false` | 开启后仅应用 `fuzzy_rules` 中列出的规则。 |
| `fuzzy_rules` | 模糊拼音规则 | 逗号分隔的规则名 | 空 | 支持 `z-zh`、`c-ch`、`s-sh`、`l-n`、`f-h`、`r-l`、`an-ang`、`en-eng`、`in-ing`、`ian-iang`、`uan-uang`。开启后语言模型各环节照常工作：整句、短语、短词和单字都会把按规则改拼的读法与原拼法一起比较，改拼的读法需明显更通顺才排到前面。 |

---

## `[appearance]` 段

| 键 | 含义 | 可取值 | 默认值 | 说明 |
| --- | --- | --- | --- | --- |
| `candidate_font_name` | 候选字体 | 已安装字体名称 | `Microsoft YaHei UI` | 也可在设置界面选择。 |
| `candidate_font_size` | 候选字号 | `7` 至 `18` | `12` | 设置界面使用预设档位；INI 中的值会限制到有效范围。 |
| `candidate_page_size` | 每页候选数 | `3` 至 `9` | `9` | 只改变每页显示数量，不改变候选池总数。 |
| `shuangpin_full_pinyin` | 双拼显示全拼音节 | `true` / `false` | `false` | 仅在双拼模式下展开候选窗拼音行，音节间以空格分隔，手动输入的隔音符保留。 |
| `candidate_vertical` | 竖排候选 | `true` / `false` | `false` | 每个候选占一行，只显示当前页；上下箭头逐项移动，翻页键翻页。开启后不再翻页展开多行（`candidate_expand_on_paging` 视为 `false`）。设置界面中与下一项合为“排列”：横排、横排且翻页时展开多行、竖排。 |
| `candidate_expand_on_paging` | 翻页时展开多行候选 | `true` / `false` | `false` | 按上下箭头或向后翻页即可展开，最多同时显示三页；上下箭头和翻页键切换行并保留选中编号，目标行不足时选中最后一项，输入拼音时左右箭头按音节移动光标，`Shift+左右箭头` 逐项选词。第一页按上箭头也会展开，但不循环到末页。仅当前行显示数字，其他行保留数字占位，切换行时字词位置不变。数字选词只作用于当前行，Tab 区保持不变。 |
| `candidate_color_scheme` | 候选窗主题 | `clear-white` / `moon-white` / `celadon` / `clear-blue` / `pine-ink` / `indigo-night` / `tea-sprig` / `peach-blossom` / `moon-ridge` / `blue-sail` / `gilt-fans` | `clear-white` | 前六个为纯色主题（清白、月白、青瓷、晴蓝、松墨、靛夜），后五个为插画皮肤（新茗、花信、月岭、晴帆、鎏金）。皮肤的插画画在拼音行右侧拼音用不到的地方，拼音变长时让出位置、被截处渐隐，不遮挡拼音、候选和 Tab 区，窗口大小与纯色主题相同；插画编译在程序资源中，不读取外部图片文件。对应“设置 > 外观”中的“主题”，可实时预览。旧版本保存的数字 0 至 5 仍对应原来的六种纯色。 |
| `candidate_reading_hint` | 生僻字后显示拼音 | `true` / `false` | `true` | 用五笔编码打出的生僻字、只靠模糊音匹配到的单字，在候选后面以浅色显示拼音（多音字以“/”分隔）。对应“设置 > 常规 > 输入”中的“生僻字后显示拼音”。 |
| `input_mode_hint` | 光标旁的中英文提示 | `true` / `false` | `true` | 切换中英文或从其他输入法切换到言泉时，在光标上方短暂显示当前状态；进入输入框时只在英文状态提醒。密码框中或取不到光标位置时不显示。 |
| `candidate_at_input_start` | 候选窗口对齐输入的起点 | `true` / `false` | `true` | 候选窗口的左边对齐正在输入的文字的开头，一次输入中位置不变；设为 `false` 时候选窗口跟随光标。 |

---

## `[shortcuts]` 段

| 键 | 含义 | 可取值 | 默认值 | 说明 |
| --- | --- | --- | --- | --- |
| `input_mode_toggle` | 中英文模式切换 | 快捷键文本 | `Shift` | 单独按下 Shift 时切换。 |
| `punctuation_toggle` | 中英文标点切换 | 快捷键文本 | `Ctrl+.` | 切换中文全角标点与英文标点。 |
| `dictionary_variant_toggle` | 简繁词库切换 | 快捷键文本 | `Ctrl+Shift+T` | 在简体与繁体词库之间切换。 |
| `full_width_toggle` | 全角模式切换 | 快捷键文本 | `Shift+Space` | 切换 ASCII 半角与全角输出。 |
| `open_settings` | 打开设置 | 快捷键文本 | `Ctrl+Shift+F10` | 打开设置窗口。 |
| `candidate_page_keys` | 候选翻页按键方案 | `minus-plus` / `brackets` / `comma-period` / `semicolon-quote` / `shift-tab` | `minus-plus` | 分别表示 `-/=`、`[/]`、`,/.`、`;/'`、`Shift+Tab/Tab`。 |
| `one_key_completion_key` | 一键补全触发按键 | `tab` / `backtick` | `tab` | 接受候选窗底部一键补全区的唯一结果。完整匹配的自定义短语优先于自动补全，不受音节数限制；未匹配时使用原有预测补全。`backtick` 表示反引号键 `` ` ``。按住 Shift 再按触发键，只上屏提示里的第一个词。 |
| `second_third_candidate_keys` | 第二、第三候选的按键 | `none` / `semicolon-quote` / `minus-plus` / `brackets` / `comma-period` | `none` | 输入拼音时，一组按键的左键选第二个候选，右键选第三个候选（如 `semicolon-quote`：`;` 选第二个，`'` 选第三个），数字键照常可用；没有正在输入的拼音时，两个键照常输入标点。用 `semicolon-quote` 时 `'` 不再分隔音节；微软、搜狗、紫光双拼中，声母后的 `;` 仍是韵母 ing。按住 Shift 时仍是标点。 |
| `select_character_keys` | 以词定字的按键 | `none` / `brackets` / `minus-plus` / `comma-period` / `semicolon-quote` | `none` | 输入拼音时，一组按键的左键上屏当前候选词的第一个字，右键上屏最后一个字（如 `brackets`：输入 ciku 按 `[` 得到“词”），其余拼音一并清除，这样上屏的字不计入学习；没有正在输入的拼音时，两个键照常输入标点。按住 Shift 时仍是标点。 |

当 `one_key_completion_key=tab` 时，`candidate_page_keys=shift-tab` 会与一键补全冲突，因此该翻页方案在设置界面不可选；若 INI 中同时配置这两个值，翻页方案会自动规范化为 `minus-plus`。

翻页、二三候选、以词定字共用四组按键（`-/=`、`[/]`、`,/.`、`;/'`），按此顺序优先：翻页用掉的一组，二三候选和以词定字不能再用；二三候选用掉的一组，以词定字不能再用。设置界面只列出上面各项留下的按键；若 INI 中两项选了同一组，排在后面的一项自动规范化为 `none`。用 `,/.` 时，输入拼音中逗号、句号不再随首选上屏标点；用 `;/'` 时 `'` 不再分隔音节。翻页、二三候选、以词定字和一键补全的按键也可在“设置 > 按键”中修改。

---

## `[dictionary]` 段

| 键 | 含义 | 可取值 | 默认值 | 示例 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `variant` | 词库变体（简/繁） | `simplified` / `traditional` / `tc` | `simplified` | `variant=simplified` | `traditional` 与 `tc` 等价。运行时可按 Ctrl+Shift+T 切换。 |

安装版的基础词库随程序版本提供，供所有 Windows 账户只读使用；用户词库仍按账户独立保存，不可在配置文件中修改路径：

| 文件 | 路径 |
| --- | --- |
| 简体基础词库文件 | `<当前安装版本目录>\base_dict\dict_sc.db` |
| 繁体基础词库文件 | `<当前安装版本目录>\base_dict\dict_tc.db` |
| 笔画和拆字表（简/繁） | `<当前安装版本目录>\base_dict\shape_input_sc.txt`、`shape_input_tc.txt` |
| 表情表（简/繁） | `<当前安装版本目录>\base_dict\emoji_sc.txt`、`emoji_tc.txt` |
| 用户词库文件 | `%LOCALAPPDATA%\CassotisIme\data\user_dict.db` |

程序目录下没有 `base_dict` 的开发版，以及更早的安装版，使用 `%LOCALAPPDATA%\CassotisIme\data` 下的 `dict_sc.db` 和 `dict_tc.db`。安装新版本后，旧版本留在各账户该目录下的这两个基础词库副本会被删除（`out\rebuild_dict.ps1` 生成的开发词库除外）；用户词库和学习数据不会删除，也不在账户之间共享。

---

## `[log]` 段

日志选项位于“设置 > 高级 > 调试与日志”，在“用户词库”下方、“配置工具”上方。

| 键 | 含义 | 可取值 | 默认值 | 示例 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `enabled` | 是否启用日志 | `true` / `false` | `false` | `enabled=true` | 关闭时不写日志文件。 |
| `level` | 日志级别 | `0`=DEBUG, `1`=INFO, `2`=WARN, `3`=ERROR | `1` | `level=1` | 超出范围回退为 INFO。 |
| `max_size_kb` | 日志轮转阈值（KB） | 整数 | `1024` | `max_size_kb=2048` | `>0` 时超限轮转到 `.1`；`<=0` 不轮转。 |
| `log_path` | 日志文件路径 | 文件路径 | `<host 可执行文件目录>\logs\cassotis_ime.log` | `log_path=D:\logs\cassotis_ime.log` | 建议使用绝对路径。 |

---

## 完整示例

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

## 常见场景模板

### 启用调试日志

```ini
[log]
enabled=true
level=0
max_size_kb=4096
log_path=D:\logs\cassotis_ime.log
```

### 使用繁体词库

```ini
[dictionary]
variant=traditional
```

### 启动时默认英文模式

```ini
[engine]
input_mode=1
```

### 使用紫光双拼

```ini
[engine]
pinyin_scheme=ziguang-shuangpin
```

### 使用拼音加加

```ini
[engine]
pinyin_scheme=pinyinjiajia-shuangpin
```

### 使用智能ABC双拼

```ini
[engine]
pinyin_scheme=zhinengabc-shuangpin
```
