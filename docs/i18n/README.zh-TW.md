[English](../../README.md) · [简体中文](README.zh-CN.md) · **繁體中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Русский](README.ru.md)

# <img src="../../pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> 詞咪（Lexicat）

詞咪（Lexicat）是一款**開放原始碼的桌面英語辭典和詞彙學習工具**，支援 Windows、macOS 和 Arch Linux（包括 Omarchy）。閱讀時遇到好句子，可以把它存到單字對應的義項下，再用自己收集的例句練習。

飛機從跑道上起飛（A plane **takes off** from a runway.），一個人的事業也可能在遇到良機後騰飛（A career **takes off** after a big break.）。詞咪會把這兩個句子分別存到 *take off* 的不同義項下。這樣，玩 Meaning Match 時，提示就能對應你正在學的詞義。

[在瀏覽器中試做 3 道題（英文）](https://shichen-ding.github.io/lexicat/#demo) · [下載](#下載-lexicat) · [快速上手](#儲存第一個例句) · [練習](#練習) · [同步與備份](#同步與備份) · [建置](#建置) · [回報問題](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — 單字本中 take off 的第一個義項下有三個例句，第二個義項下有兩個](../../screenshot.png)

## 下載 Lexicat

現有下載檔案仍沿用 **Lexicon** 這個名字。你的單字本、設定和用於同步的私人儲存庫都保留在原處。

> **從 v0.1.x 升級？** 0.2.0 版啟用了新的本機儲存格式。升級前請關閉舊版的所有視窗，將整個使用者資料目錄備份到私人空間，並在雲端為目前的提交打上標籤。0.2.0 之前的版本無法開啟升級後的使用者資料。請先閱讀[版本說明與還原指南](../../docs/storage-v2.md)。

| 平台 | 下載 | 安裝方法 |
| --- | --- | --- |
| Windows x64 | [桌面版 ZIP](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | 完整解壓後執行 `lexicon.exe`。 |
| macOS 14+ · Apple silicon / Intel | [v0.2.3 通用版 DMG](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | 將 Lexicon 拖入「應用程式」資料夾。這個實驗版採用臨時簽名，未經 Apple 公證，首次啟動時可能被 Gatekeeper 攔截。 |
| Arch Linux / Omarchy x86-64 | [v0.2.4 套件](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.4/lexicon-0.2.4-1-x86_64.pkg.tar.zst) | 在下載目錄中執行 `sudo pacman -U ./lexicon-0.2.4-1-x86_64.pkg.tar.zst`。 |
| Android | [v0.1.10 實驗版 APK](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | 在裝置上下載並開啟 APK 即可安裝。 |

> **Arch Linux** — 如果已安裝另一款應用程式 [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon)，請勿用此套件覆蓋它。兩者都使用 `/usr/bin/lexicon`。

Windows 和 Arch Linux 會收到修補程式更新。macOS 隨次版本和主版本更新。如果舊版提示有更新卻沒有 DMG 檔案，請使用上面的 Mac 下載連結。

[桌面版 v0.2.4 更新說明](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.4) · 在 **Settings → Updates** 中檢視已安裝的版本。

## 儲存第一個例句

1. 開啟辭典（**Dictionary**），搜尋 *take off*，找到表示飛機離地起飛的義項。
2. 點選該義項旁的 **+**，輸入「The plane took off at dawn.」，然後點選 **Save sentence**。
3. 開啟單字本（**Wordbook**），選擇 *take off*，展開 **My sentences** 即可檢視剛才的例句。點選 **+** 可以繼續新增。

查詞和搜尋建議需要聯網。除非你主動同步或匯出，否則單字本只儲存在裝置上。儲存例句和玩 Meaning Match 都不需要 AI 帳號。

## 練習

開啟 **Practice** 檢視下一個目標。每個單字或片語只計一次，即使你為它儲存了多個例句。

| 練習 | 解鎖條件 | 練習方式 |
| --- | --- | --- |
| 作文練習（Essay Writing） | 立即可用 | 儲存草稿，根據引導問題逐步寫作，對比修改前後的版本。 |
| 造句練習（Sentence Writing） | 5 個不同的詞 | 自己選詞或隨機抽取一個詞。先憑記憶造句，再檢視提示（**Hint**）、釋義（**Meaning**）或例句（**Examples**）。 |
| 詞義配對（Meaning Match） | 20 個不同的詞 | 從單字本中的三個詞裡選出與釋義相符的一個。 |

解鎖造句練習後，計數器會從 **0/15** 開始記錄接下來新增的 15 個詞。新練習的 **NEW** 標記會保留到你第一次開啟它。

### 如何玩詞義配對

選中一個詞後，再點一次或按 **Enter** 提交。提交前可以改選。點選某個選項旁的燈泡，就能看到該選項的一個例句。答題後可以複習各個詞的釋義，準備好後點擊 **Next** 繼續。

如果達到了目標卻沒有題目，請為至少三個詞性相同、詞義不同的詞儲存例句。例如，可以試試 *apple*、*chair* 和 *river* 這三個名詞。

### 寫作回饋

在 **Settings → AI Model** 中設定 DeepSeek 或自訂服務商，即可使用造句檢查、作文指導等 AI 工具。你送交分析的文字會傳送給所選的服務商。在造句練習中，你可以檢視建議、套用或復原修改，並在 **History** 或 **My usage** 中回顧之前的嘗試。練習記錄只儲存在本機，不計入金詞進度。作文指導仍處於實驗階段，雅思預估分數僅供練習參考。

## 辭典與單字本

- **對比不同辭典。** 在 Wiktionary、Free Dictionary、WordNet 和 Cambridge 之間切換。點選鉛筆圖示可以調整分頁順序、隱藏或恢復分頁。每種詞性下，儲存過例句的義項會排在前面。
- **分析句子。** 點選搜尋框旁的星光圖示，讓你設定的 AI 模型結合語境識別表達。點選義項旁的魔杖可以改寫釋義。在 **Settings → Dictionaries** 中選擇 Precise（精確）、Accessible（通俗）或 Simple（簡明）。
- **查詢已儲存的詞。** 按單字、釋義、例句或標籤搜尋，按日期、字母順序、稀有度或例句數排序。新收錄的詞會顯示 **NEW** 標記，直到你開啟它。
- **複習金詞。** 同一個詞儲存滿五個例句就會成為金詞。選擇 **Gold** 篩選金詞。在精簡檢視中，點選計數器可開關篩選，用 **←** 或 **→** 瀏覽。

### 自訂側邊欄

拖曳圖示可以調整順序。把圖示拖到紅色垃圾桶上可以隱藏快捷入口，資料會保留。按 **Esc** 取消拖曳，點選 **Undo** 恢復剛隱藏的入口。要恢復預設入口，請開啟 **Settings → Appearance → Sidebar**。

在 **Settings → Lab** 中啟用預設隱藏的詞彙圖譜（**Wordmap**）和記事本（**Notepad**）。你也可以從 Lab 開啟例句時間軸（**Sentence timeline**），按日期回顧例句，或進入練習中的作文指導（**Essay guidance**）。

外觀設定還可以調整字型大小、強調色和動畫。關閉動畫後，Practice 上的小圓點表示有新練習。在 Omarchy 上，詞咪可以跟隨系統強調色和 Hyprland 的視窗圓角設定。

要重看互動式更新導覽，請開啟 **Settings → Developer → Notices**，選擇對應版本的 **What’s New**。開發者預覽可能會提前揭曉一些驚喜，想自己慢慢發現的話可以跳過這一頁。

### 桌面版發音

在 **Settings → Dictionaries → Pronunciation** 中選擇 IPA（預設）、Simplified（簡易拼讀）或 Both（同時顯示）。簡易拼讀用近似拼寫表示英語發音，大寫字母標出主重音。已有的單字卡優先使用快取的辭典國際音標。遇到無法可靠轉換的音時，仍會顯示原始音標。

離線美式發音來自 [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690)（[授權條款](../../src/cmudict/LICENSE)）。「US · by word」把辭典中各個單字的讀音組合起來，可能與實際連讀或其他義項的讀音不同。缺少讀音時，可以向已啟用的線上辭典查詢。如果仍然查不到，只有點選 **Estimate pronunciation with AI** 才會把詞條發給你設定的服務商。推測的讀音會單獨標註並快取。

## 同步與備份

開啟 **Settings → Data & Sync**。透過雲端同步（**Cloud sync**）可以用 GitHub 連線多臺裝置。透過本機資料（**Local data**）可以離線匯入、匯出或恢復單字本。

### 連線 GitHub

1. Windows 的 ZIP 壓縮包已包含 GitHub CLI。Arch Linux 使用者請安裝 `github-cli`，macOS 使用者請安裝 GitHub CLI（`gh`）。
2. 選擇 **Connect GitHub**，再選擇 **Sign in with GitHub**。詞咪會使用 GitHub CLI 目前的登入的帳號，或開啟瀏覽器讓你登入。
3. 在其他裝置上用同一帳號連線。詞咪會在需要時建立名為 `lexicon-notebook` 的私人儲存庫。

詞咪會在啟動時、編輯單字本後以及執行期間每分鐘同步單字本和最近的查詞記錄。選擇 **Sync now** 可立即檢查。離線修改會等到能連線 GitHub 時再同步。選擇 **Disconnect** 會停止本機同步，單字本和 GitHub CLI 的登入狀態都會保留。

如果不同裝置上同一個詞的內容不一致，你可以選擇保留哪個版本。如果同步將刪除大量單字或例句，**Review removals** 會列出兩端各自的改動。取消後，這些改動會保持待處理狀態。

如果能透過 PATH 找到 Git，詞咪會在本機快取一份淺層複本，只傳輸增量改動。如果 Git 不可用或拉取失敗，詞咪會改用 GitHub API 傳輸完整檔案。最近的查詞記錄單獨同步。私人儲存庫的提交記錄會保留之前的版本。同步使用緊湊的 JSON 格式，支援最大 100 MiB 的單字本。同步超過 1 MiB 的單字本前，請先更新所有裝置上的應用。

### 手動遷移單字本

在原裝置上選擇 **Export wordbook**，再在目標裝置上選擇 **Import wordbook** 合併詞條。實驗版 Android 配套應用 v0.1.10 支援辭典、單字本和日曆。在手機的單字本頁面選擇 **Import Wordbook** 即可匯入之前匯出的檔案。

### 單字本的本機備份

詞咪在本機最多保留 30 份每日快照和 10 份安全備份。應用啟動時會檢查單字本，停止編輯 15 秒後、連續編輯滿 5 分鐘時，或正常結束時仍有未備份的改動，都會更新每日快照。資料沒有變化則跳過備份。替換已有單字本、匯入改動、刪除單字、修改或刪除例句，以及套用來自 GitHub 的變更之前，也會先儲存一份安全備份。

開啟 **Settings → Data & Sync → Restore backup**，選擇快照或以前匯出的 JSON 檔案。手機上請點選單字本中的歷史記錄圖示。恢復可以離線完成，會替換整個單字本、保留之前的檔案並暫停 GitHub 同步。重新連線後即可與雲端合併，並檢查有衝突的詞條。如果只想把詞條合併到目前的單字本，請選擇 **Import wordbook**。

快照包含本機單字本的所有欄位，包括僅儲存在辭典中的記錄。快照不含記事本、練習、登入憑據或設定。在 Linux 上，備份目錄是 `~/.local/state/lexicon/backups/`。`.json.br` 檔案以 Brotli 壓縮的 JSON 儲存，包含格式版本和 SHA-256 檢查碼。備份未加密。為防止磁碟故障造成資料遺失，請在另一臺裝置上也保留一份。

## 快速鍵

開啟 **Settings → Shortcuts** 可以修改快速鍵或恢復下列預設設定。在單字本中，按 `↑` 或 `↓` 選擇上一個或下一個詞，釋義卡片會隨之切換。

| 按鍵 | 操作 |
| --- | --- |
| `Enter` | 搜尋或開啟反白的建議 |
| `Ctrl+L` / `/` | 將焦點移到搜尋框 |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | 切換辭典來源 |
| `↑` `↓` | 在搜尋建議或單字本詞條之間移動 |
| `Esc` | 關閉建議列表、清空搜尋內容或離開輸入框 |
| `R` | 重試失敗的查詢 |
| `?` | 顯示所有快速鍵 |
| `Q` / `Ctrl+Q` | 結束 |

## 建置

在 Arch Linux 或 Omarchy 上，需要 `qmake6`、`make`、C++17 編譯器、Brotli（`brotli`）、MessagePack C（`msgpack-c`）、Zstandard（`zstd`）以及帶有 Qt Quick Controls 的 Qt 6。打包還需要 CMake 和 Arch 打包工具。在儲存庫根目錄執行以下命令。最後一條會透過 makepkg 安裝應用，之後可以從啟動器開啟。

```sh
bin/build     # build/lexicon
bin/test      # 建置並執行離屏測試
bin/install   # makepkg -fsi
```

## 原始碼導覽

閱讀[架構指南](../../docs/architecture.md)，瞭解資料流、儲存邊界和效能檢查方法。

| 功能 | 檔案 |
| --- | --- |
| 桌面版與 Android 介面 | [Main.qml](../../src/Main.qml), [Mobile.qml](../../src/Mobile.qml) |
| 查詞與辭典來源 | [backend.cpp](../../src/backend.cpp), [dictionary.cpp](../../src/dictionary.cpp) |
| 單字本與已儲存的例句 | [NotebookView.qml](../../src/NotebookView.qml), [SentenceNotes.qml](../../src/SentenceNotes.qml) |
| 練習與出題 | [Practice.qml](../../src/Practice.qml), [MeaningMatch.js](../../src/MeaningMatch.js) |
| 本機儲存、備份與同步 | [notebookstore.cpp](../../src/notebookstore.cpp), [notebookbackup.cpp](../../src/notebookbackup.cpp), [githubsync.cpp](../../src/githubsync.cpp) |

本機單字本採用 MessagePack 格式，用 Zstandard 壓縮。有關檔案佈局、資料遷移和離線恢復命令，請參閱[儲存與恢復指南](../../docs/storage-v2.md)。

桌面版的主題和翻譯監聽機制（[theme.cpp](../../src/theme.cpp) 和 [translator.cpp](../../src/translator.cpp)）參考了 Omacut（MIT，David Heinemeier Hansson）。

## 辭典來源

詞條資料來自 [Wiktionary](https://en.wiktionary.org/)（透過 [freedictionaryapi.com](https://freedictionaryapi.com/) 獲取）、[dictionaryapi.dev](https://dictionaryapi.dev/) 和 [WordNet](https://wordnet.princeton.edu/)（透過 [Datamuse API](https://www.datamuse.com/api/) 獲取）。Cambridge 的釋義來自[非官方劍橋辭典 API](https://github.com/chenelias/cambridge-dictionary-api)，其片語收錄範圍可能與劍橋辭典官網不同。各來源沿用各自的授權條款。點選視窗底部的連結可開啟相應來源的頁面。

## 授權條款

[MIT](../../LICENSE).
