[English](../../README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · **Deutsch** · [Español](README.es.md) · [Русский](README.ru.md)

# <img src="../../pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> Lexicat

Lexicat ist ein **quelloffenes Englischwörterbuch mit Vokabeltrainer** für den Desktop unter Windows, macOS und Arch Linux (einschließlich Omarchy). Speichere Sätze aus deiner Lektüre bei der passenden Wortbedeutung und übe anschließend mit deinen eigenen Beispielen.

„A plane **takes off** from a runway.“ Ein Flugzeug hebt ab. „A career **takes off** after a big break.“ Eine Karriere kommt nach dem Durchbruch in Schwung. Lexicat ordnet diese Sätze unterschiedlichen Bedeutungen von *take off* zu. So passt jeder Hinweis in Meaning Match zur Bedeutung, die du gerade lernst.

[3 Beispiele im Browser ausprobieren (Englisch)](https://shichen-ding.github.io/lexicat/#demo) · [Download](#lexicat-herunterladen) · [Erste Schritte](#den-ersten-satz-speichern) · [Übungen](#übungen) · [Synchronisierung und Sicherungen](#synchronisierung-und-sicherungen) · [Kompilieren](#kompilieren) · [Problem melden](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — Vokabelheft mit drei Beispielen zur ersten und zwei zur zweiten Bedeutung von „take off“](../../screenshot.png)

## Lexicat herunterladen

Die Downloads tragen noch den Namen **Lexicon**. Dein Vokabelheft, deine Einstellungen und dein privates Repository für die Synchronisierung bleiben erhalten.

> **Du aktualisierst von v0.1.x?** Seit Version 0.2.0 werden lokale Daten in einem neuen Format gespeichert. Schließe vor dem Update alle Fenster älterer Versionen, lege eine private Kopie deines Profils an und markiere den aktuellen Stand in der Cloud mit einem Tag. Versionen vor 0.2.0 können ein umgestelltes Profil nicht öffnen. Lies zuerst die [Versionshinweise und die Anleitung zur Rückkehr zur alten Version](../../docs/storage-v2.md).

| Plattform | Download | Installation |
| --- | --- | --- |
| Windows x64 | [ZIP für den Desktop](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | Entpacke das gesamte Archiv und starte `lexicon.exe`. |
| macOS 14+ · Apple silicon / Intel | [Universelles DMG v0.2.3](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | Ziehe Lexicon in den Ordner „Programme“. Diese experimentelle Version hat eine Ad-hoc-Signatur und wurde von Apple nicht notarisiert. Gatekeeper kann den ersten Start blockieren. |
| Arch Linux / Omarchy x86-64 | [Paket v0.2.5](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.5/lexicon-0.2.5-1-x86_64.pkg.tar.zst) | Führe im Downloadordner `sudo pacman -U ./lexicon-0.2.5-1-x86_64.pkg.tar.zst` aus. |
| Android | [Experimentelle APK aus v0.1.10](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | Lade die APK auf dein Gerät und öffne sie zur Installation. |

> **Arch Linux** — Falls das fremde Paket [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon) installiert ist, installiere dieses Paket nicht darüber. Beide verwenden `/usr/bin/lexicon`.

Windows und Arch Linux erhalten auch Patchversionen. Für macOS erscheinen Haupt- und Nebenversionen. Bietet eine ältere Version ein Update ohne DMG an, nutze den Mac-Link oben.

[Versionshinweise zur Desktopversion v0.2.5](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.5) · Deine installierte Version findest du unter **Settings → Updates**.

## Den ersten Satz speichern

1. Öffne **Dictionary**, suche nach *take off* und wähle die Bedeutung für das Abheben eines Flugzeugs.
2. Klicke neben dieser Definition auf **+**, gib „The plane took off at dawn.“ ein und wähle **Save sentence**.
3. Öffne **Wordbook** und wähle *take off*. Klappe **My sentences** auf, um das Beispiel wiederzusehen. Mit **+** fügst du ein weiteres hinzu.

Suche und Vorschläge im Wörterbuch nutzen Onlinedienste. Dein Vokabelheft bleibt auf deinem Gerät, sofern du es nicht synchronisierst oder exportierst. Für das Speichern von Sätzen und für Meaning Match brauchst du kein Konto bei einem KI-Anbieter.

## Übungen

Unter **Practice** siehst du dein nächstes Ziel. Jedes Wort und jede Wendung zählt nur einmal, auch wenn du mehrere Sätze dazu speicherst.

| Übung | Verfügbarkeit | Ablauf |
| --- | --- | --- |
| Aufsätze (Essay Writing) | Sofort | Speichere Entwürfe, arbeite die Leitfragen durch und vergleiche Fassungen. |
| Sätze (Sentence Writing) | Ab 5 verschiedenen Wörtern | Wähle selbst ein Wort oder lass den Zufall entscheiden. Schreibe aus dem Gedächtnis und sieh dir dann den Hinweis (**Hint**), die Bedeutung (**Meaning**) oder Beispiele (**Examples**) an. |
| Bedeutungen zuordnen (Meaning Match) | Ab 20 verschiedenen Wörtern | Finde zu einer Definition das passende von drei Wörtern aus deinem Vokabelheft. |

Sobald Sentence Writing verfügbar ist, beginnt der Zähler für die nächsten 15 Wörter bei **0/15**. **NEW** kennzeichnet Übungen bis zum ersten Öffnen.

### Meaning Match spielen

Wähle ein Wort und klicke zum Bestätigen erneut darauf oder drücke **Enter**. Vorher kannst du deine Auswahl ändern. Jede Glühbirne zeigt einen Satz zur jeweiligen Antwortmöglichkeit. Sieh dir nach der Antwort die Bedeutungen an und gehe mit **Next** weiter, sobald du bereit bist.

Ist das Ziel erreicht, aber noch keine Frage verfügbar, speichere Sätze zu mindestens drei Wörtern derselben Wortart mit unterschiedlichen Bedeutungen. Probiere etwa die Substantive *apple*, *chair* und *river*.

### Rückmeldungen zum Schreiben

Richte unter **Settings → AI Model** DeepSeek oder einen eigenen Anbieter für Satzkorrekturen, Aufsatzhilfe und weitere KI-Werkzeuge ein. Der Anbieter erhält den zur Analyse eingereichten Text. In Sentence Writing kannst du Vorschläge prüfen, Änderungen übernehmen oder rückgängig machen und frühere Versuche unter **History** oder **My usage** einsehen. Der Übungsverlauf bleibt auf diesem Gerät und zählt nicht für den Goldstatus. Die Aufsatzhilfe ist experimentell. Geschätzte IELTS-Punktzahlen dienen nur zur Orientierung beim Üben.

## Wörterbuch und Vokabelheft

- **Quellen vergleichen.** Wechsle zwischen Wiktionary, Free Dictionary, WordNet und Cambridge. Über den Stift kannst du Reiter umsortieren, ausblenden oder wiederherstellen. Innerhalb jeder Wortart stehen Bedeutungen mit gespeicherten Sätzen zuerst.
- **Sätze untersuchen.** Über das Sternsymbol am Suchfeld erkennt dein eingestelltes KI-Modell Ausdrücke im Kontext. Der Zauberstab neben einer Definition formuliert sie um. Wähle unter **Settings → Dictionaries** zwischen Precise, Accessible und Simple.
- **Gespeicherte Wörter finden.** Suche nach Wort, Definition, Satz oder Schlagwort. Sortiere nach Datum, Alphabet, Seltenheit oder Satzzahl. Neue Wörter tragen bis zum ersten Öffnen die Markierung **NEW**.
- **Goldwörter wiederholen.** Mit fünf gespeicherten Sätzen erreicht ein Wort Goldstatus. Filtere die Liste über **Gold**. In der Kompaktansicht schaltest du den Filter per Klick auf den Zähler um und blätterst mit **←** oder **→**.

### Seitenleiste anpassen

Ziehe ein Symbol an eine neue Position oder auf den roten Papierkorb, um den Eintrag auszublenden. Die Daten bleiben erhalten. **Esc** bricht das Ziehen ab, **Undo** holt den ausgeblendeten Eintrag zurück. Unter **Settings → Appearance → Sidebar** stellst du die Standardeinträge wieder her.

Unter **Settings → Lab** aktivierst du die zunächst ausgeblendeten Funktionen **Wordmap** und **Notepad**. Von dort erreichst du auch die nach Datum geordneten Beispiele in **Sentence timeline** und die Aufsatzhilfe **Essay guidance** in Practice.

In den Darstellungseinstellungen kannst du auch Schriftgröße, Akzentfarbe und Animationen ändern. Bei ausgeschalteten Animationen weist ein Punkt an Practice auf eine neue Übung hin. Unter Omarchy kann Lexicat die Systemakzentfarbe und die Rundung der Fensterecken von Hyprland übernehmen.

Öffne **Settings → Developer → Notices** und wähle **What’s New** für deine Version, um die interaktive Tour erneut zu starten. Die Entwicklervorschau kann Überraschungen verraten. Überspringe diesen Bereich, wenn du sie selbst entdecken möchtest.

### Aussprache auf dem Desktop

Unter **Settings → Dictionaries → Pronunciation** stehen IPA (Standard), Simplified und Both für beide Darstellungen zur Wahl. Die vereinfachte Schreibweise nähert englische Laute an und markiert die Hauptbetonung durch Großbuchstaben. Vorhandene Karten verwenden bevorzugt die zwischengespeicherte IPA-Lautschrift des Wörterbuchs. Bei unsicherer Umwandlung bleibt die ursprüngliche Lautschrift sichtbar.

Die amerikanische Offline-Aussprache stammt aus [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690) ([Lizenz](../../src/cmudict/LICENSE)). „US · by word“ setzt die Aussprache einzelner Wörter zusammen. Im Redefluss oder bei einer anderen Bedeutung kann sie abweichen. Fehlende Angaben können aktivierte Wörterbuchdienste ergänzen. Scheitert das, wird das Stichwort erst per Klick auf **Estimate pronunciation with AI** an deinen Anbieter gesendet. Schätzungen werden gekennzeichnet und separat zwischengespeichert.

## Synchronisierung und Sicherungen

Öffne **Settings → Data & Sync**. **Cloud sync** verbindet deine Geräte über GitHub. Unter **Local data** kannst du ein Vokabelheft offline importieren, exportieren oder wiederherstellen.

### GitHub verbinden

1. Das Windows-ZIP enthält GitHub CLI. Installiere unter Arch Linux `github-cli` und unter macOS GitHub CLI (`gh`).
2. Wähle **Connect GitHub** und dann **Sign in with GitHub**. Lexicat nutzt das aktive GitHub-CLI-Konto oder öffnet die Anmeldung im Browser.
3. Verbinde die anderen Geräte über dasselbe Konto. Lexicat legt bei Bedarf ein privates Repository namens `lexicon-notebook` an.

Lexicat synchronisiert das Vokabelheft und die letzten Suchanfragen beim Start, nach Änderungen am Heft und während des Betriebs einmal pro Minute. **Sync now** prüft sofort auf Änderungen. Offline-Änderungen warten, bis GitHub erreichbar ist. **Disconnect** beendet die Synchronisierung auf diesem Gerät. Vokabelheft und GitHub-CLI-Sitzung bleiben erhalten.

Bei unterschiedlichen Fassungen eines Wortes entscheidest du, welche bleibt. Würden viele Wörter oder Sätze entfallen, zeigt **Review removals** die Änderungen auf beiden Seiten. Beim Abbrechen bleiben sie ausstehend.

Ist Git über PATH verfügbar, hält Lexicat eine lokale Kopie mit verkürztem Verlauf vor und überträgt nur Änderungen. Fehlt Git oder schlägt der Abruf fehl, überträgt Lexicat die ganze Datei über die GitHub-API. Die letzten Suchanfragen werden separat synchronisiert. Frühere Versionen bleiben im Commit-Verlauf des privaten Repositorys erhalten. Das kompakte JSON-Format unterstützt Hefte bis 100 MiB. Aktualisiere vor der Synchronisierung von Heften über 1 MiB alle Geräte.

### Vokabelheft manuell übertragen

Wähle auf dem Ausgangsgerät **Export wordbook** und auf dem Zielgerät **Import wordbook**, um Einträge zusammenzuführen. Die experimentelle Android-App v0.1.10 unterstützt Dictionary, Wordbook und Calendar. Öffne den Export in der mobilen Wordbook-Ansicht über **Import Wordbook**.

### Lokale Sicherungen des Vokabelhefts

Lexicat bewahrt bis zu 30 Tagesstände und 10 Sicherheitskopien auf diesem Gerät auf. Es prüft das Heft beim Start und aktualisiert den Tagesstand nach 15 Sekunden ohne Eingabe, nach fünf Minuten durchgehender Bearbeitung oder beim normalen Beenden mit ausstehenden Änderungen. Unveränderte Daten werden übersprungen. Eine Sicherheitskopie entsteht vor dem Ersetzen eines Hefts, dem Import von Änderungen, dem Löschen von Wörtern, dem Ändern oder Löschen von Sätzen und der Übernahme von Änderungen aus GitHub.

Wähle unter **Settings → Data & Sync → Restore backup** einen Tagesstand oder einen älteren JSON-Export. Auf Mobilgeräten nutze das Verlaufssymbol im Vokabelheft. Die Wiederherstellung funktioniert offline, ersetzt das gesamte Heft, behält die vorherige Datei und pausiert die GitHub-Synchronisierung. Verbinde dich erneut, um Cloud-Daten zusammenzuführen und Konflikte zu prüfen. Zum Ergänzen des aktuellen Hefts verwende **Import wordbook**.

Die Tagesstände enthalten alle Felder des lokalen Hefts einschließlich reiner Wörterbucheinträge. Notepad, Practice, Zugangsdaten und Einstellungen sind ausgenommen. Unter Linux liegen sie in `~/.local/state/lexicon/backups/`. Die unverschlüsselten `.json.br`-Dateien enthalten Brotli-komprimiertes JSON mit Formatversion und SHA-256-Prüfsumme. Bewahre zum Schutz vor Laufwerksausfällen eine Kopie auf einem anderen Gerät auf.

## Tastenkürzel

Unter **Settings → Shortcuts** kannst du Tasten neu belegen oder die folgenden Standardwerte wiederherstellen. Im Vokabelheft wechseln `↑` und `↓` zum vorigen oder nächsten Wort. Die Definitionskarte folgt der Auswahl.

| Taste | Aktion |
| --- | --- |
| `Enter` | Suchen oder markierten Vorschlag öffnen |
| `Ctrl+L` / `/` | Suchfeld fokussieren |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | Wörterbuch wechseln |
| `↑` `↓` | Zwischen Vorschlägen oder Wörtern im Heft wechseln |
| `Esc` | Vorschläge schließen, Suche leeren oder Feld verlassen |
| `R` | Fehlgeschlagene Suche wiederholen |
| `?` | Alle Tastenkürzel anzeigen |
| `Q` / `Ctrl+Q` | Beenden |

## Kompilieren

Unter Arch Linux oder Omarchy brauchst du `qmake6`, `make`, einen C++17-Compiler, Brotli (`brotli`), MessagePack C (`msgpack-c`), Zstandard (`zstd`) und Qt 6 mit Qt Quick Controls. Zum Paketbau sind außerdem CMake und die Arch-Paketwerkzeuge nötig. Führe diese Befehle im Stammverzeichnis des Repositorys aus. Der letzte installiert die Anwendung und macht sie im Programmstarter verfügbar.

```sh
bin/build     # build/lexicon
bin/test      # Tests kompilieren und ohne Bildschirm ausführen
bin/install   # makepkg -fsi
```

## Wegweiser zum Quellcode

Der [Architekturleitfaden](../../docs/architecture.md) beschreibt Datenfluss, Speicherbereiche und Leistungsprüfungen.

| Bereich | Dateien |
| --- | --- |
| Desktop- und Android-Oberflächen | [Main.qml](../../src/Main.qml), [Mobile.qml](../../src/Mobile.qml) |
| Suche und Wörterbuchquellen | [backend.cpp](../../src/backend.cpp), [dictionary.cpp](../../src/dictionary.cpp) |
| Vokabelheft und gespeicherte Beispiele | [NotebookView.qml](../../src/NotebookView.qml), [SentenceNotes.qml](../../src/SentenceNotes.qml) |
| Übungen und Fragenerzeugung | [Practice.qml](../../src/Practice.qml), [MeaningMatch.js](../../src/MeaningMatch.js) |
| Lokale Speicherung, Sicherungen und Synchronisierung | [notebookstore.cpp](../../src/notebookstore.cpp), [notebookbackup.cpp](../../src/notebookbackup.cpp), [githubsync.cpp](../../src/githubsync.cpp) |

Das lokale Vokabelheft verwendet mit Zstandard komprimiertes MessagePack. Der [Leitfaden zur Speicherung und Wiederherstellung](../../docs/storage-v2.md) erklärt Dateiaufbau, Migration und Befehle zur Offline-Wiederherstellung.

Die Überwachung von Änderungen an Design und Übersetzungen auf dem Desktop in [theme.cpp](../../src/theme.cpp) und [translator.cpp](../../src/translator.cpp) orientiert sich an Omacut (MIT, David Heinemeier Hansson).

## Wörterbuchquellen

Die Wortdaten stammen aus [Wiktionary](https://en.wiktionary.org/) über [freedictionaryapi.com](https://freedictionaryapi.com/), von [dictionaryapi.dev](https://dictionaryapi.dev/) und aus [WordNet](https://wordnet.princeton.edu/) über die [Datamuse API](https://www.datamuse.com/api/). Cambridge-Definitionen liefert die [inoffizielle Cambridge Dictionary API](https://github.com/chenelias/cambridge-dictionary-api). Die erfassten Wendungen können von der Cambridge-Website abweichen. Für jede Quelle gilt ihre eigene Lizenz. Der Link am unteren Fensterrand öffnet die jeweilige Quellseite.

## Lizenz

[MIT](../../LICENSE).
