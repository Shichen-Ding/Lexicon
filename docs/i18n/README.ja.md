[English](../../README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · **日本語** · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Русский](README.ru.md)

# <img src="../../pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> Lexicat

Lexicat は、Windows、macOS、Arch Linux（Omarchy を含む）で使える **オープンソースのデスクトップ英語辞書・語彙学習ツール** です。読書中に出会った文を、その文で使われている語義に紐づけて保存し、自分で集めた例文で練習できます。

「A plane **takes off** from a runway.」では飛行機が滑走路から離陸し、「A career **takes off** after a big break.」ではチャンスをつかんで仕事が軌道に乗ります。Lexicat はこの 2 文を *take off* の異なる語義に分けて保存します。だから Meaning Match では、学習中の語義に合ったヒントが表示されます。

[ブラウザーで3問試す（英語）](https://shichen-ding.github.io/lexicat/#demo) · [ダウンロード](#lexicat-を入手する) · [使い始める](#最初の例文を保存する) · [練習](#練習) · [同期とバックアップ](#同期とバックアップ) · [ビルド](#ビルド) · [問題を報告](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — 単語帳で「take off」の最初の語義に例文が 3 つ、次の語義に 2 つ表示されている様子](../../screenshot.png)

## Lexicat を入手する

現在配布しているファイルの名称は **Lexicon** のままです。単語帳、設定、同期用の非公開リポジトリはそのまま使えます。

> **v0.1.x から更新する場合** バージョン 0.2.0 でローカルの保存形式が変わりました。更新前に旧版のウィンドウをすべて閉じ、プロファイルのコピーを非公開の場所に保管し、クラウド上の現在の履歴にタグを付けてください。0.2.0 より前のバージョンでは移行後のプロファイルを開けません。先に [リリースノートと旧版に戻す手順](../../docs/storage-v2.md) をお読みください。

| 環境 | ダウンロード | インストール方法 |
| --- | --- | --- |
| Windows x64 | [デスクトップ版 ZIP](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | すべて展開して `lexicon.exe` を実行します。 |
| macOS 14+ · Apple silicon / Intel | [v0.2.3 ユニバーサル DMG](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | Lexicon を「アプリケーション」にドラッグします。試験版のためアドホック署名のみで、Apple の公証は受けていません。初回起動時に Gatekeeper が起動をブロックする場合があります。 |
| Arch Linux / Omarchy x86-64 | [v0.2.5 パッケージ](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.5/lexicon-0.2.5-1-x86_64.pkg.tar.zst) | ダウンロード先で `sudo pacman -U ./lexicon-0.2.5-1-x86_64.pkg.tar.zst` を実行します。 |
| Android | [v0.1.10 試験版 APK](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | 端末で APK をダウンロードし、開いてインストールします。 |

> **Arch Linux** — 別のアプリである [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon) がインストールされている場合は、このパッケージを上書きインストールしないでください。どちらも `/usr/bin/lexicon` を使用します。

Windows と Arch Linux にはパッチ版も配布します。macOS はマイナー版とメジャー版が対象です。旧版で更新の案内が表示されても DMG がない場合は、上の Mac 用リンクをご利用ください。

[デスクトップ版 v0.2.5 リリースノート](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.5) · インストール済みのバージョンは **Settings → Updates** で確認できます。

## 最初の例文を保存する

1. **Dictionary** で *take off* を検索し、飛行機が離陸する意味の語義を選びます。
2. その語義の横の **+** を押し、「The plane took off at dawn.」と入力して **Save sentence** を選びます。
3. **Wordbook** で *take off* を選び、**My sentences** を展開すると例文を読み返せます。**+** でさらに追加できます。

辞書検索と候補の表示にはオンラインサービスを使います。同期やエクスポートをしない限り、単語帳は端末内に保存されます。例文の保存と Meaning Match に AI サービスのアカウントは不要です。

## 練習

**Practice** で次の目標を確認できます。同じ単語やフレーズに例文をいくつ保存しても、1 語として数えます。

| 練習 | 利用できる時期 | 内容 |
| --- | --- | --- |
| 英作文（Essay Writing） | 最初から | 下書きを保存し、質問に沿って書き進め、推敲前後の文章を比較します。 |
| 短文作成（Sentence Writing） | 異なる 5 語を登録後 | 自分で選んだ単語やランダムに出た単語で、まず何も見ずに文を書きます。その後、ヒント（**Hint**）、意味（**Meaning**）、例文（**Examples**）を確認します。 |
| 語義クイズ（Meaning Match） | 異なる 20 語を登録後 | 単語帳から出題される 3 語のうち、定義に合うものを選びます。 |

Sentence Writing が使えるようになると、次の 15 語のカウントが **0/15** から始まります。新しい練習には初めて開くまで **NEW** が付きます。

### Meaning Match の遊び方

単語を選び、もう一度クリックするか **Enter** を押して回答を確定します。確定前なら選び直せます。電球を押すと、その選択肢の例文が 1 つ表示されます。回答後に各語の意味を確認し、準備ができたら **Next** で進みます。

目標を達成しても出題されない場合は、品詞が同じで意味の異なる単語を 3 語以上選び、それぞれに例文を保存してください。たとえば名詞の *apple*、*chair*、*river* で試せます。

### 作文へのフィードバック

**Settings → AI Model** で DeepSeek または任意のプロバイダーを設定すると、文のチェックや作文のアドバイスなどの AI 機能を利用できます。分析を依頼した文章はプロバイダーに送られます。Sentence Writing では提案を確認し、修正の適用や取り消しができます。以前の回答は **History** や **My usage** で見直せます。練習履歴はこの端末だけに保存され、Gold の判定には含まれません。作文支援は試験的な機能です。IELTS の推定バンドスコアは練習の目安としてください。

## 辞書と単語帳

- **辞書を比べる。** Wiktionary、Free Dictionary、WordNet、Cambridge を切り替えられます。鉛筆アイコンでタブの並べ替え、非表示、再表示ができます。品詞ごとに、例文を保存した語義から順に表示されます。
- **文を読み解く。** 検索欄の横の星を押すと、設定した AI モデルが文脈に沿って表現を抽出します。語義の横の杖で定義を言い換えられます。**Settings → Dictionaries** で Precise、Accessible、Simple から選べます。
- **登録した単語を探す。** 単語、定義、例文、タグで検索し、日付、アルファベット、希少度、例文数で並べ替えられます。新しい単語には初めて開くまで **NEW** が付きます。
- **Gold の単語を復習する。** 1 語に例文を 5 つ保存すると Gold になります。**Gold** を選ぶと一覧を絞り込めます。コンパクト表示ではカウンターをクリックして絞り込みを切り替え、**←** と **→** で移動します。

### サイドバーのカスタマイズ

アイコンをドラッグして並べ替えます。赤いごみ箱にドロップすると、データを残したままショートカットを隠せます。**Esc** で操作を中止し、**Undo** で隠した項目を戻せます。標準の項目を復元するには **Settings → Appearance → Sidebar** を開きます。

**Settings → Lab** では、初期状態で非表示の **Wordmap** と **Notepad** を有効にできます。Lab からは例文を日付ごとに振り返る **Sentence timeline** や、Practice の作文支援 **Essay guidance** も開けます。

外観設定では文字サイズ、アクセントカラー、アニメーションも変更できます。アニメーションを切ると、Practice の点が新しい練習を知らせます。Omarchy ではシステムのアクセントカラーと Hyprland のウィンドウの角の丸みに合わせられます。

新機能の体験ツアーをもう一度見るには、**Settings → Developer → Notices** で該当バージョンの **What’s New** を選びます。開発者向けプレビューには隠れた機能が登場することがあります。自分で発見したい方はこの項目を飛ばしてください。

### デスクトップ版の発音表記

**Settings → Dictionaries → Pronunciation** で IPA（国際音声記号、既定）、Simplified（簡易表記）、Both（両方）を選べます。簡易表記は英語の音をおおよそのつづりで示し、第一強勢を大文字で表します。既存のカードではキャッシュ済みの辞書の IPA を優先します。確実に変換できない音は元の IPA のまま表示します。

オフラインの米国式発音には [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690)（[ライセンス](../../src/cmudict/LICENSE)）を使用します。「US · by word」は辞書の単語ごとの発音をつなげるため、続けて発音する場合や語義が違う場合には実際の音と異なることがあります。不足分は有効な辞書サービスから取得できます。取得できなかった場合、**Estimate pronunciation with AI** を押したときだけ見出し語が設定先に送られます。推定結果には目印が付き、別にキャッシュされます。

## 同期とバックアップ

**Settings → Data & Sync** を開きます。**Cloud sync** は GitHub 経由で端末をつなぎます。**Local data** ではオフラインで単語帳をインポート、エクスポート、復元できます。

### GitHub に接続する

1. Windows 版 ZIP には GitHub CLI が含まれます。Arch Linux では `github-cli`、macOS では GitHub CLI（`gh`）をインストールします。
2. **Connect GitHub**、**Sign in with GitHub** の順に選びます。Lexicat は GitHub CLI で使用中のアカウントを使うか、ブラウザーでログイン画面を開きます。
3. ほかの端末も同じアカウントで接続します。必要に応じて非公開リポジトリ `lexicon-notebook` が作成されます。

起動時、単語帳の編集後、起動中は 1 分ごとに、単語帳と最近の検索履歴を同期します。**Sync now** ですぐ確認できます。オフライン時の変更は GitHub に接続できるまで保留されます。**Disconnect** はこの端末の同期を停止し、単語帳と GitHub CLI のログイン状態は保持します。

端末間で単語の内容が異なる場合は、残す版を選べます。多数の単語や例文が削除される場合、**Review removals** で双方の変更内容を確認できます。キャンセルすると変更は保留されます。

PATH に Git があると、履歴を限定したローカルキャッシュを保持し、差分だけを転送します。Git が使えない場合や取得に失敗した場合は GitHub API でファイル全体を転送します。最近の検索履歴は別に同期します。過去の版は非公開リポジトリのコミット履歴に残ります。同期にはコンパクトな JSON を使い、100 MiB までの単語帳に対応します。1 MiB を超える単語帳の同期前には全端末のアプリを更新してください。

### 単語帳を手動で移す

移行元で **Export wordbook**、移行先で **Import wordbook** を選んで項目を統合します。試験版の Android アプリ v0.1.10 は Dictionary、Wordbook、Calendar に対応しています。モバイル版の Wordbook で **Import Wordbook** を選ぶとエクスポートしたファイルを取り込めます。

### 単語帳のローカルバックアップ

端末に日ごとのスナップショットを最大 30 件、安全用のコピーを最大 10 件保存します。起動時に単語帳を確認し、編集が 15 秒途切れたとき、編集が 5 分続いたとき、未反映の変更がある状態で正常終了したときに当日のスナップショットを更新します。変更がなければ省略します。単語帳の置き換え、変更の取り込み、単語の削除、例文の修正や削除、GitHub からの変更の適用前にも安全用のコピーを作成します。

**Settings → Data & Sync → Restore backup** でスナップショットか以前エクスポートした JSON を選びます。モバイル版では単語帳の履歴アイコンを使います。オフラインでも復元できます。復元すると単語帳全体が置き換わり、以前のファイルは保持され、GitHub 同期は一時停止します。再接続してクラウドのデータと統合し、競合する単語を確認してください。現在の単語帳に項目を追加する場合は **Import wordbook** を使います。

スナップショットには辞書のみの記録を含むローカル単語帳の全フィールドが入ります。Notepad、Practice、認証情報、設定は含まれません。Linux の保存先は `~/.local/state/lexicon/backups/` です。`.json.br` ファイルは形式のバージョンと SHA-256 チェックサムを含む JSON を Brotli で圧縮したもので、暗号化されていません。ディスクの故障に備え、別の端末にもコピーを保管してください。

## ショートカット

**Settings → Shortcuts** でキーの割り当てを変更したり、以下の初期設定に戻したりできます。単語帳では `↑` と `↓` で前後の単語に移り、語義カードも切り替わります。

| キー | 操作 |
| --- | --- |
| `Enter` | 検索または選択中の候補を開く |
| `Ctrl+L` / `/` | 検索欄に移動 |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | 辞書を切り替える |
| `↑` `↓` | 候補または単語帳の単語を移動 |
| `Esc` | 候補を閉じる、検索を消去する、または入力欄から離れる |
| `R` | 失敗した検索を再試行 |
| `?` | 全ショートカットを表示 |
| `Q` / `Ctrl+Q` | 終了 |

## ビルド

Arch Linux または Omarchy では `qmake6`、`make`、C++17 コンパイラー、Brotli（`brotli`）、MessagePack C（`msgpack-c`）、Zstandard（`zstd`）、Qt Quick Controls を含む Qt 6 が必要です。パッケージ作成には CMake と Arch のパッケージ作成ツールも必要です。リポジトリのルートで以下を実行します。最後のコマンドでインストールするとランチャーから起動できます。

```sh
bin/build     # build/lexicon
bin/test      # 画面を表示しないテストをビルドして実行
bin/install   # makepkg -fsi
```

## ソースコード案内

データの流れ、保存領域の分担、性能の確認方法は [アーキテクチャガイド](../../docs/architecture.md) を参照してください。

| 分野 | ファイル |
| --- | --- |
| デスクトップ版と Android 版の画面 | [Main.qml](../../src/Main.qml), [Mobile.qml](../../src/Mobile.qml) |
| 検索と辞書サービス | [backend.cpp](../../src/backend.cpp), [dictionary.cpp](../../src/dictionary.cpp) |
| 単語帳と保存した例文 | [NotebookView.qml](../../src/NotebookView.qml), [SentenceNotes.qml](../../src/SentenceNotes.qml) |
| 練習と問題生成 | [Practice.qml](../../src/Practice.qml), [MeaningMatch.js](../../src/MeaningMatch.js) |
| ローカル保存、バックアップ、同期 | [notebookstore.cpp](../../src/notebookstore.cpp), [notebookbackup.cpp](../../src/notebookbackup.cpp), [githubsync.cpp](../../src/githubsync.cpp) |

ローカル単語帳は MessagePack を Zstandard で圧縮して保存します。ファイル構成、移行、オフライン復旧コマンドは [保存と復旧のガイド](../../docs/storage-v2.md) をご覧ください。

デスクトップ版でテーマと翻訳の変更を監視する [theme.cpp](../../src/theme.cpp) と [translator.cpp](../../src/translator.cpp) の実装は Omacut（MIT、David Heinemeier Hansson）を参考にしています。

## 辞書データの提供元

単語データは [freedictionaryapi.com](https://freedictionaryapi.com/) 経由の [Wiktionary](https://en.wiktionary.org/)、[dictionaryapi.dev](https://dictionaryapi.dev/)、[Datamuse API](https://www.datamuse.com/api/) 経由の [WordNet](https://wordnet.princeton.edu/) から取得します。Cambridge の定義には [非公式 Cambridge Dictionary API](https://github.com/chenelias/cambridge-dictionary-api) を使用するため、収録フレーズが公式サイトと異なることがあります。各提供元のライセンスが適用されます。ウィンドウ下部のリンクから提供元のページを開けます。

## ライセンス

[MIT](../../LICENSE).
