[English](../../README.md) · **简体中文** · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Русский](README.ru.md)

# <img src="../../pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> 词咪 (Lexicat)

词咪 (Lexicat) 是一款**开源桌面英语词典和词汇学习工具**，支持 Windows、macOS 和 Arch Linux（包括 Omarchy）。阅读时遇到好句子，可以把它存到单词对应的义项下，再用自己收集的例句练习。

飞机从跑道上起飞（A plane **takes off** from a runway.），一个人的事业也可能在遇到良机后腾飞（A career **takes off** after a big break.）。词咪会把这两个句子分别存到 *take off* 的不同义项下。这样，玩 Meaning Match 时，提示就能对应你正在学的词义。

[在浏览器中试做 3 道题（英文）](https://shichen-ding.github.io/lexicat/#demo) · [下载](#下载-lexicat) · [快速上手](#保存第一条例句) · [练习](#练习) · [同步与备份](#同步与备份) · [构建](#构建) · [反馈问题](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — 单词本中 take off 的第一个义项下有三个例句，第二个义项下有两个](../../screenshot.png)

## 下载 Lexicat

现有下载文件仍沿用 **Lexicon** 这个名字。你的单词本、设置和用于同步的私有仓库都保留在原处。

> **从 v0.1.x 升级？** 0.2.0 版启用了新的本地存储格式。升级前请关闭旧版的所有窗口，将整个用户数据目录备份到私密位置，并在云端为当前提交打上标签。0.2.0 之前的版本无法打开升级后的用户数据。请先阅读[版本说明与回退指南](../../docs/storage-v2.md)。

| 平台 | 下载 | 安装方法 |
| --- | --- | --- |
| Windows x64 | [桌面版 ZIP](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | 完整解压后运行 `lexicon.exe`。 |
| macOS 14+ · Apple silicon / Intel | [v0.2.3 通用版 DMG](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | 将 Lexicon 拖入“应用程序”文件夹。这个实验版采用临时签名，未经 Apple 公证，首次启动时可能被 Gatekeeper 拦截。 |
| Arch Linux / Omarchy x86-64 | [v0.2.4 软件包](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.4/lexicon-0.2.4-1-x86_64.pkg.tar.zst) | 在下载目录中运行 `sudo pacman -U ./lexicon-0.2.4-1-x86_64.pkg.tar.zst`。 |
| Android | [v0.1.10 实验版 APK](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | 在设备上下载并打开 APK 即可安装。 |

> **Arch Linux** — 如果已安装另一款应用 [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon)，请勿用此安装包覆盖它。两者都使用 `/usr/bin/lexicon`。

Windows 和 Arch Linux 会收到补丁更新。macOS 随次版本和主版本更新。如果旧版提示有更新却没有 DMG 文件，请使用上面的 Mac 下载链接。

[桌面版 v0.2.4 更新说明](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.4) · 在 **Settings → Updates** 中查看已安装的版本。

## 保存第一条例句

1. 打开词典（**Dictionary**），搜索 *take off*，找到表示飞机离地起飞的义项。
2. 点击该义项旁的 **+**，输入“The plane took off at dawn.”，然后点击 **Save sentence**。
3. 打开单词本（**Wordbook**），选择 *take off*，展开 **My sentences** 即可查看刚才的例句。点击 **+** 可以继续添加。

查词和搜索建议需要联网。除非你主动同步或导出，否则单词本只保存在设备上。保存例句和玩 Meaning Match 都不需要 AI 账号。

## 练习

打开 **Practice** 查看下一个目标。每个单词或短语只计一次，即使你为它保存了多个例句。

| 练习 | 解锁条件 | 练习方式 |
| --- | --- | --- |
| 作文练习（Essay Writing） | 立即可用 | 保存草稿，根据引导问题逐步写作，对比修改前后的版本。 |
| 造句练习（Sentence Writing） | 5 个不同的词 | 自己选词或随机抽取一个词。先凭记忆造句，再查看提示（**Hint**）、释义（**Meaning**）或例句（**Examples**）。 |
| 词义匹配（Meaning Match） | 20 个不同的词 | 从单词本中的三个词里选出与释义相符的一个。 |

解锁造句练习后，计数器会从 **0/15** 开始记录接下来新增的 15 个词。新练习的 **NEW** 标记会保留到你第一次打开它。

### 玩转词义匹配

选中一个词后，再点一次或按 **Enter** 提交。提交前可以改选。点击某个选项旁的灯泡，就能看到该选项的一条例句。答题后可以复习各个词的释义，准备好后点击 **Next** 继续。

如果达到了目标却没有题目，请为至少三个词性相同、词义不同的词保存例句。例如，可以试试 *apple*、*chair* 和 *river* 这三个名词。

### 写作反馈

在 **Settings → AI Model** 中配置 DeepSeek 或自定义服务商，即可使用造句检查、作文指导等 AI 工具。你提交分析的文本会发送给所选的服务商。在造句练习中，你可以查看建议、应用或撤销修改，并在 **History** 或 **My usage** 中回顾之前的尝试。练习记录只保存在本机，不计入金词进度。作文指导仍处于实验阶段，雅思预估分数仅供练习参考。

## 词典与单词本

- **对比不同词典。** 在 Wiktionary、Free Dictionary、WordNet 和 Cambridge 之间切换。点击铅笔图标可以调整标签页顺序、隐藏或恢复标签页。每种词性下，保存过例句的义项会排在前面。
- **分析句子。** 点击搜索框旁的星光图标，让你配置的 AI 模型结合语境识别表达。点击义项旁的魔棒可以改写释义。在 **Settings → Dictionaries** 中选择 Precise（精确）、Accessible（通俗）或 Simple（简明）。
- **查找已保存的词。** 按单词、释义、例句或标签搜索，按日期、字母顺序、稀有度或例句数排序。新收录的词会显示 **NEW** 标记，直到你打开它。
- **复习金词。** 同一个词保存满五条例句就会成为金词。选择 **Gold** 筛选金词。在紧凑视图中，点击计数器可开关筛选，用 **←** 或 **→** 浏览。

### 自定义侧边栏

拖动图标可以调整顺序。把图标拖到红色垃圾桶上可以隐藏快捷入口，数据会保留。按 **Esc** 取消拖动，点击 **Undo** 恢复刚隐藏的入口。要恢复默认入口，请打开 **Settings → Appearance → Sidebar**。

在 **Settings → Lab** 中启用默认隐藏的词汇图谱（**Wordmap**）和记事本（**Notepad**）。你也可以从 Lab 打开例句时间线（**Sentence timeline**），按日期回顾例句，或进入练习中的作文指导（**Essay guidance**）。

外观设置还可以调整字号、强调色和动画。关闭动画后，Practice 上的小圆点表示有新练习。在 Omarchy 上，词咪可以跟随系统强调色和 Hyprland 的窗口圆角设置。

要重看交互式更新导览，请打开 **Settings → Developer → Notices**，选择对应版本的 **What’s New**。开发者预览可能会提前揭晓一些惊喜，想自己慢慢发现的话可以跳过这一页。

### 桌面版发音

在 **Settings → Dictionaries → Pronunciation** 中选择 IPA（默认）、Simplified（简易拼读）或 Both（同时显示）。简易拼读用近似拼写表示英语发音，大写字母标出主重音。已有的单词卡优先使用缓存的词典国际音标。遇到无法可靠转换的音时，仍会显示原始音标。

离线美式发音来自 [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690)（[许可证](../../src/cmudict/LICENSE)）。“US · by word”把词典中各个单词的读音组合起来，可能与实际连读或其他义项的读音不同。缺少读音时，可以向已启用的在线词典查询。如果仍然查不到，只有点击 **Estimate pronunciation with AI** 才会把词条发给你配置的服务商。推测的读音会单独标注并缓存。

## 同步与备份

打开 **Settings → Data & Sync**。通过云同步（**Cloud sync**）可以用 GitHub 连接多台设备。通过本地数据（**Local data**）可以离线导入、导出或恢复单词本。

### 连接 GitHub

1. Windows 的 ZIP 压缩包已包含 GitHub CLI。Arch Linux 用户请安装 `github-cli`，macOS 用户请安装 GitHub CLI（`gh`）。
2. 选择 **Connect GitHub**，再选择 **Sign in with GitHub**。词咪会使用 GitHub CLI 当前登录的账号，或打开浏览器让你登录。
3. 在其他设备上用同一账号连接。词咪会在需要时创建名为 `lexicon-notebook` 的私有仓库。

词咪会在启动时、编辑单词本后以及运行期间每分钟同步单词本和最近的查词记录。选择 **Sync now** 可立即检查。离线修改会等到能连接 GitHub 时再同步。选择 **Disconnect** 会停止本机同步，单词本和 GitHub CLI 的登录状态都会保留。

如果不同设备上同一个词的内容不一致，你可以选择保留哪个版本。如果同步将删除大量单词或例句，**Review removals** 会列出两端各自的改动。取消后，这些改动会保持待处理状态。

如果能通过 PATH 找到 Git，词咪会在本地保留一份浅克隆缓存，只传输增量改动。如果 Git 不可用或拉取失败，词咪会改用 GitHub API 传输完整文件。最近的查词记录单独同步。私有仓库的提交历史会保留之前的版本。同步使用紧凑的 JSON 格式，支持最大 100 MiB 的单词本。同步超过 1 MiB 的单词本前，请先更新所有设备上的应用。

### 手动迁移单词本

在原设备上选择 **Export wordbook**，再在目标设备上选择 **Import wordbook** 合并词条。实验版 Android 配套应用 v0.1.10 支持词典、单词本和日历。在手机的单词本页面选择 **Import Wordbook** 即可导入之前导出的文件。

### 单词本的本地备份

词咪在本机最多保留 30 份每日快照和 10 份安全备份。应用启动时会检查单词本，停止编辑 15 秒后、连续编辑满 5 分钟时，或正常退出时仍有未备份的改动，都会更新每日快照。数据没有变化则跳过备份。替换已有单词本、导入改动、删除单词、修改或删除例句，以及应用来自 GitHub 的改动之前，也会先保存一份安全备份。

打开 **Settings → Data & Sync → Restore backup**，选择快照或以前导出的 JSON 文件。手机上请点击单词本中的历史记录图标。恢复可以离线完成，会替换整个单词本、保留之前的文件并暂停 GitHub 同步。重新连接后即可与云端合并，并检查有冲突的词条。如果只想把词条合并到当前单词本，请选择 **Import wordbook**。

快照包含本地单词本的所有字段，包括仅保存在词典中的记录。快照不含记事本、练习、登录凭据或设置。在 Linux 上，备份目录是 `~/.local/state/lexicon/backups/`。`.json.br` 文件以 Brotli 压缩的 JSON 保存，包含格式版本和 SHA-256 校验和。备份未加密。为防止磁盘故障造成数据丢失，请在另一台设备上也保留一份。

## 快捷键

打开 **Settings → Shortcuts** 可以修改快捷键或恢复下列默认设置。在单词本中，按 `↑` 或 `↓` 选择上一个或下一个词，释义卡片会随之切换。

| 按键 | 操作 |
| --- | --- |
| `Enter` | 搜索或打开高亮的建议项 |
| `Ctrl+L` / `/` | 将焦点移到搜索框 |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | 切换词典来源 |
| `↑` `↓` | 在搜索建议或单词本词条之间移动 |
| `Esc` | 关闭建议列表、清空搜索内容或离开输入框 |
| `R` | 重试失败的查询 |
| `?` | 显示所有快捷键 |
| `Q` / `Ctrl+Q` | 退出 |

## 构建

在 Arch Linux 或 Omarchy 上，需要 `qmake6`、`make`、C++17 编译器、Brotli（`brotli`）、MessagePack C（`msgpack-c`）、Zstandard（`zstd`）以及带有 Qt Quick Controls 的 Qt 6。打包还需要 CMake 和 Arch 打包工具。在仓库根目录运行以下命令。最后一条会通过 makepkg 安装应用，之后可以从启动器打开。

```sh
bin/build     # build/lexicon
bin/test      # 构建并运行离屏测试
bin/install   # makepkg -fsi
```

## 源码导览

阅读[架构指南](../../docs/architecture.md)，了解数据流、存储边界和性能检查方法。

| 功能 | 文件 |
| --- | --- |
| 桌面版与 Android 界面 | [Main.qml](../../src/Main.qml), [Mobile.qml](../../src/Mobile.qml) |
| 查词与词典来源 | [backend.cpp](../../src/backend.cpp), [dictionary.cpp](../../src/dictionary.cpp) |
| 单词本与已保存的例句 | [NotebookView.qml](../../src/NotebookView.qml), [SentenceNotes.qml](../../src/SentenceNotes.qml) |
| 练习与出题 | [Practice.qml](../../src/Practice.qml), [MeaningMatch.js](../../src/MeaningMatch.js) |
| 本地存储、备份与同步 | [notebookstore.cpp](../../src/notebookstore.cpp), [notebookbackup.cpp](../../src/notebookbackup.cpp), [githubsync.cpp](../../src/githubsync.cpp) |

本地单词本采用 MessagePack 格式，用 Zstandard 压缩。有关文件布局、数据迁移和离线恢复命令，请参阅[存储与恢复指南](../../docs/storage-v2.md)。

桌面版的主题和翻译监听机制（[theme.cpp](../../src/theme.cpp) 和 [translator.cpp](../../src/translator.cpp)）参考了 Omacut（MIT，David Heinemeier Hansson）。

## 词典来源

词条数据来自 [Wiktionary](https://en.wiktionary.org/)（通过 [freedictionaryapi.com](https://freedictionaryapi.com/) 获取）、[dictionaryapi.dev](https://dictionaryapi.dev/) 和 [WordNet](https://wordnet.princeton.edu/)（通过 [Datamuse API](https://www.datamuse.com/api/) 获取）。Cambridge 的释义来自[非官方剑桥词典 API](https://github.com/chenelias/cambridge-dictionary-api)，其短语收录范围可能与剑桥词典官网不同。各来源沿用各自的许可协议。点击窗口底部的链接可打开相应来源的页面。

## 许可证

[MIT](../../LICENSE).
