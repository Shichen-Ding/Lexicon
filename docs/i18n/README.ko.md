[English](../../README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · **한국어** · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Русский](README.ru.md)

# <img src="../../pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> Lexicat

Lexicat은 Windows, macOS, Arch Linux(Omarchy 포함)에서 쓰는 **오픈 소스 데스크톱 영어 사전이자 어휘 학습 도구**입니다. 책을 읽다가 만난 문장을 그 문맥에 꼭 맞는 단어의 뜻 아래에 저장하고, 직접 모은 예문으로 연습해 보세요.

“A plane **takes off** from a runway.”에서는 비행기가 활주로에서 이륙합니다. “A career **takes off** after a big break.”에서는 좋은 기회를 만나 경력이 꽃피기 시작합니다. Lexicat은 두 문장을 *take off*의 서로 다른 뜻에 나누어 저장합니다. 덕분에 Meaning Match에서 지금 배우는 뜻에 맞는 힌트를 볼 수 있습니다.

[브라우저에서 예제 3개 풀기 (영어)](https://shichen-ding.github.io/lexicat/#demo) · [다운로드](#lexicat-다운로드) · [시작하기](#첫-예문-저장하기) · [연습](#연습) · [동기화 및 백업](#동기화-및-백업) · [빌드](#빌드) · [문제 신고](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — 단어장에서 take off의 첫 번째 뜻 아래에 예문 세 개, 두 번째 뜻 아래에 두 개가 보이는 화면](../../screenshot.png)

## Lexicat 다운로드

현재 배포 파일에는 아직 **Lexicon**이라는 이름이 쓰입니다. 단어장과 설정, 동기화용 비공개 저장소는 그대로 유지됩니다.

> **v0.1.x에서 업데이트하시나요?** 0.2.0부터 로컬 저장 형식이 바뀌었습니다. 업데이트 전에 구버전 창을 모두 닫고 프로필 사본을 비공개 장소에 보관한 다음 클라우드 기록의 현재 커밋에 태그를 붙이세요. 0.2.0 이전 버전에서는 변환된 프로필을 열 수 없습니다. 먼저 [릴리스 노트와 이전 버전으로 돌아가는 방법](../../docs/storage-v2.md)을 읽어 주세요.

| 플랫폼 | 다운로드 | 설치 방법 |
| --- | --- | --- |
| Windows x64 | [데스크톱 ZIP](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | 압축을 모두 풀고 `lexicon.exe`를 실행하세요. |
| macOS 14+ · Apple silicon / Intel | [v0.2.3 유니버설 DMG](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | Lexicon을 응용 프로그램 폴더로 드래그하세요. 이 실험 버전은 임시 서명만 있고 Apple의 공증을 받지 않아 Gatekeeper가 첫 실행을 차단할 수 있습니다. |
| Arch Linux / Omarchy x86-64 | [v0.2.5 패키지](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.5/lexicon-0.2.5-1-x86_64.pkg.tar.zst) | 다운로드 폴더에서 `sudo pacman -U ./lexicon-0.2.5-1-x86_64.pkg.tar.zst`를 실행하세요. |
| Android | [v0.1.10 실험용 APK](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | 기기에 APK를 내려받고 열어서 설치하세요. |

> **Arch Linux** — 다른 앱인 [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon) 패키지가 이미 설치되어 있다면 이 패키지로 덮어쓰지 마세요. 두 앱 모두 `/usr/bin/lexicon`을 사용합니다.

Windows와 Arch Linux에는 패치 버전도 배포합니다. macOS에는 마이너 및 메이저 버전을 배포합니다. 구버전에서 업데이트 알림이 뜨지만 DMG가 없다면 위의 Mac 링크를 사용하세요.

[데스크톱 v0.2.5 릴리스 노트](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.5) · 설치된 버전은 **Settings → Updates**에서 확인하세요.

## 첫 예문 저장하기

1. **Dictionary**에서 *take off*를 검색하고 비행기가 이륙한다는 뜻을 찾으세요.
2. 뜻 옆의 **+** 를 누르고 “The plane took off at dawn.”을 입력한 뒤 **Save sentence**를 선택하세요.
3. **Wordbook**에서 *take off*를 선택하세요. **My sentences**를 펼치면 예문을 다시 볼 수 있습니다. **+** 로 다른 예문도 추가해 보세요.

사전 검색과 추천에는 온라인 서비스를 사용합니다. 직접 동기화하거나 내보내지 않는 한 단어장은 기기에만 저장됩니다. AI 계정 없이도 예문을 저장하고 Meaning Match를 즐길 수 있습니다.

## 연습

**Practice**에서 다음 목표를 확인하세요. 한 단어나 구문에 예문을 여러 개 저장해도 한 번만 셉니다.

| 연습 | 시작 조건 | 방법 |
| --- | --- | --- |
| 에세이 쓰기(Essay Writing) | 바로 사용 가능 | 초안을 저장하고 안내 질문에 따라 글을 쓴 뒤 수정 전후를 비교합니다. |
| 문장 쓰기(Sentence Writing) | 서로 다른 단어 5개 | 직접 고르거나 무작위로 뽑은 단어로 기억에 의지해 문장을 씁니다. 그다음 힌트(**Hint**), 뜻(**Meaning**), 예문(**Examples**)을 확인합니다. |
| 뜻 맞히기(Meaning Match) | 서로 다른 단어 20개 | 단어장에서 뽑은 세 단어 중 주어진 뜻에 맞는 단어를 찾습니다. |

Sentence Writing이 열리면 다음 15개 단어를 세는 카운터가 **0/15**에서 시작합니다. 새 연습에는 처음 열 때까지 **NEW** 표시가 붙습니다.

### Meaning Match 즐기기

단어를 선택한 뒤 한 번 더 클릭하거나 **Enter**를 눌러 제출하세요. 제출 전에는 선택을 바꿀 수 있습니다. 전구를 누르면 해당 선택지의 예문이 하나씩 나타납니다. 답을 제출한 뒤 각 단어의 뜻을 복습하고 준비되면 **Next**를 누르세요.

목표를 달성했는데도 문제가 나오지 않으면 품사가 같고 뜻이 다른 단어 세 개 이상에 각각 예문을 저장하세요. 예를 들어 명사 *apple*, *chair*, *river*로 시도해 보세요.

### 글쓰기 피드백

**Settings → AI Model**에서 DeepSeek 또는 원하는 제공업체를 설정하면 문장 검사, 에세이 지도 등 AI 도구를 사용할 수 있습니다. 분석을 요청한 글은 해당 업체로 전송됩니다. Sentence Writing에서는 제안을 검토하고 수정을 적용하거나 취소할 수 있습니다. 이전 답안은 **History** 또는 **My usage**에서 확인하세요. 연습 기록은 이 기기에만 남으며 Gold 달성에는 반영되지 않습니다. 에세이 지도는 실험 기능입니다. 예상 IELTS 밴드 점수는 연습용으로만 참고하세요.

## 사전과 단어장

- **사전 비교하기.** Wiktionary, Free Dictionary, WordNet, Cambridge 사이를 전환하세요. 연필 아이콘으로 탭 순서를 바꾸거나 탭을 숨기고 복원할 수 있습니다. 각 품사에서 예문을 저장한 뜻이 먼저 나옵니다.
- **문장 살펴보기.** 검색창 옆 반짝임 아이콘을 누르면 설정한 AI 모델이 문맥에 맞는 표현을 찾아냅니다. 뜻 옆 마법봉으로 풀이를 바꿔 쓸 수 있습니다. **Settings → Dictionaries**에서 Precise, Accessible, Simple 중 하나를 선택하세요.
- **저장한 단어 찾기.** 단어, 뜻, 문장, 태그로 검색하고 날짜, 알파벳, 희귀도, 예문 수에 따라 정렬하세요. 새 단어에는 처음 열 때까지 **NEW** 표시가 붙습니다.
- **Gold 단어 복습하기.** 한 단어에 예문 다섯 개를 저장하면 Gold가 됩니다. **Gold**를 선택해 목록을 필터링하세요. 간략 보기에서는 카운터를 클릭해 필터를 켜고 끄며 **←** 또는 **→** 로 이동합니다.

### 사이드바 맞춤 설정

아이콘을 드래그해 순서를 바꾸거나 빨간 휴지통에 놓아 데이터를 유지한 채 바로가기만 숨기세요. **Esc**로 취소하거나 **Undo**로 숨긴 바로가기를 복원할 수 있습니다. 기본 바로가기를 복원하려면 **Settings → Appearance → Sidebar**를 여세요.

**Settings → Lab**에서 기본적으로 숨겨진 **Wordmap**과 **Notepad**를 켤 수 있습니다. Lab에서 날짜별로 예문을 돌아보는 **Sentence timeline**과 Practice의 에세이 지도 기능인 **Essay guidance**도 열 수 있습니다.

모양 설정에서는 글자 크기, 강조색, 애니메이션도 조정합니다. 애니메이션을 끄면 Practice에 점이 나타나 새 연습을 알립니다. Omarchy에서는 시스템 강조색과 Hyprland 창 모서리의 둥근 정도를 그대로 적용할 수 있습니다.

새 기능을 직접 체험하는 안내를 다시 보려면 **Settings → Developer → Notices**에서 해당 버전의 **What’s New**를 선택하세요. 개발자 미리 보기에는 숨은 기능이 드러날 수 있습니다. 직접 발견하고 싶다면 이 부분은 건너뛰세요.

### 데스크톱 발음 표기

**Settings → Dictionaries → Pronunciation**에서 IPA(국제 음성 기호, 기본값), Simplified(간이 표기), Both(둘 다)를 선택하세요. 간이 표기는 영어 소리와 비슷한 철자를 쓰고 주강세를 대문자로 표시합니다. 기존 카드는 캐시된 사전의 IPA를 우선 사용합니다. 변환이 불확실한 소리는 원래 IPA로 남습니다.

오프라인 미국식 발음은 [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690)([라이선스](../../src/cmudict/LICENSE))를 사용합니다. “US · by word”는 개별 단어의 사전 발음을 이어 붙이므로 실제로 이어 말하거나 다른 뜻으로 쓸 때와 발음이 다를 수 있습니다. 빠진 발음은 활성화된 사전 서비스에서 찾습니다. 그래도 찾지 못하면 **Estimate pronunciation with AI**를 클릭할 때만 표제어를 설정한 업체에 보냅니다. 추정 발음은 따로 표시하고 별도로 캐시합니다.

## 동기화 및 백업

**Settings → Data & Sync**를 여세요. **Cloud sync**는 GitHub를 통해 기기를 연결합니다. **Local data**에서는 오프라인으로 단어장을 가져오거나 내보내고 복원할 수 있습니다.

### GitHub 연결하기

1. Windows ZIP에는 GitHub CLI가 포함되어 있습니다. Arch Linux에서는 `github-cli`를, macOS에서는 GitHub CLI(`gh`)를 설치하세요.
2. **Connect GitHub**를 선택하고 **Sign in with GitHub**를 누르세요. Lexicat은 현재 GitHub CLI 계정을 사용하거나 브라우저에서 로그인 화면을 엽니다.
3. 다른 기기도 같은 계정으로 연결하세요. 필요하면 Lexicat이 `lexicon-notebook`이라는 비공개 저장소를 만듭니다.

Lexicat은 시작할 때, 단어장을 편집한 뒤, 실행 중에는 1분마다 단어장과 최근 검색 기록을 동기화합니다. **Sync now**를 누르면 바로 확인합니다. 오프라인 변경 사항은 GitHub에 연결될 때까지 대기합니다. **Disconnect**는 이 기기의 동기화를 중단하며 단어장과 GitHub CLI 로그인 상태를 유지합니다.

기기마다 같은 단어의 내용이 다르면 남길 버전을 선택하세요. 많은 단어나 문장이 삭제될 예정이면 **Review removals**에서 양쪽의 변경 사항을 보여 줍니다. 취소하면 변경 사항이 보류됩니다.

PATH에 Git이 있으면 기록 일부만 로컬에 캐시하고 변경분만 전송합니다. Git을 사용할 수 없거나 가져오기에 실패하면 GitHub API로 파일 전체를 전송합니다. 최근 검색 기록은 따로 동기화합니다. 이전 버전은 비공개 저장소의 커밋 기록에 남습니다. 동기화에는 간결한 JSON 형식을 사용하며 최대 100 MiB의 단어장을 지원합니다. 1 MiB가 넘는 단어장을 동기화하기 전에 모든 기기의 앱을 업데이트하세요.

### 단어장 직접 옮기기

원래 기기에서 **Export wordbook**을 선택하고 대상 기기에서 **Import wordbook**을 선택해 항목을 합치세요. 실험용 Android 보조 앱 v0.1.10은 Dictionary, Wordbook, Calendar를 지원합니다. 모바일 Wordbook 화면에서 **Import Wordbook**으로 내보낸 파일을 불러오세요.

### 단어장 로컬 백업

기기에 일별 스냅샷을 최대 30개, 안전 사본을 최대 10개 보관합니다. 시작할 때 단어장을 확인하고, 편집을 멈춘 지 15초가 지나거나 5분간 계속 편집하거나 저장할 변경 사항이 있는 상태에서 정상 종료하면 당일 스냅샷을 갱신합니다. 바뀐 내용이 없으면 건너뜁니다. 기존 단어장 교체, 변경 사항 가져오기, 단어 삭제, 문장 수정 또는 삭제, GitHub 변경 사항 적용 전에도 안전 사본을 만듭니다.

**Settings → Data & Sync → Restore backup**에서 스냅샷이나 예전에 내보낸 JSON을 선택하세요. 모바일에서는 단어장의 기록 아이콘을 사용하세요. 오프라인에서도 복원할 수 있습니다. 복원하면 단어장 전체가 교체되고 이전 파일은 보존되며 GitHub 동기화가 일시 중지됩니다. 다시 연결해 클라우드 데이터와 합치고 충돌하는 단어를 검토하세요. 현재 단어장에 항목을 합치려면 **Import wordbook**을 사용하세요.

스냅샷에는 사전에만 있는 기록을 포함해 로컬 단어장의 모든 필드가 들어갑니다. Notepad, Practice, 인증 정보와 설정은 제외됩니다. Linux의 저장 위치는 `~/.local/state/lexicon/backups/`입니다. `.json.br` 파일에는 형식 버전과 SHA-256 체크섬이 포함된 JSON이 Brotli로 압축되어 있습니다. 암호화되지 않으므로 보관에 유의하세요. 디스크 고장에 대비해 다른 기기에도 사본을 보관하세요.

## 단축키

**Settings → Shortcuts**에서 키를 바꾸거나 아래 기본값으로 되돌리세요. 단어장에서 `↑`와 `↓`로 이전 단어나 다음 단어로 이동하면 뜻 카드도 함께 바뀝니다.

| 키 | 동작 |
| --- | --- |
| `Enter` | 검색하거나 강조된 추천 항목 열기 |
| `Ctrl+L` / `/` | 검색창으로 이동 |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | 사전 전환 |
| `↑` `↓` | 추천 항목 또는 단어장 단어 사이 이동 |
| `Esc` | 추천 닫기, 검색 내용 지우기 또는 입력란에서 나가기 |
| `R` | 실패한 검색 다시 시도 |
| `?` | 모든 단축키 보기 |
| `Q` / `Ctrl+Q` | 종료 |

## 빌드

Arch Linux 또는 Omarchy에서는 `qmake6`, `make`, C++17 컴파일러, Brotli(`brotli`), MessagePack C(`msgpack-c`), Zstandard(`zstd`), Qt Quick Controls가 포함된 Qt 6이 필요합니다. 패키징에는 CMake와 Arch 패키징 도구도 필요합니다. 저장소 루트에서 다음 명령을 실행하세요. 마지막 명령으로 앱을 설치하면 런처에서 실행할 수 있습니다.

```sh
bin/build     # build/lexicon
bin/test      # 화면 없이 실행하는 테스트 빌드 및 실행
bin/install   # makepkg -fsi
```

## 소스 코드 안내

데이터 흐름, 저장 영역의 구분, 성능 점검 방법은 [아키텍처 안내서](../../docs/architecture.md)를 참고하세요.

| 영역 | 파일 |
| --- | --- |
| 데스크톱 및 Android 화면 | [Main.qml](../../src/Main.qml), [Mobile.qml](../../src/Mobile.qml) |
| 검색과 사전 제공처 | [backend.cpp](../../src/backend.cpp), [dictionary.cpp](../../src/dictionary.cpp) |
| 단어장과 저장한 예문 | [NotebookView.qml](../../src/NotebookView.qml), [SentenceNotes.qml](../../src/SentenceNotes.qml) |
| 연습과 문제 생성 | [Practice.qml](../../src/Practice.qml), [MeaningMatch.js](../../src/MeaningMatch.js) |
| 로컬 저장, 백업 및 동기화 | [notebookstore.cpp](../../src/notebookstore.cpp), [notebookbackup.cpp](../../src/notebookbackup.cpp), [githubsync.cpp](../../src/githubsync.cpp) |

로컬 단어장은 MessagePack을 Zstandard로 압축해 저장합니다. 파일 구조, 마이그레이션, 오프라인 복구 명령은 [저장 및 복구 안내서](../../docs/storage-v2.md)를 참고하세요.

데스크톱에서 테마와 번역 변경을 감지하는 [theme.cpp](../../src/theme.cpp) 및 [translator.cpp](../../src/translator.cpp)의 코드는 Omacut(MIT, David Heinemeier Hansson)을 참고했습니다.

## 사전 출처

단어 데이터는 [freedictionaryapi.com](https://freedictionaryapi.com/)을 통한 [Wiktionary](https://en.wiktionary.org/), [dictionaryapi.dev](https://dictionaryapi.dev/), [Datamuse API](https://www.datamuse.com/api/)를 통한 [WordNet](https://wordnet.princeton.edu/)에서 가져옵니다. Cambridge 뜻풀이는 [비공식 Cambridge Dictionary API](https://github.com/chenelias/cambridge-dictionary-api)로 가져오며 수록된 구문은 Cambridge 웹사이트와 다를 수 있습니다. 출처별로 각자의 라이선스가 적용됩니다. 창 하단의 링크를 누르면 해당 출처의 페이지가 열립니다.

## 라이선스

[MIT](../../LICENSE).
