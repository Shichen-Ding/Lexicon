#include <QCryptographicHash>
#include <QStandardPaths>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkProxy>
#include <QNetworkReply>
#include <QPair>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTcpServer>
#include <QTcpSocket>
#include <QTemporaryDir>
#include <QtTest>

#include "backend.h"
#include "notebookbackup.h"
#include "notebookstore.h"
#include <QSaveFile>
#include <brotli/encode.h>
#include "dictionary.h"
#include "pronunciation.h"
#include "theme.h"
#include "translator.h"

class LexiconTests : public QObject {
    Q_OBJECT

private slots:
    void sourcesHaveDistinctIds()
    {
        const auto sources = Dictionary::sources();
        QCOMPARE(sources.size(), 4);
        QStringList ids;
        for (const auto &source : sources) {
            QVERIFY(!source.id.isEmpty());
            QVERIFY(!source.name.isEmpty());
            ids << source.id;
        }
        ids.removeDuplicates();
        QCOMPARE(ids.size(), 4);
    }

    void cambridgeUsesPhraseSlugsAndParsesDefinitions()
    {
        QCOMPARE(Dictionary::url("cambridge", " Never   hear the end of it "),
                 QString("https://dictionary-api.eliaschen.dev/api/dictionary/en/never-hear-the-end-of-it"));
        const auto entries = Dictionary::parse("cambridge", "bank", R"({
            "word": "bank",
            "definition": [
                {"pos":"noun","text":"A financial institution","example":[{"text":"The bank opens at nine."}]},
                {"pos":"verb","text":"To deposit money"},
                {"pos":"noun","text":"The ground beside a river"}
            ],
            "pronunciation":[{"pos":"verb, noun","lang":"us","pron":"/bæŋk/"}]
        })");
        QCOMPARE(entries.size(), 2);
        const auto noun = entries.first().toMap();
        QCOMPARE(noun.value("partOfSpeech").toString(), QString("noun"));
        QCOMPARE(noun.value("pronunciations").toStringList(), QStringList{"/bæŋk/"});
        QCOMPARE(noun.value("pronunciationRegions").toMap().value("/bæŋk/").toString(), QString("US"));
        const auto senses = noun.value("senses").toList();
        QCOMPARE(senses.size(), 2);
        const auto example = senses.first().toMap().value("examples").toStringList();
        QCOMPARE(example, QStringList{"The bank opens at nine."});
        QVERIFY(Dictionary::parse("cambridge", "missing", R"({"error":"word not found"})").isEmpty());
    }

    void cambridgeMergesDuplicateDefinitionsAndKeepsExamples()
    {
        const auto entries = Dictionary::parse("cambridge", "dart", R"({
            "word":"dart",
            "definition":[
                {"pos":"verb","text":"to move quickly or suddenly: ","example":[{"text":"He darted out."}]},
                {"pos":"verb","text":"to look quickly"},
                {"pos":"verb","text":"to move quickly or suddenly:","example":[{"text":"He darted out."},{"text":"She darted away."}]},
                {"pos":"noun","text":"a quick movement"}
            ]
        })");
        QCOMPARE(entries.size(), 2);
        const auto verbs = entries.first().toMap().value("senses").toList();
        QCOMPARE(verbs.size(), 2);
        QCOMPARE(verbs.first().toMap().value("examples").toStringList(),
                 QStringList({"He darted out.", "She darted away."}));
        QCOMPARE(verbs.last().toMap().value("definition").toString(), QString("to look quickly"));
    }

    void cambridgeRejectsDefinitionsForAnotherHeadword()
    {
        const QByteArray top = R"({"word":"top","definition":[{"pos":"noun","text":"The highest part"}]})";
        QVERIFY(Dictionary::parse("cambridge", "off the hour", top).isEmpty());
        QVERIFY(!Dictionary::parse("cambridge", "TOP", top).isEmpty());

        const QByteArray phrase = R"({"word":"on-the-hour","definition":[{"pos":"phrase","text":"At the start of each hour"}]})";
        QVERIFY(!Dictionary::parse("cambridge", "On the hour", phrase).isEmpty());
    }

    void urlsEncodeTheWord()
    {
        QCOMPARE(Dictionary::url("freedictionary", "ice cream"),
                 QString("https://api.dictionaryapi.dev/api/v2/entries/en/ice%20cream"));
        QVERIFY(Dictionary::url("wiktionary", "ice cream")
                .endsWith("/api/v1/entries/en/ice%20cream"));
        QVERIFY(Dictionary::url("wordnet", "ice cream").contains("sp=ice%20cream"));
    }

    void wiktionaryAnswerBecomesEntries()
    {
        const auto entries = Dictionary::parse("wiktionary", "hello", R"({
            "word": "hello",
            "entries": [
                {
                    "language": {"code": "en", "name": "English"},
                    "partOfSpeech": "interjection",
                    "pronunciations": [
                        {"type": "ipa", "text": "/həˈloʊ/"},
                        {"type": "ipa", "text": "/həˈloʊ/"},
                        {"type": "audio", "text": "hello.mp3"}
                    ],
                    "forms": [{"word": "hullo"}],
                    "senses": [{
                        "definition": "A greeting.",
                        "examples": ["Hello, everyone."],
                        "tags": [],
                        "synonyms": [],
                        "antonyms": [],
                        "subsenses": [{"definition": "A telephone greeting."}]
                    }],
                    "synonyms": ["hi", "hey"],
                    "antonyms": ["goodbye"]
                },
                {
                    "language": {"code": "fr", "name": "French"},
                    "partOfSpeech": "noun",
                    "senses": [{"definition": "Une salutation."}]
                }
            ]
        })");

        // The French entry is not this app's business.
        QCOMPARE(entries.size(), 1);
        const QVariantMap entry = entries.first().toMap();
        QCOMPARE(entry.value("partOfSpeech").toString(), QString("interjection"));
        QCOMPARE(entry.value("senses").toList().size(), 2);
        QCOMPARE(entry.value("senses").toList().at(1).toMap().value("definition").toString(),
                 QString("A telephone greeting."));
        QCOMPARE(entry.value("pronunciations").toStringList(), QStringList{"/həˈloʊ/"});
        QCOMPARE(entry.value("forms").toStringList(), QStringList{"hullo"});
        QCOMPARE(entry.value("synonyms").toStringList(), QStringList({"hi", "hey"}));
    }

    void freeDictionaryAnswerBecomesEntries()
    {
        const auto entries = Dictionary::parse("freedictionary", "hello", R"([{
            "word": "hello",
            "phonetic": "/həˈloʊ/",
            "phonetics": [{"text": "/həˈləʊ/"}, {"text": "/həˈloʊ/"}],
            "meanings": [{
                "partOfSpeech": "noun",
                "definitions": [{
                    "definition": "A greeting.",
                    "example": "Hello!",
                    "synonyms": ["greeting"],
                    "antonyms": []
                }],
                "synonyms": ["salutation"],
                "antonyms": ["farewell"]
            }]
        }])");

        QCOMPARE(entries.size(), 1);
        const QVariantMap entry = entries.first().toMap();
        QCOMPARE(entry.value("partOfSpeech").toString(), QString("noun"));
        QCOMPARE(entry.value("pronunciations").toStringList(), QStringList({"/həˈloʊ/", "/həˈləʊ/"}));
        const QVariantList senses = entry.value("senses").toList();
        QCOMPARE(senses.size(), 1);
        QCOMPARE(senses.first().toMap().value("examples").toStringList(), QStringList{"Hello!"});
        QCOMPARE(entry.value("synonyms").toStringList(), QStringList({"salutation", "greeting"}));
        QCOMPARE(entry.value("antonyms").toStringList(), QStringList{"farewell"});
    }

    void datamuseAnswerKeepsOnlyTheAskedWord()
    {
        const QByteArray answer = R"([
            {"word": "hell", "tags": ["n"], "defs": ["n\tA place of torment."]},
            {"word": "Hello", "tags": ["n", "v"], "defs": [
                "n\tA greeting.",
                "v\tTo greet.",
                "n\tA cry of surprise."
            ]}
        ])";

        const auto entries = Dictionary::parse("wordnet", "hello", answer);
        QCOMPARE(entries.size(), 2);
        QCOMPARE(entries.at(0).toMap().value("partOfSpeech").toString(), QString("noun"));
        QCOMPARE(entries.at(1).toMap().value("partOfSpeech").toString(), QString("verb"));
        QCOMPARE(entries.at(0).toMap().value("senses").toList().size(), 2);
        QCOMPARE(entries.at(1).toMap().value("senses").toList().size(), 1);

        // "hello" is not in an answer for another word: no definitions rather
        // than the nearest neighbour.
        QVERIFY(Dictionary::parse("wordnet", "helicopter", answer).isEmpty());
    }

    void malformedAnswersAreEmpty()
    {
        QVERIFY(Dictionary::parse("wiktionary", "hello", "not json").isEmpty());
        QVERIFY(Dictionary::parse("freedictionary", "hello", R"({"title": "No Definitions Found"})").isEmpty());
        QVERIFY(Dictionary::parse("wordnet", "hello", "[]").isEmpty());
    }

    void backendStartsWithWiktionary()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QCOMPARE(backend.source(), QString("wiktionary"));
        QCOMPARE(backend.sourceName(), QString("Wiktionary"));
        QCOMPARE(backend.status(), QString("idle"));
        QCOMPARE(backend.sources().size(), 4);
    }

    void wordbookSortOrderSurvivesRestart()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QCOMPARE(backend.wordbookSortOrder(), 0);
        backend.setWordbookSortOrder(4);
        backend.setWordbookSortOrder(-1);
        QCOMPARE(backend.wordbookSortOrder(), 4);

        Backend reopened(dir.path());
        QCOMPARE(reopened.wordbookSortOrder(), 4);
        reopened.setWordbookSortOrder(5);
        reopened.setWordbookSortOrder(6);
        QCOMPARE(Backend(dir.path()).wordbookSortOrder(), 5);
        reopened.setWordbookSortOrder(1);
        QCOMPARE(Backend(dir.path()).wordbookSortOrder(), 1);
    }

    void appearanceSurvivesWritesFromOtherWindows()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        write(dir.filePath("state.json"),
              "{\"accentOverride\":\"#123456\",\"fontSizePercent\":110,\"animationsEnabled\":false}");
        Backend first(dir.path());
        QCOMPARE(first.fontSizePercent(), 110);
        QVERIFY(!first.animationsEnabled());
        Backend stale(dir.path());
        QCOMPARE(stale.accentOverride(), QStringLiteral("#123456"));

        first.setAccentOverride(QStringLiteral("#ABCDEF"));
        first.setFontSizePercent(120);
        first.setAnimationsEnabled(true);

        stale.setWordbookSortOrder(1);

        {
            Backend reopened(dir.path());
            QCOMPARE(reopened.accentOverride(), QStringLiteral("#ABCDEF"));
            QCOMPARE(reopened.fontSizePercent(), 120);
            QVERIFY(reopened.animationsEnabled());
            QCOMPARE(reopened.wordbookSortOrder(), 1);
        }

        QTRY_COMPARE(stale.accentOverride(), QStringLiteral("#ABCDEF"));
        QTRY_COMPARE(stale.fontSizePercent(), 120);
        QTRY_VERIFY(stale.animationsEnabled());
        first.setAccentOverride(QString());
        stale.setWordbookSortOrder(2);

        Backend reopened(dir.path());
        QCOMPARE(reopened.accentOverride(), QString());
        QCOMPARE(reopened.fontSizePercent(), 120);
        QVERIFY(reopened.animationsEnabled());
        QCOMPARE(reopened.wordbookSortOrder(), 2);
    }

    void legacyAccentPresetsMigrateToCurrentPalette()
    {
        const QList<QPair<QString, QString>> legacyPresets{
            {QStringLiteral("#F4F4F5"), QStringLiteral("#EBBCBA")},
            {QStringLiteral("#FFD60A"), QStringLiteral("#E5C890")},
            {QStringLiteral("#FFA28A"), QStringLiteral("#EF9F76")},
            {QStringLiteral("#9FE5C2"), QStringLiteral("#81C8BE")},
            {QStringLiteral("#9CCFFF"), QStringLiteral("#81A1C1")},
            {QStringLiteral("#CEB4FF"), QStringLiteral("#C4A7E7")},
        };

        for (const auto &[legacy, current] : legacyPresets) {
            QTemporaryDir dir;
            QVERIFY(dir.isValid());
            write(dir.filePath("state.json"),
                  QStringLiteral("{\"accentOverride\":\"%1\"}").arg(legacy).toUtf8());

            Backend migrated(dir.path());
            QCOMPARE(migrated.accentOverride(), current);
            QCOMPARE(Backend(dir.path()).accentOverride(), current);
        }

        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        write(dir.filePath("state.json"),
              "{\"accentOverride\":\"#123456\"}");
        Backend custom(dir.path());
        QCOMPARE(custom.accentOverride(), QStringLiteral("#123456"));
        custom.setAccentOverride(QStringLiteral("#ABCDEF"));
        QCOMPARE(Backend(dir.path()).accentOverride(), QStringLiteral("#ABCDEF"));
    }

    void animationsPreferenceSurvivesRestart()
    {
        QTemporaryDir dir;
        {
            Backend backend(dir.path());
            QVERIFY(backend.animationsEnabled());
            backend.setAnimationsEnabled(false);
        }
        Backend reopened(dir.path());
        QVERIFY(!reopened.animationsEnabled());
        reopened.setAnimationsEnabled(true);
        QVERIFY(Backend(dir.path()).animationsEnabled());
    }

    void backendRemembersTheSource()
    {
        QTemporaryDir dir;
        {
            Backend backend(dir.path());
            backend.setSource("wordnet");
            QCOMPARE(backend.source(), QString("wordnet"));
            backend.setSource("nowhere");
            QCOMPARE(backend.source(), QString("wordnet"));
        }
        Backend reopened(dir.path());
        QCOMPARE(reopened.source(), QString("wordnet"));
    }

    void dictionaryTabOrderIsIndependentOfLookupAndVisibility()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Backend second(dir.path());
        const auto selected = backend.source();
        auto expected = backend.enabledSources();
        expected.move(3, 0);
        backend.moveDictionaryTab("cambridge", "wiktionary");
        QCOMPARE(backend.enabledSources(), expected);
        QCOMPARE(backend.source(), selected);
        QTRY_COMPARE(second.enabledSources(), expected);

        backend.setDictionaryEnabled("freedictionary", false);
        backend.moveDictionaryTab("freedictionary", "wiktionary");
        backend.moveDictionaryTab("wordnet", "ai");
        backend.setDictionaryEnabled("freedictionary", true);
        QCOMPARE(backend.enabledSources(), expected);
        backend.moveDictionaryTab("cambridge", "wordnet");
        expected.move(0, 3);
        Backend reopened(dir.path());
        QCOMPARE(reopened.enabledSources(), expected);
    }

    void dictionaryChoicesKeepOneSourceAvailable()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        for (const auto &source : backend.sources()) {
            const auto id = source.toMap().value("id").toString();
            if (id != "freedictionary")
                backend.setDictionaryEnabled(id, false);
        }
        backend.setDictionaryEnabled("freedictionary", false);
        QCOMPARE(backend.enabledSources().size(), 1);
        QCOMPARE(backend.source(), QString("freedictionary"));
        Backend reopened(dir.path());
        QCOMPARE(reopened.enabledSources(), backend.enabledSources());
        reopened.setDictionaryEnabled("wordnet", true);
        reopened.setDictionaryEnabled("freedictionary", false);
        QCOMPARE(reopened.source(), QString("wordnet"));
        QTRY_COMPARE(backend.enabledSources(), reopened.enabledSources());
    }

    void dictionaryChoicesRecoverFromAllDisabled()
    {
        QTemporaryDir dir;
        write(dir.path() + "/state.json",
              R"({"disabledDictionaries":["cambridge","wiktionary","wordnet","freedictionary"]})");
        Backend backend(dir.path());
        QCOMPARE(backend.enabledSources().size(), 1);
        QVERIFY(!backend.source().isEmpty());
        Backend reopened(dir.path());
        QCOMPARE(reopened.enabledSources(), backend.enabledSources());
    }

    void dictionaryChoicesSurviveWritesFromOtherWindows()
    {
        QTemporaryDir dir;
        write(dir.path() + "/state.json",
              R"({"source":"freedictionary","disabledDictionaries":["cambridge"]})");
        Backend first(dir.path());
        Backend second(dir.path());
        first.setDictionaryEnabled("freedictionary", false);
        second.setFontSizePercent(110);
        second.setDictionaryEnabled("wordnet", false);

        Backend reopened(dir.path());
        QCOMPARE(reopened.source(), QString("wiktionary"));
        const auto enabled = reopened.enabledSources();
        QCOMPARE(enabled.size(), 1);
        QCOMPARE(enabled.first().toMap().value("id").toString(), QString("wiktionary"));
        QTRY_COMPARE(second.enabledSources(), enabled);
        QTRY_COMPARE(first.enabledSources(), enabled);
    }

    void contextualLookupRequiresASimilarDictionaryDefinition()
    {
        const auto entry = [](const QString &partOfSpeech, const QString &definition) {
            return QVariantMap{{"partOfSpeech", partOfSpeech},
                               {"senses", QVariantList{QVariantMap{{"definition", definition}}}}};
        };
        QTemporaryDir dir;
        Backend backend(dir.path());
        const auto adverb = entry("adverb", "(idiomatic, informal) In addition, besides, also.");
        const auto noun = entry("noun", "A man who does a particular type of work.");
        const auto verb = entry("verb", "To staff or operate a place or station.");

        QCOMPARE(backend.closestContextEntry("to boot", {adverb}, "As well.", "I have Hatsume to boot."), adverb);
        QVERIFY(backend.closestContextEntry("man", {noun}, "Worked at or operated the counter.",
                                            "He manned the counter.").isEmpty());
        QCOMPARE(backend.closestContextEntry("man", {noun, verb}, "To staff or operate a station.",
                                             "He manned the counter."), verb);
    }

    void newWordBadgeTracksFirstRecordingAndExplicitOpening()
    {
        QTemporaryDir dir;
        {
            Backend backend(dir.path());
            QVERIFY(!backend.saveSentence("go over", "verb", "Review", ""));
            QVERIFY(!backend.isNewNotebookWord("go over"));
            QVERIFY(backend.saveSentence("go over", "verb", "Review", "Go over the notes."));
            QVERIFY(backend.isNewNotebookWord("Go over"));
            QVERIFY(backend.saveSentence("oak", "noun", "A tree", "An oak."));
        }
        Backend reopened(dir.path());
        QVERIFY(reopened.isNewNotebookWord("go over"));
        reopened.markNotebookWordOpened("Go over");
        QVERIFY(reopened.isNewNotebookWord("oak"));
        QVERIFY(reopened.saveSentence("go over", "verb", "Review", "Go over the list."));
        QVERIFY(reopened.saveSentence("go over", "verb", "Cross", "Go over the bridge."));
        QVERIFY(!reopened.isNewNotebookWord("go over"));
        QVERIFY(reopened.sentenceUsage().isEmpty());
    }

    void developerSpoilersRequireOptInOncePerProfile()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QVERIFY(!backend.spoilersRevealed());
        QSignalSpy changed(&backend, &Backend::spoilersRevealedChanged);
        backend.revealSpoilers();
        backend.revealSpoilers();
        QCOMPARE(changed.size(), 1);
        Backend reopened(dir.path());
        QVERIFY(reopened.spoilersRevealed());
        QVERIFY(!reopened.calendarUnlocked());
    }

    void developerReplaysOnlyLocalNotices()
    {
        QTemporaryDir dir;
        write(dir.filePath("notebook.json"), R"([
            {"word":"edited","created":"2020-01-01T12:00:00","updated":"2021-01-01T12:00:00","senses":[{"partOfSpeech":"noun","definition":"First","sentences":["A."]}]},
            {"word":"latest","created":"2020-01-03T12:00:00","senses":[{"partOfSpeech":"noun","definition":"Third","sentences":["C."]}]},
            {"word":"second","created":"2020-01-02T12:00:00","senses":[{"partOfSpeech":"noun","definition":"Second","sentences":["B."]}]}
        ])");
        Backend backend(dir.path());
        const auto records = backend.notebook();
        backend.replayCalendarUnlock();
        QVERIFY(!backend.calendarUnlocked());
        backend.savePracticeDraft("edited", "My draft", false, false);
        backend.markPracticeOpened("match");
        backend.markPracticeOpened("sentence");
        backend.setSeenPracticeGoal(20);
        backend.resetPracticeBadges();
        QCOMPARE(backend.replayWordbookBadges(), 2);
        Backend reopened(dir.path());
        QVERIFY(reopened.openedPracticeExercises().isEmpty());
        QCOMPARE(reopened.seenPracticeGoal(), 0);
        QCOMPARE(reopened.sentencePractice("edited").value("draft").toString(), QString("My draft"));
        QVERIFY(!reopened.isNewNotebookWord("edited"));
        QVERIFY(reopened.isNewNotebookWord("latest"));
        QVERIFY(reopened.isNewNotebookWord("second"));
        QCOMPARE(reopened.notebook(), records);
    }

    void calendarStreakCountsDistinctDaysAndStaysUnlocked()
    {
        QTemporaryDir dir;
        const auto today = QDate::currentDate();
        const auto key = [&](int offset) { return today.addDays(offset).toString(Qt::ISODate); };
        QJsonArray records;
        for (int i = 0; i < 10; ++i) {
            const QJsonObject sense{{"partOfSpeech", "noun"}, {"definition", "A word"},
                                    {"sentences", QJsonArray{"Example.", "Another example."}}};
            QJsonArray dates{key(-4), key(-2), key(-1), key(-1)};
            if (i < 9)
                dates.append(key(0));
            records.append(QJsonObject{{"word", QString("term%1").arg(i)}, {"activityDates", dates},
                                       {"senses", QJsonArray{sense}}});
        }
        write(dir.filePath("notebook.json"), QJsonDocument(records).toJson());
        {
            Backend backend(dir.path());
            QVERIFY(!backend.calendarUnlocked());
            Theme theme(dir.path());
            QQmlEngine engine;
            engine.rootContext()->setContextProperty("backend", &backend);
            engine.rootContext()->setContextProperty("theme", &theme);
            QQmlComponent component(&engine);
            component.setData(R"(
                import QtQuick
                import QtQuick.Controls
                ApplicationWindow {
                    width: 340
                    height: 400
                    property color surfaceColor: "black"
                    property color textPrimary: "white"
                    property color textSecondary: "gray"
                    property color lineColor: "gray"
                    CalendarLock { objectName: "gate"; width: parent.width }
                }
            )", QUrl("qrc:/CalendarTest.qml"));
            QScopedPointer<QObject> root(component.create());
            QVERIFY2(root, qPrintable(component.errorString()));
            auto *window = qobject_cast<QQuickWindow *>(root.data());
            window->show();
            QVERIFY(QTest::qWaitForWindowExposed(window));
            auto *gate = window->findChild<QQuickItem *>("gate");
            auto *unlock = window->findChild<QQuickItem *>("unlockCalendar");
            QVERIFY(gate && unlock && !unlock->isVisible());
            QCOMPARE(gate->property("completed").toInt(), 2);
            QCOMPARE(backend.activityCounts().value(key(-1)).toInt(), 10);
            QCOMPARE(backend.activityCounts().value(key(0)).toInt(), 9);
            backend.acknowledgeCalendar();
            QVERIFY(backend.saveSentence("term9", "noun", "A word", "One more example."));
            QVERIFY(backend.calendarUnlocked());
            QVERIFY(backend.calendarNotice());
            QVERIFY(unlock->isVisible());
            QCOMPARE(gate->property("completed").toInt(), 3);
            QVERIFY(backend.deleteNotebookWord("term9"));
        }
        {
            Backend reopened(dir.path());
            QVERIFY(reopened.calendarUnlocked());
            QVERIFY(reopened.calendarNotice());
            reopened.acknowledgeCalendar();
        }
        Backend seen(dir.path());
        QVERIFY(seen.calendarUnlocked());
        QVERIFY(!seen.calendarNotice());
        seen.replayCalendarUnlock();
        QVERIFY(seen.calendarNotice());
        QVERIFY(seen.calendarUnlocked());
    }

    void wordbookActivityKeepsEarlierEditDates()
    {
        QTemporaryDir dir;
        write(dir.path() + "/notebook.json",
              R"([{"word":"run","created":"2020-01-01T12:00:00","updated":"2020-01-02T12:00:00",
                   "senses":[{"partOfSpeech":"verb","definition":"Move quickly","sentences":["I run."]}]}])");
        Backend backend(dir.path());
        QVERIFY(backend.saveSentence("run", "verb", "Move quickly", "I run every day."));
        QVERIFY(backend.saveSentence("run", "verb", "Move quickly", "I run every morning."));

        Backend reopened(dir.path());
        const auto word = reopened.notebook().first().toMap();
        QCOMPARE(word.value("created").toString(), QString("2020-01-01T12:00:00"));
        QCOMPARE(word.value("activityDates").toStringList(),
                 (QStringList{"2020-01-02", QDate::currentDate().toString(Qt::ISODate)}));
    }

    void updateDownloadSourceDefaultsToGitHubAndPersists()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QVERIFY(!backend.preferUpdateMirror());
        backend.setPreferUpdateMirror(true);
        Backend reopened(dir.path());
        QVERIFY(reopened.preferUpdateMirror());
        reopened.setPreferUpdateMirror(false);
        QVERIFY(!backend.preferUpdateMirror());
    }

    void wordFamiliesSurviveWordEditsAndImports()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QVERIFY(backend.saveSentence("waddle", "verb", "To walk with short steps", "They waddle."));
        QVERIFY(backend.saveSentence("trudge", "verb", "To walk slowly", "We trudge."));
        QCOMPARE(backend.setWordFamily("waddle", " Walk ", true), QString("Walk"));
        QCOMPARE(backend.setWordFamily("trudge", "walk", true), QString("Walk"));
        QVERIFY(backend.setWordFamily("unknown", "Walk", true).isEmpty());
        QVERIFY(backend.saveSentence("waddle", "verb", "To walk with short steps", "I waddle too."));
        const auto backup = QUrl::fromLocalFile(dir.filePath("export.json"));
        QVERIFY(backend.exportNotebook(backup, backend.notebook()));

        Backend reopened(dir.path());
        for (const auto &entry : reopened.notebook())
            QCOMPARE(entry.toMap().value("families").toStringList(), QStringList{"Walk"});
        QCOMPARE(reopened.setWordFamily("waddle", "Motion", true), QString("Motion"));
        QVERIFY(reopened.importNotebook(backup));
        const auto categories = reopened.notebook().first().toMap().value("families").toStringList();
        QCOMPARE(categories, (QStringList{"Walk", "Motion"}));
        QVERIFY(!reopened.setWordFamily("waddle", "walk", false).isEmpty());
        QCOMPARE(reopened.notebook().first().toMap().value("families").toStringList(), QStringList{"Motion"});
    }

    void backendReadsHistory()
    {
        QTemporaryDir dir;
        write(dir.path() + "/state.json",
              R"({"source": "freedictionary", "history": ["apple", "run", "apple"]})");

        Backend backend(dir.path());
        QCOMPARE(backend.source(), QString("freedictionary"));
        QCOMPARE(backend.history(), QStringList({"apple", "run"}));

        backend.clearHistory();
        QVERIFY(backend.history().isEmpty());

        Backend reopened(dir.path());
        QVERIFY(reopened.history().isEmpty());
    }

    void compressedNotebookIntegrity()
    {
        QTemporaryDir dir;
        const auto path = dir.filePath("snapshot.json.br");
        const QByteArray json = R"([{"word":"café","extra":{"number":9007199254740993,"list":[null,false]}}])";
        QVERIFY(NotebookBackup::write(path, json));
        QCOMPARE(NotebookBackup::read(path), json);
        auto bytes = NotebookBackup::encode(json);
        QVERIFY(NotebookBackup::decode(bytes.chopped(1)).isEmpty());
        QVERIFY(NotebookBackup::decode(bytes + "garbage").isEmpty());
        bytes[bytes.size()/2] ^= 1;
        QVERIFY(NotebookBackup::decode(bytes).isEmpty());

        // A valid Brotli stream with the wrong digest or a future version.
        for (int version : {1, 2}) {
            const QByteArray payload = "{\"format\":\"lexicon-wordbook\",\"version\":" + QByteArray::number(version)
                + ",\"sha256\":\"" + (version == 1 ? QByteArray(64, '0')
                    : QCryptographicHash::hash(json, QCryptographicHash::Sha256).toHex())
                + "\",\"records\":" + json + "}";
            size_t n = BrotliEncoderMaxCompressedSize(payload.size());
            QByteArray out(n, Qt::Uninitialized);
            QVERIFY(BrotliEncoderCompress(5, 22, BROTLI_MODE_TEXT, payload.size(),
                reinterpret_cast<const uint8_t *>(payload.constData()), &n, reinterpret_cast<uint8_t *>(out.data())));
            QVERIFY(NotebookBackup::decode(out.left(n)).isEmpty());
        }
        QVERIFY(!NotebookBackup::write(path, "{}"));
        {
            QSaveFile interrupted(path);
            QVERIFY(interrupted.open(QIODevice::WriteOnly));
            QVERIFY(interrupted.write("partial") > 0);
            interrupted.cancelWriting();
        }
        QCOMPARE(NotebookBackup::read(path), json);
    }

    void storageUpgradeIsOfflineLockedAndRestartable()
    {
        QTemporaryDir dir;
        const auto legacy = dir.filePath("notebook.json");
        const QByteArray raw = R"([{"word":"unsynced","extra":[null,false,-7,3.25,9007199254740993,"字"]}])";
        write(legacy, raw);
        write(dir.filePath("writing-notebook.ini"), "[General]\ndraft=private\n");
        write(dir.filePath("github-sync.json"), R"({"enabled":false,"base":[{"word":"elsewhere"}]})");
        const auto doc = QJsonDocument::fromJson(raw);
        const auto frame = NotebookStore::encode(doc);
        QCOMPARE(NotebookStore::decode(frame), doc);
        QVERIFY(NotebookStore::decode(frame.chopped(1)).isNull());
        auto corrupt = frame;
        corrupt[corrupt.size() - 1] ^= 1;
        QVERIFY(NotebookStore::decode(corrupt).isNull());
        for (const auto &name : {"notebook.json.lock", "github-sync.lock"}) {
            QLockFile lock(dir.filePath(name));
            QVERIFY(lock.tryLock());
            Backend blocked(dir.path());
            QVERIFY(!blocked.backupWarning().isEmpty());
            QVERIFY(!blocked.saveSentence("new", "noun", "Test", "Test sentence."));
            QVERIFY(!NotebookStore::active(dir.path()));
        }
        // Crash between writing the new file and committing the descriptor.
        write(NotebookStore::path(dir.path()), frame);
        Backend migrated(dir.path());
        QVERIFY(NotebookStore::active(dir.path()));
        QCOMPARE(NotebookStore::read(dir.path()), doc);
        const auto folders = QDir(dir.path()).entryList({"legacy-v1-*"}, QDir::Dirs);
        QCOMPARE(folders.size(), 1);
        for (const auto &name : {"notebook.json", "writing-notebook.ini", "github-sync.json"}) {
            QFile copy(dir.filePath(folders.first() + "/" + name));
            QVERIFY(copy.open(QIODevice::ReadOnly));
            QFile live(dir.filePath(name));
            QVERIFY(live.open(QIODevice::ReadOnly));
            if (QString(name) == "notebook.json") {
                QCOMPARE(copy.readAll(), raw);
                QVERIFY(!QJsonDocument::fromJson(live.readAll()).isArray());
            } else {
                QCOMPARE(copy.readAll(), live.readAll());
            }
        }
        QVERIFY(migrated.saveSentence("new", "noun", "Test", "Test sentence."));
        const auto before = migrated.notebookRevision();
        // A stale program or manual copy has put the old array back.
        write(legacy, raw);
        Backend divergent(dir.path());
        QVERIFY(!divergent.backupWarning().isEmpty());
        QVERIFY(!divergent.saveSentence("third", "noun", "Another", "Test."));
        QCOMPARE(divergent.notebookRevision(), before);
        QVERIFY(!NotebookStore::active(dir.path()));
    }

    void invalidLegacyDataIsNeverActivated()
    {
        for (const auto &invalid : {"[", "{}", R"([{"word":"one"},{"word":"ONE"}])",
                                    R"([{"word":"one","senses":[{}]}])"}) {
            QTemporaryDir dir;
            QFile legacy(dir.filePath("notebook.json"));
            write(legacy.fileName(), invalid);
            Backend blocked(dir.path());
            QVERIFY(!blocked.backupWarning().isEmpty());
            QVERIFY(!QFile::exists(NotebookStore::path(dir.path())));
            QVERIFY(legacy.open(QIODevice::ReadOnly));
            QCOMPARE(legacy.readAll(), QByteArray(invalid));
        }
    }

    void automaticBackupsRestoreOfflineAndPreserveMetadata()
    {
        QTemporaryDir dir;
        const auto path = dir.filePath("notebook.json");
        const QByteArray json = R"([{"word":"test","custom":{"number":9007199254740993,"value":[null,true,"字"]},"senses":[{"definition":"Trial","partOfSpeech":"noun","sentences":["A test."],"future":42}]}])";
        write(path, json);
        Backend device(dir.path());
        QCOMPARE(device.notebookBackups().size(), 1);
        const auto url = device.notebookBackups().first().toMap()["url"].toUrl();
        QCOMPARE(QJsonDocument::fromJson(NotebookBackup::read(url.toLocalFile())), QJsonDocument::fromJson(json));
        const auto stale = device.notebookRevision();
        QVERIFY(device.saveSentence("other", "noun", "Another", "The other one."));
        QVERIFY(!device.restoreNotebook(url, stale).isEmpty());
        QCOMPARE(device.notebook().size(), 2);
        const auto latest = device.notebookRevision();
        {
            QLockFile busy(path + ".lock");
            QVERIFY(busy.tryLock());
            QVERIFY(!device.restoreNotebook(url, latest).isEmpty());
        }
        QCOMPARE(device.notebookRevision(), latest);
        QVERIFY(device.restoreNotebook(url, latest).isEmpty());
        QCOMPARE(device.notebook().size(), 1);
        QCOMPARE(device.notebookRevision(), stale);
        QCOMPARE(device.notebookBackups().size(), 2);
        QTemporaryDir fresh;
        Backend other(fresh.path());
        QVERIFY(other.importNotebook(url));
        QCOMPARE(other.notebook(), device.notebook());

        const auto broken = dir.filePath("bad.json.br");
        write(broken, NotebookBackup::encode(json).chopped(4));
        QVERIFY(!device.importNotebook(QUrl::fromLocalFile(broken)));
        QVERIFY(!device.restoreNotebook(QUrl::fromLocalFile(broken), stale).isEmpty());
        QCOMPARE(device.notebookRevision(), stale);
        const auto legacy = dir.filePath("export.json");
        write(legacy, json);
        write(NotebookStore::path(dir.path()), "interrupted");
        Backend damaged(dir.path());
        QVERIFY(!damaged.backupWarning().isEmpty());
        QVERIFY(!damaged.saveSentence("other", "noun", "Another", "Sentence."));
        QVERIFY(damaged.restoreNotebook(QUrl::fromLocalFile(legacy), damaged.notebookRevision()).isEmpty());
        QCOMPARE(damaged.notebookRevision(), stale);
        QCOMPARE(QDir(dir.path()).entryList({"notebook.msgpack.zst.damaged-*"}).size(), 1);
        QVERIFY(QFile::remove(NotebookStore::path(dir.path())));
        write(dir.filePath("github-sync.json"), R"({"enabled":false,"hasRemote":true,"base":[{"word":"remote"}]})");
        Backend missing(dir.path());
        QVERIFY(!missing.saveSentence("new", "noun", "New", "New word."));
        QVERIFY(missing.restoreNotebook(url, missing.notebookRevision()).isEmpty());
        QCOMPARE(missing.notebookRevision(), stale);
        QFile settings(dir.filePath("github-sync.json"));
        QVERIFY(settings.open(QIODevice::ReadOnly));
        const auto state = QJsonDocument::fromJson(settings.readAll()).object();
        QVERIFY(!state.contains("base"));
        QVERIFY(!state.value("enabled").toBool());
        QVERIFY(state.value("hasRemote").toBool());
    }

    void backupRotationProtectsUnrelatedFiles()
    {
        QTemporaryDir dir;
        const QDir backups(dir.filePath("backups"));
        QVERIFY(backups.mkpath("."));
        write(backups.filePath("before-user.json.br"), "keep");
        for (int i = 0; i < 12; ++i) {
            const auto content = "[{\"word\":\"" + QByteArray::number(i) + "\"}]";
            QVERIFY(NotebookBackup::snapshot(dir.path(), content, true));
        }
        QCOMPARE(NotebookBackup::files(dir.path()).size(), 10);
        QVERIFY(backups.exists("before-user.json.br"));
        QVERIFY(NotebookBackup::snapshot(dir.path(), "[]", false));
        QVERIFY(NotebookBackup::snapshot(dir.path(), "[]", false));
        QCOMPARE(NotebookBackup::files(dir.path()).size(), 11);
    }

    void safetyBackupFailureDoesNotDeleteWords()
    {
        QTemporaryDir dir;
        Backend device(dir.path());
        QVERIFY(device.saveSentence("test", "noun", "Trial", "A test."));
        write(dir.filePath("backups"), "not a directory");
        QVERIFY(!device.deleteNotebookWord("test"));
        QCOMPARE(device.notebook().size(), 1);
        QVERIFY(!device.backupWarning().isEmpty());
        QVERIFY(QFile::remove(dir.filePath("backups")));
        QVERIFY(device.deleteNotebookWord("test"));
        QCOMPARE(device.notebookBackups().size(), 1);
        QVERIFY(device.importNotebook(device.notebookBackups().first().toMap()["url"].toUrl()));
        QCOMPARE(device.notebook().size(), 1);
    }

    void notebookKeepsEncounterDateForLegacyEntriesAndExportsIt()
    {
        QTemporaryDir dir;
        QFile legacy(dir.filePath("notebook.json"));
        QVERIFY(legacy.open(QIODevice::WriteOnly));
        const QByteArray entry = R"([
            {"word": "willow", "updated": "2025-01-01T12:00:00.000Z"}
        ])";
        QCOMPARE(legacy.write(entry), entry.size());
        legacy.close();

        Backend backend(dir.path());
        QVERIFY(backend.renameNotebookWord("willow", "Willow"));
        QVERIFY(backend.saveSentence("Willow", "noun", "A tree", "A willow shaded the path."));
        QVERIFY(backend.saveSentence("amble", "verb", "Walk slowly", "We ambled home."));

        Backend reopened(dir.path());
        QCOMPARE(NotebookStore::read(dir.path()), QJsonDocument::fromVariant(reopened.notebook()));
        const auto first = reopened.notebook().at(0).toMap();
        QCOMPARE(first.value("created"), first.value("updated"));
        auto legacyEntry = reopened.notebook().at(1).toMap();
        QCOMPARE(legacyEntry.value("created").toString(), QString("2025-01-01T12:00:00.000Z"));
        QVERIFY(legacyEntry.value("created") != legacyEntry.value("updated"));

        legacyEntry["rarity"] = "Rare";
        const QVariantList entries{first, legacyEntry};
        QFile exported(dir.filePath("export.json"));
        QVERIFY(reopened.exportNotebook(QUrl::fromLocalFile(exported.fileName()), entries));
        QVERIFY(exported.open(QIODevice::ReadOnly));
        QCOMPARE(exported.readAll(), QJsonDocument::fromVariant(entries).toJson(QJsonDocument::Compact));
        exported.close();

        QTemporaryDir restoredDir;
        Backend restored(restoredDir.path());
        const auto backup = QUrl::fromLocalFile(exported.fileName());
        QVERIFY(restored.importNotebook(backup));
        QCOMPARE(QJsonDocument::fromVariant(restored.notebook()), QJsonDocument::fromVariant(entries));
        QVERIFY(restored.saveSentence("willow", "noun", "A tree", "The willow grew."));
        QVERIFY(restored.importNotebook(backup));
        const auto willow = restored.notebook().constFirst().toMap();
        QCOMPARE(willow.value("senses").toList().constFirst().toMap().value("sentences").toStringList(),
                 QStringList({"A willow shaded the path.", "The willow grew."}));
        QCOMPARE(restored.notebook().size(), 2);
    }

    void offlinePronunciationIndex()
    {
        bool composed = false;
        QCOMPARE(Pronunciation::offline("read", composed).size(), 2);
        QVERIFY(!composed);
        QVERIFY(!Pronunciation::offline("a’s", composed).isEmpty());
        QVERIFY(!Pronunciation::offline("zywicki", composed).isEmpty());
        QVERIFY(Pronunciation::offline("zzzzzzzzzzz", composed).isEmpty());
        QVERIFY(!Pronunciation::offline("read books", composed).isEmpty());
        QVERIFY(composed);
    }

    void wordbookPronunciationsCacheDistinctFormsAcrossRestarts()
    {
        QTemporaryDir dir;
        {
            QSettings cache(dir.filePath("notebook-links.ini"), QSettings::IniFormat);
            cache.setValue("pronunciations/hello", QStringList{
                "/həˈloʊ/", "/həˈloʊ/", "/həˈləʊ/", "/hɛˈloʊ/", "/hʌˈloʊ/"});
            cache.sync();
        }

        Backend backend(dir.path());
        QCOMPARE(backend.wordPronunciations("Hello"),
                 (QStringList{"/həˈloʊ/", "/həˈləʊ/", "/hɛˈloʊ/"}));
        QVERIFY(!backend.requestWordPronunciation("hello"));
        QVERIFY(backend.history().isEmpty());
        QCOMPARE(backend.status(), QString("idle"));
    }

    void dictionaryPrioritizesSensesWithSentences()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine, QUrl::fromLocalFile(QFINDTESTDATA("../src/DictionarySenseOrder.qml")));
        QVariantList senses;
        for (const auto &name : {"first", "second", "third", "fourth"})
            senses.append(QVariantMap{{"definition", name}});
        const QVariantMap third{{"partOfSpeech", "noun"}, {"definition", "clarified"},
                                {"originalDefinition", "third"}, {"sentences", QStringList{"Example."}}};
        const QVariantMap fourth{{"partOfSpeech", "noun"}, {"definition", "fourth"},
                                 {"sentences", QStringList{"Example."}}};
        const QVariantMap other{{"partOfSpeech", "verb"}, {"definition", "second"},
                                {"sentences", QStringList{"Example."}}};
        const QVariantMap empty{{"partOfSpeech", "noun"}, {"definition", "first"},
                                {"sentences", QStringList{}}};
        QScopedPointer<QObject> order(component.createWithInitialProperties({
            {"senses", senses}, {"partOfSpeech", "noun"}, {"savedSenses", QVariantList{fourth, other, empty}}
        }));
        QVERIFY2(order, qPrintable(component.errorString()));
        auto *model = qobject_cast<QAbstractItemModel *>(order.data());
        QVERIFY(model);
        const auto indices = [&]() {
            QList<int> result;
            const int role = model->roleNames().key("sourceIndex");
            for (int i = 0; i < model->rowCount(); ++i)
                result.append(model->index(i, 0).data(role).toInt());
            return result;
        };
        QCOMPARE(indices(), QList<int>({3, 0, 1, 2}));
        QCOMPARE(order->property("visibleCount").toInt(), 1);
        order->setProperty("savedSenses", QVariantList{fourth, third, other, empty});
        QCOMPARE(indices(), QList<int>({3, 0, 1, 2}));
        QCOMPARE(order->property("visibleCount").toInt(), 1);
        QVERIFY(QMetaObject::invokeMethod(order.data(), "prioritizeSaved"));
        QCOMPARE(indices(), QList<int>({2, 3, 0, 1}));
        QCOMPARE(order->property("visibleCount").toInt(), 2);
        order->setProperty("savedSenses", QVariantList{empty, other});
        QCOMPARE(indices(), QList<int>({2, 3, 0, 1}));
        QVERIFY(QMetaObject::invokeMethod(order.data(), "prioritizeSaved"));
        QCOMPARE(indices(), QList<int>({0, 1, 2, 3}));
        QCOMPARE(order->property("visibleCount").toInt(), 1);
    }

    void definitionDisplayJoinsIndentedWhitespaceOnly()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import "Typography.js" as Typography
            QtObject {
                property string source
                readonly property string displayed: Typography.definitionText(source)
            }
        )", QUrl::fromLocalFile(QFINDTESTDATA("../src/WordCard.qml")));
        QScopedPointer<QObject> view(component.create());
        QVERIFY2(view, qPrintable(component.errorString()));
        const auto display = [&](const QString &source) {
            view->setProperty("source", source);
            return view->property("displayed").toString();
        };
        QCOMPARE(display("first \n        \n         second"), QString("first second"));
        QCOMPARE(display("first\r\n\t\r\n  second"), QString("first second"));
        QCOMPARE(display("line\nbreak\n\nparagraph"), QString("line\nbreak\n\nparagraph"));
    }

    void sidebarModelMergesUpdatesAndKeepsAnEntryVisible()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        backend.setSidebarPreferences({{"order", QVariantList{"old", "calendar", "calendar", "wordbook"}},
                                       {"hidden", QVariantList{"old", "wordbook"}}});
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        QQmlComponent component(&engine, QUrl::fromLocalFile(QFINDTESTDATA("../src/NavigationModel.qml")));
        QScopedPointer<QObject> model(component.create());
        QVERIFY2(model, qPrintable(component.errorString()));
        const auto pages = [&]() {
            QStringList ids;
            const auto items = model->property("visiblePages").value<QJSValue>();
            for (int i = 0; i < items.property("length").toInt(); ++i)
                ids << items.property(i).property("page").toString();
            return ids;
        };
        QCOMPARE(pages().count("calendar"), 1);
        QCOMPARE(pages().first(), QString("calendar"));
        QVERIFY(!pages().contains("old"));
        QVERIFY(!pages().contains("wordbook"));
        QVERIFY(pages().contains("practice"));
        QVERIFY(QMetaObject::invokeMethod(model.data(), "move", Q_ARG(QVariant, 0), Q_ARG(QVariant, 1)));
        QCOMPARE(pages().at(1), QString("calendar"));
        const auto before = pages();
        for (const auto &id : before)
            QVERIFY(QMetaObject::invokeMethod(model.data(), "setVisible", Q_ARG(QVariant, id), Q_ARG(QVariant, false)));
        QCOMPARE(pages().size(), 1);
        QVERIFY(QMetaObject::invokeMethod(model.data(), "reset"));
        const QStringList defaults{"dictionary", "wordbook", "practice", "dashboard", "calendar"};
        QCOMPARE(pages(), defaults);
        for (const QString &id : {QString("wordmap"), QString("notepad")}) {
            QVERIFY(QMetaObject::invokeMethod(model.data(), "setVisible", Q_ARG(QVariant, id), Q_ARG(QVariant, true)));
            QVERIFY(pages().contains(id));
        }
        QCOMPARE(pages().size(), 7);
        QVERIFY(QMetaObject::invokeMethod(model.data(), "reset"));
        QCOMPARE(pages(), defaults);
    }

    void preparedSentenceSaveRechecksDiskAndPreservesCopies()
    {
        QTemporaryDir dir;
        QJsonArray data;
        for (int i = 0; i < 150; ++i) {
            const auto word = QString("term%1").arg(i);
            const QJsonObject sense{{"partOfSpeech", "noun"}, {"definition", "Meaning"},
                                    {"sentences", QJsonArray{word + "."}}};
            data.append(QJsonObject{{"word", word}, {"senses", QJsonArray{sense}},
                                    {"extra", QJsonArray{"字", false, i, 3.25}}});
        }
        write(dir.filePath("notebook.json"), QJsonDocument(data).toJson());
        Backend backend(dir.path());
        QObject editor;
        const auto preparing = [&] { return backend.findChild<QThread *>("prepareSentenceSave"); };
        backend.prepareSentenceSave(&editor);
        QVERIFY(preparing());
        QTRY_VERIFY(!preparing());
        QLockFile lock(NotebookStore::lockPath(dir.path()));
        QVERIFY(lock.tryLock());
        QVERIFY(!backend.saveSentence("term99", "noun", "Meaning", "term17.", {}, "Book"));
        lock.unlock();
        QVERIFY(backend.saveSentence("term99", "noun", "Meaning", "term17.", {}, "Book"));
        QCOMPARE(backend.sentenceOwners("term17."), QStringList({"term99", "term17"}));
        const auto after = NotebookStore::read(dir.path()).array();
        QCOMPARE(after.at(0).toObject()["word"].toString(), "term99");
        for (int i = 1; i < after.size(); ++i) {
            if (i == 18) {
                const auto sense = after.at(i).toObject()["senses"].toArray().first().toObject();
                QCOMPARE(sense["sentenceSources"].toObject()["term17."].toString(), "Book");
            } else {
                QCOMPARE(after.at(i), data.at(i <= 99 ? i - 1 : i));
            }
        }
        backend.prepareSentenceSave(&editor);
        QTRY_VERIFY(!preparing());
        Backend second(dir.path());
        QVERIFY(second.saveSentence("other", "noun", "Another", "Other."));
        QVERIFY(backend.saveSentence("first", "noun", "First", "First."));
        QCOMPARE(backend.notebookSize(), 152);
        backend.markNotebookWordOpened("first");
        QTest::qWait(150);
        QVERIFY(!backend.isNewNotebookWord("first"));
        Backend reopened(dir.path());
        QCOMPARE(reopened.notebook(), backend.notebook());
        QVERIFY(!reopened.isNewNotebookWord("first"));

        {
            QObject cancelled;
            backend.prepareSentenceSave(&cancelled);
        }
        QTRY_VERIFY(!preparing());
        QCOMPARE(NotebookStore::read(dir.path()).array().size(), 152);
    }

    void promotedWordKeepsSentenceIndexAndOtherRows()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        for (const auto &word : QStringList{"one", "two", "three"})
            QVERIFY(backend.saveSentence(word, "noun", "Number", word + "."));
        Backend fresh(dir.path());
        for (Backend *writer : {&fresh, &backend}) {
            const auto word = writer == &fresh ? "one" : "two";
            QVERIFY(writer->saveSentence(word, "noun", "Number", "A shared example.", {}, "Book"));
            QCOMPARE(writer->notebookWords().first(), word);
            Backend reopened(dir.path());
            QCOMPARE(writer->notebook(), reopened.notebook());
            QCOMPARE(writer->notebookSentenceCounts(), reopened.notebookSentenceCounts());
            QCOMPARE(writer->sentenceOwners("A shared example."), reopened.sentenceOwners("A shared example."));
        }
        QCOMPARE(backend.notebookSentenceCounts(), QList<int>({2, 2, 1}));
    }

    void notebookEditsRespectOtherWriters()
    {
        QTemporaryDir dir;
        Backend first(dir.path());
        QVERIFY(first.saveSentence("test", "noun", "Trial", "A test."));
        Backend second(dir.path());
        QVERIFY(second.reviseSentence("test", "noun", "Trial", "A test.", "A test.", "Book"));
        QVERIFY(first.saveSentence("word", "noun", "Term", "A word."));
        QCOMPARE(first.savedSentenceSource("A test."), "Book");
        QVERIFY(second.reviseSentence("test", "noun", "Trial", "A test.", "A test.", "Journal"));
        QCOMPARE(second.notebook().size(), 2);
        Backend reopened(dir.path());
        QCOMPARE(reopened.notebook().size(), 2);
        QCOMPARE(reopened.savedSentenceSource("A test."), "Journal");

        QFile storage(NotebookStore::path(dir.path()));
        QVERIFY(storage.open(QIODevice::WriteOnly));
        QCOMPARE(storage.write("broken"), 6);
        storage.close();
        QVERIFY(!second.saveSentence("third", "noun", "Number", "A third."));
        QVERIFY(storage.open(QIODevice::ReadOnly));
        QCOMPARE(storage.readAll(), QByteArray("broken"));
    }

    void wordLinkIndexFollowsVocabularyChanges()
    {
        QTemporaryDir dir;
        QSettings cache(dir.filePath("notebook-links.ini"), QSettings::IniFormat);
        cache.setValue("forms/see", QStringList{"saw"});
        cache.sync();
        Backend backend(dir.path());
        const QString example = QStringLiteral("🔎 SAW a seesaw.");
        QVERIFY(backend.wordLinkMatches(example).isEmpty());
        QVERIFY(backend.saveSentence("see", "verb", "Look", example));
        const auto matches = backend.wordLinkMatches(example);
        QCOMPARE(matches.size(), 1);
        const auto span = matches.first().toMap();
        QCOMPARE(span.value("start").toInt(), 3);
        QCOMPARE(span.value("end").toInt(), 6);
        QCOMPARE(span.value("target").toString(), "see");
        QVERIFY(backend.saveSentence("saw", "noun", "Tool", example));
        QCOMPARE(backend.wordLinkMatches(example).first().toMap().value("target").toString(), "saw");
        QCOMPARE(backend.sentenceOwners(example).size(), 2);
        QVERIFY(backend.deleteNotebookWord("saw"));
        QCOMPARE(backend.sentenceOwners(example), QStringList{"see"});
        QCOMPARE(backend.wordLinkMatches(example).first().toMap().value("target").toString(), "see");
        QVERIFY(backend.deleteNotebookWord("see"));
        QVERIFY(backend.wordLinkMatches(example).isEmpty());
        QVERIFY(backend.sentenceOwners(example).isEmpty());
    }

    void wordbookSentenceLinks()
    {
        QTemporaryDir dir;
        QSettings cache(dir.filePath("notebook-links.ini"), QSettings::IniFormat);
        cache.setValue("forms/run", QStringList{"ran", "shared", "go"});
        cache.setValue("forms/go", QStringList{"shared"});
        cache.sync();
        Backend backend(dir.path());
        const QString sample = "Run & GO OVER ran shared go constructor.";
        for (const auto *word : {"go", "go over", "constructor"})
            QVERIFY(backend.saveSentence(word, "noun", "Test", "Example."));
        for (const auto *word : {"run", "other"})
            QVERIFY(backend.saveSentence(word, "verb", "Test", sample));
        Theme theme(dir.path());
        Translator translator(dir.filePath("language"), dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine, QUrl("qrc:/Main.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *book = root->findChild<QQuickItem *>("wordbookSort");
        while (book && !book->property("listRows").isValid())
            book = book->parentItem();
        QVERIFY(book);
        QQmlContext context(engine.rootContext());
        context.setContextProperty("testBook", book);
        context.setContextProperty("sampleText", sample);
        QQmlComponent notes(&engine);
        notes.setData(R"(
            import QtQuick
            SentenceNotes {
                word: "other"
                definition: "Test"
                definitionContent: Text {}
                sentenceEditors: QtObject { property var activeAddition }
                sentenceIndex: testBook.sentenceIndex
                linkRevision: testBook.linkRevision
                readonly property string result: linkedSentence(sampleText)
            }
        )", QUrl("qrc:/LinkTest.qml"));
        QScopedPointer<QObject> view(notes.create(&context));
        QVERIFY2(view, qPrintable(notes.errorString()));
        QCOMPARE(view->property("result").toString(),
                 QStringLiteral(R"(“<a href="run">Run</a> &amp; <a href="go%20over">GO OVER</a> <a href="run">ran</a> shared <a href="go">go</a> <a href="constructor">constructor</a>.”)"));
        const auto index = book->property("sentenceIndex").value<QJSValue>();
        QSignalSpy changes(&backend, &Backend::notebookRowsChanged);
        QVERIFY(backend.reviseSentence("run", "verb", "Test", sample, sample, "Book"));
        QCOMPARE(changes.size(), 1);
        QCOMPARE(changes.first().first().toList().size(), 2);
        QVERIFY(!changes.first().last().toBool());
        QVERIFY(index.strictlyEquals(book->property("sentenceIndex").value<QJSValue>()));
        QVERIFY(backend.reviseSentence("run", "verb", "Test", sample, "New text", "Book"));
        QVERIFY(changes.last().last().toBool());
        QVERIFY(!index.strictlyEquals(book->property("sentenceIndex").value<QJSValue>()));
        QVERIFY(backend.saveSentence("extra", "verb", "Test", sample));
        QVERIFY(view->property("result").toString().endsWith(R"html( (<a href="extra">extra</a>))html"));
    }

    void compactRowsPreserveRecordsAndSearch()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        const QString definition = "Two\n  \n   lines – café";
        const QString sample = "A literal [word] and a 🔎.";
        QVERIFY(backend.saveSentence("alpha", "noun", definition, sample, {}, "Notes"));
        QVERIFY(backend.saveSentence("beta", "verb", "Other", "Different."));
        QCOMPARE(backend.setWordFamily("alpha", "Motion", true), "Motion");
        const auto index = backend.notebookWords().indexOf("alpha");
        QVERIFY(index >= 0);
        QVERIFY(backend.notebookEntry(-1).isEmpty());
        QVERIFY(backend.notebookEntry(backend.notebookSize()).isEmpty());
        QCOMPARE(backend.notebookMatches("two lines", true, false, false).at(index), "Two lines – café");
        QCOMPARE(backend.notebookMatches("[WORD]", false, true, false).at(index), sample);
        QCOMPARE(backend.notebookMatches("mot", false, false, true).at(index), "Motion");
        QVERIFY(backend.notebookMatches("café", false, true, true).at(index).isEmpty());
        QVERIFY(backend.notebookMatches("", true, true, true).isEmpty());
        QCOMPARE(backend.notebookSources().at(index), "Notes");
        QCOMPARE(backend.notebookDates().size(), backend.notebookSize());
        QCOMPARE(backend.notebookNameOrder().first(), index);
        QVERIFY(backend.reviseSentence("alpha", "noun", definition, sample, "Changed.", "Book"));
        const auto moved = backend.notebookWords().indexOf("alpha");
        QCOMPARE(backend.notebookMatches("changed", false, true, false).at(moved), "Changed.");
        QCOMPARE(backend.notebookSources().at(moved), "Book");
        Backend reopened(dir.path());
        QCOMPARE(reopened.notebook(), backend.notebook());
        QCOMPARE(reopened.notebookEntry(moved), backend.notebookEntry(moved));
        QCOMPARE(QJsonDocument::fromVariant(reopened.notebook()), NotebookStore::read(dir.path()));
    }

    void idleDictionaryMascot()
    {
        QTemporaryDir dir;
        QJsonArray history;
        for (int i = 0; i < 20; ++i)
            history.append(QString("long history entry %1").arg(i));
        write(dir.filePath("state.json"), QJsonDocument(QJsonObject{{"history", history}}).toJson());
        Backend backend(dir.path());
        Theme theme(dir.path());
        Translator translator(dir.filePath("language"), dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine, QUrl("qrc:/Main.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        auto *cat = root->findChild<QQuickItem *>("dictionaryMascot");
        auto *rail = root->findChild<QQuickItem *>("navigationRail");
        QVERIFY(window && cat && rail);
        window->resize(360, 360);
        QTRY_VERIFY(cat->isVisible() && cat->width() > 0 && cat->width() < 155);
        window->resize(820, 680);
        backend.clearHistory();
        QTRY_COMPARE(cat->width(), 155.0);
        QTRY_COMPARE(window->contentItem()->width(), 820.0);
        const QPointF pos = cat->mapToScene(QPointF());
        const auto travel = cat->property("availableWidth").toReal() - cat->width();
        QVERIFY(qAbs(pos.x() - rail->width() - travel) < 1);
        backend.setMascotPosition(23);
        QTRY_VERIFY(qAbs(cat->x() - rail->width() - travel * 0.23) < 1);
        Backend reopened(dir.path());
        QCOMPARE(reopened.mascotPosition(), 23);
        backend.setMascotPosition(100);
        const auto gap = window->height() - pos.y() - 0.924 * cat->height();
        QVERIFY(gap >= 12 && gap <= 16);
        for (const auto &color : {QString("#f1a570"), QString("#143050")}) {
            theme.setAccentOverride(color);
            QCOMPARE(cat->property("accent").value<QColor>(), QColor(color));
            QCOMPARE(cat->property("ink").value<QColor>(), QColor(theme.accentForeground()));
        }
        QVERIFY(QTest::qWaitForWindowExposed(window));
        auto *bar = root->findChild<QQuickItem *>("searchBar");
        auto *bubble = root->findChild<QQuickItem *>("mascotGreeting");
        auto *dialogue = root->findChild<QObject *>("mascotDialogue");
        QVERIFY(bar && bubble && dialogue);
        QTRY_VERIFY(bubble->isVisible());
        QCOMPARE(dialogue->property("line"), cat->property("greeting"));
        QVERIFY(dialogue->setProperty("interval", 250));
        auto *fieldInput = bar->property("field").value<QQuickItem *>();
        QVERIFY(fieldInput);
        fieldInput->forceActiveFocus();
        const QStringList replies{"Me is here!", "What's up?", "Hello?", "Excuse me?",
                                  "Meow!", "It's me!!", "Me is here!"};
        const QStringList queries{"lexicat", " LeXiCaT ", "LEXICAT"};
        for (int i = 0; i < replies.size(); ++i) {
            fieldInput->setProperty("text", queries[i % queries.size()]);
            QTest::keyClick(window, Qt::Key_Return);
            QVERIFY(bubble->isVisible());
            QCOMPARE(backend.status(), QString("idle"));
            QVERIFY(backend.word().isEmpty() && backend.history().isEmpty());
            QCOMPARE(dialogue->property("line").toString(), replies[i]);
            QTest::keyClick(window, Qt::Key_Return);
            QCOMPARE(dialogue->property("line").toString(), replies[i]);
            if (i == 0)
                QTRY_VERIFY_WITH_TIMEOUT(!bubble->isVisible(), 1000);
            else {
                fieldInput->setProperty("text", "lexical");
                QVERIFY(!bubble->isVisible());
            }
        }
        fieldInput->setProperty("text", "");
        QVERIFY(QMetaObject::invokeMethod(dialogue, "tickle", Q_ARG(QVariant, 1.0 / 7)));
        QVERIFY(!bubble->isVisible());
        QVERIFY(QMetaObject::invokeMethod(dialogue, "tickle", Q_ARG(QVariant, 0.0)));
        QVERIFY(bubble->isVisible());
        QCOMPARE(dialogue->property("line").toString(), "(Purring)");
        QTRY_VERIFY_WITH_TIMEOUT(!bubble->isVisible(), 1000);
        const auto checkScene = [&](QDate date, QTime time, bool sleeping, bool lit, bool festive) {
            QVERIFY(cat->setProperty("localTime", QDateTime(date, time)));
            QCOMPARE(cat->property("sleeping").toBool(), sleeping);
            QCOMPARE(cat->property("lit").toBool(), lit);
            QCOMPARE(cat->property("festive").toBool(), festive);
            QCOMPARE(cat->mapToScene(QPointF()), pos);
            QTest::qWait(35);
        };
        checkScene({2026, 12, 23}, {23, 59}, true, false, false);
        checkScene({2026, 12, 24}, {0, 0}, true, false, true);
        const auto initialDrift = cat->property("drift").toReal();
        QTRY_VERIFY_WITH_TIMEOUT(cat->property("drift").toReal() > initialDrift, 500);
        QTest::mouseClick(window, Qt::LeftButton, {}, cat->mapToScene(QPointF(90, 38)).toPoint());
        QTRY_VERIFY_WITH_TIMEOUT(cat->property("earShift").toReal() != 0, 500);
        backend.setAnimationsEnabled(false);
        QTRY_COMPARE(cat->property("drift").toReal(), 0.0);
        QCOMPARE(cat->property("earShift").toReal(), 0.0);
        backend.setAnimationsEnabled(true);
        checkScene({2026, 12, 24}, {7, 0}, false, false, true);
        QCOMPARE(cat->property("drift").toReal(), 0.0);
        QCOMPARE(cat->property("greeting").toString(), "Goood meowning~");
        checkScene({2026, 12, 24}, {12, 0}, false, false, true);
        QCOMPARE(cat->property("greeting").toString(), "Good afternoon~");
        checkScene({2026, 12, 31}, {22, 0}, true, false, true);
        QCOMPARE(cat->property("greeting").toString(), "It's getting late.");
        checkScene({2027, 1, 1}, {0, 0}, true, false, false);
        checkScene({2027, 12, 24}, {19, 0}, false, true, true);
        QCOMPARE(cat->property("greeting").toString(), "Evening~");
        const auto aboveEars = cat->mapToScene(QPointF(85, 24)).toPoint();
        QTest::mouseClick(window, Qt::LeftButton, {}, aboveEars);
        QTRY_VERIFY_WITH_TIMEOUT(cat->property("earShift").toReal() != 0, 500);
        QTRY_COMPARE_WITH_TIMEOUT(cat->property("earShift").toReal(), 0.0, 1500);
        backend.setAnimationsEnabled(false);
        QVERIFY(!cat->property("motionEnabled").toBool());
        backend.revealSpoilers();
        auto *settings = root->findChild<QObject *>("settingsDialog");
        QVERIFY(settings);
        settings->setProperty("section", settings->property("developerSection"));
        QVERIFY(QMetaObject::invokeMethod(settings, "open"));
        QTRY_VERIFY(root->findChild<QObject *>("mascotClockSwitch"));
        auto *toggle = root->findChild<QObject *>("mascotClockSwitch");
        auto *input = root->findChild<QObject *>("mascotClockInput");
        auto *preview = root->findChild<QObject *>("mascotPreview");
        QVERIFY(input && preview);
        toggle->setProperty("checked", true);
        QVERIFY(QMetaObject::invokeMethod(toggle, "toggled"));
        const auto editTime = [&](const QString &value, bool invalid) {
            input->setProperty("text", value);
            QVERIFY(QMetaObject::invokeMethod(input, "textEdited"));
            QCOMPARE(input->property("invalid").toBool(), invalid);
            QCOMPARE(preview->property("localTime").toDateTime(), cat->property("localTime").toDateTime());
        };
        auto *field = qobject_cast<QQuickItem *>(input);
        QVERIFY(field);
        field->forceActiveFocus();
        QTRY_VERIFY(field->hasActiveFocus());
        QTest::keyClick(window, Qt::Key_A, Qt::ControlModifier);
        for (const auto digit : QByteArray("12241930"))
            QTest::keyClick(window, Qt::Key(digit));
        QCOMPARE(input->property("text").toString(), QString("12241930"));
        QVERIFY(cat->property("lit").toBool() && cat->property("festive").toBool());
        QTest::keyClick(window, Qt::Key_Backspace);
        field->setVisible(false);
        field->setVisible(true);
        QCOMPARE(input->property("text").toString(), QString("1224193"));
        QVERIFY(cat->property("lit").toBool());
        editTime("12-24 | 19:30", false);
        QVERIFY(cat->property("lit").toBool() && cat->property("festive").toBool());
        editTime("02-30 | 10:00", true);
        editTime("01-01 | 24:00", true);
        QVERIFY(cat->property("lit").toBool() && cat->property("festive").toBool());
        editTime("02-29 | 00:00", false);
        QVERIFY(cat->property("sleeping").toBool() && !cat->property("festive").toBool());
        toggle->setProperty("checked", false);
        QVERIFY(QMetaObject::invokeMethod(toggle, "toggled"));
        QVERIFY(qAbs(cat->property("localTime").toDateTime().secsTo(QDateTime::currentDateTime())) < 5);
        QVERIFY(QMetaObject::invokeMethod(settings, "close"));
        window->setProperty("currentPage", "wordbook");
        QVERIFY(!cat->isVisible());
    }

    void wordbookGroupsBySentenceSource()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        Translator translator(dir.filePath("language"), dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine, QUrl("qrc:/Main.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        QVERIFY(backend.saveSentence("zinc", "noun", "Element", "One.", {}, "Journal"));
        QVERIFY(backend.saveSentence("zinc", "noun", "Metal", "Two.", {}, "Book"));
        QVERIFY(backend.saveSentence("alpha", "noun", "Letter", "Three.", {}, "Book"));
        QVERIFY(backend.saveSentence("absent", "adjective", "Missing", "Four."));
        QVERIFY(backend.saveSentence("beta", "noun", "Letter", "Five.", {}, "Journal"));
        backend.setWordbookSortOrder(5);
        root->setProperty("currentPage", "wordbook");
        auto *sort = root->findChild<QQuickItem *>("wordbookSort");
        QVERIFY(sort);
        QCOMPARE(sort->property("currentText").toString(), "Source");
        auto *book = sort->parentItem();
        while (book && !book->property("listRows").isValid())
            book = book->parentItem();
        QVERIFY(book);
        const auto rows = [&] { return book->property("words").value<QJSValue>(); };
        QCOMPARE(rows().property("length").toInt(), 4);
        QCOMPARE(rows().property(0).property("word").toString(), "alpha");
        QCOMPARE(rows().property(0).property("groupCount").toInt(), 2);
        QCOMPARE(rows().property(1).property("word").toString(), "zinc");
        QCOMPARE(rows().property(1).property("sourceName").toString(), "Book");
        QCOMPARE(rows().property(2).property("sourceName").toString(), "Journal");
        QCOMPARE(rows().property(3).property("sourceName").toString(), "Unspecified");
        auto *search = root->findChild<QQuickItem *>("wordbookSearch");
        QVERIFY(search);
        search->setProperty("text", "Letter");
        QCOMPARE(rows().property("length").toInt(), 2);
        QCOMPARE(rows().property(0).property("word").toString(), "alpha");
        QCOMPARE(rows().property(1).property("word").toString(), "beta");
        search->setProperty("text", "Two.");
        QCOMPARE(rows().property("length").toInt(), 1);
        QCOMPARE(rows().property(0).property("word").toString(), "zinc");
        search->setProperty("text", "");
        QCOMPARE(rows().property("length").toInt(), 4);
        QVERIFY(backend.saveSentence("zinc", "noun", "Metal", "Six.", {}, "Journal"));
        QCOMPARE(rows().property(2).property("word").toString(), "zinc");
        QCOMPARE(rows().property(2).property("sourceName").toString(), "Journal");
        backend.setWordbookSortOrder(3);
        QVERIFY(rows().property(0).property("groupKey").isNumber());

        for (int i = 0; i < 40; ++i)
            QVERIFY(backend.saveSentence(QString("item%1").arg(i), "noun", "Item", QString("Sample %1.").arg(i)));
        backend.setWordbookSortOrder(2);
        auto *list = root->findChild<QQuickItem *>("wordbookList");
        QVERIFY(list);
        book->setProperty("selectedWord", "item25");
        QTRY_VERIFY(list->isVisible() && list->height() > 0);
        const auto offset = [&]() {
            auto *item = list->property("currentItem").value<QQuickItem *>();
            return item ? item->mapToItem(list, QPointF(0, item->property("selectionY").toReal())).y() : -1.;
        };
        QTRY_VERIFY(offset() > 0 && offset() < list->height());
        QTest::qWait(300);
        list->setProperty("contentY", list->property("contentY").toReal() + offset() - 100);
        QVERIFY(QMetaObject::invokeMethod(list, "rememberPosition"));
        QVERIFY(backend.reviseSentence("item25", "noun", "Item", "Sample 25.", "Sample 25.", "Journal"));
        QTest::qWait(350);
        QCOMPARE(book->property("selectedWord").toString(), "item25");
        QVERIFY(qAbs(offset() - 100) < 2);

        for (int order : {0, 4}) {
            backend.setWordbookSortOrder(order);
            QTest::qWait(300);
            const auto index = list->property("currentIndex").toInt();
            QVERIFY(index > 0);
            const auto previousOffset = offset();
            QVERIFY(previousOffset > 0 && previousOffset < list->height());
            QVERIFY(QMetaObject::invokeMethod(list, "rememberPosition"));
            QSignalSpy replacements(list, SIGNAL(currentItemChanged()));
            QSignalSpy scrolls(list, SIGNAL(contentYChanged()));
            const QString name = order == 0 ? "Book" : "Journal";
            QVERIFY(backend.reviseSentence("item25", "noun", "Item", "Sample 25.", "Sample 25.", name));
            QTest::qWait(350);
            QCOMPARE(list->property("currentIndex").toInt(), index);
            QVERIFY(qAbs(offset() - previousOffset) < 2);
            QVERIFY(replacements.isValid() && scrolls.isValid());
            QCOMPARE(replacements.count(), 0);
            QCOMPARE(scrolls.count(), 0);
        }

        backend.setWordbookSortOrder(5);
        QTest::qWait(300);
        QVERIFY(QMetaObject::invokeMethod(list, "rememberPosition"));
        QVERIFY(backend.reviseSentence("item25", "noun", "Item", "Sample 25.", "Sample 25.", QString("")));
        QTest::qWait(350);
        QCOMPARE(book->property("selectedWord").toString(), "item25");
        QVERIFY(offset() >= 31 && offset() < list->height() - 20);
    }

    void calendarSharesHoverTipAcrossDays()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import QtQuick.Controls
            ApplicationWindow {
                width: 800
                height: 460
                ActivityCalendar { objectName: "calendar"; width: parent.width }
            }
        )", QUrl("qrc:/CalendarHoverTest.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        window->show();
        QVERIFY(QTest::qWaitForWindowExposed(window));
        auto *calendar = window->findChild<QQuickItem *>("calendar");
        QVERIFY(calendar);
        QQuickItem *graph = nullptr;
        for (auto *item : calendar->findChildren<QQuickItem *>())
            if (item->property("hoveredCell").isValid())
                graph = item;
        QVERIFY(graph);
        const auto hovered = [&] { return graph->property("hoveredCell").value<QQuickItem *>(); };
        const auto point = graph->mapToScene(QPointF(5, 25)).toPoint();
        QTest::mouseMove(window, point);
        QTRY_VERIFY(hovered());
        auto *first = hovered();
        const QPoint next = point + QPoint(13, 0);
        QTest::mouseMove(window, next);
        QTRY_VERIFY(hovered() && hovered() != first);
        const auto label = hovered()->property("description").toString();
        QVERIFY(!label.isEmpty());
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, next);
        QCOMPARE(calendar->property("selectedDay").toString(), label);
        QTest::mouseMove(window, QPoint(1, 1));
        QTRY_VERIFY(!hovered());
    }

    void releaseTourSampleStaysLocal()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import QtQuick.Controls
            ApplicationWindow {
                width: 540
                height: 420
                property color textPrimary: "white"
                property color textSecondary: "gray"
                property color surfaceColor: "black"
                ReleaseTour {
                    objectName: "sampleTour"
                    anchors.fill: parent
                    title: "Preview"
                    markdown: "- **Performance Optimisation** With 2,100 words, 860 ms to 145 ms. With 4,000 words, 160 MiB to 137 MiB.\n- **Introducing Source** Sample.\n- **Dashboard** Overview.\n- **Meet Lexicat** Welcome.\n- **Sentence timeline** Filter.\n- **Faster saves** Save.\n- **Bugs Squashed**\n  - Fix one.\n  - Fix two."
                    motionEnabled: false
                }
            }
        )", QUrl("qrc:/TourTest.qml"));
        QScopedPointer<QObject> window(component.create());
        QVERIFY2(window, qPrintable(component.errorString()));
        auto *tour = window->findChild<QQuickItem *>("sampleTour");
        QVERIFY(tour);
        QCOMPARE(tour->property("pages").value<QJSValue>().property("length").toInt(), 7);
        QVERIFY(tour->findChild<QQuickItem *>("tourMemory"));
        auto *latency = tour->findChild<QQuickItem *>("stopwatchChange");
        auto *memory = tour->findChild<QQuickItem *>("chipChange");
        auto *progress = tour->findChild<QQuickItem *>("tourProgress");
        QVERIFY(latency && memory && progress);
        QCOMPARE(latency->property("text").toString(), QStringLiteral("−83%"));
        QCOMPARE(memory->property("text").toString(), QStringLiteral("−14%"));
        const auto activePage = [progress] {
            for (auto *item : progress->childItems())
                if (item->property("current").toBool() && item->width() > item->height())
                    return item->property("index").toInt();
            return -1;
        };
        QCOMPARE(activePage(), 0);
        const auto names = backend.sentenceSources();
        const auto previous = backend.lastSentenceSource();
        QVERIFY(QMetaObject::invokeMethod(tour, "advance"));
        QCOMPARE(activePage(), 1);
        auto *picker = tour->findChild<QQuickItem *>("tourSource");
        auto *result = tour->findChild<QQuickItem *>("tourSourceResult");
        QVERIFY(picker && result);
        auto *preview = qobject_cast<QQuickWindow *>(window.data());
        QVERIFY(preview);
        preview->show();
        QTRY_VERIFY(preview->isExposed());
        auto *popup = picker->property("popup").value<QObject *>();
        QVERIFY(popup && QMetaObject::invokeMethod(popup, "open"));
        QTRY_VERIFY(popup->property("opened").toBool());
        const auto podcastRow = [&]() -> QQuickItem * {
            QList<QQuickItem *> items{preview->contentItem()};
            while (!items.isEmpty()) {
                auto *item = items.takeLast();
                if (item->property("text").toString() == "Podcast" && item->property("hovered").isValid())
                    return item;
                items.append(item->childItems());
            }
            return nullptr;
        };
        QTRY_VERIFY(podcastRow());
        auto *row = podcastRow();
        const auto point = row->mapToScene(row->boundingRect().center()).toPoint();
        QTest::mouseMove(preview, point);
        QTRY_VERIFY(row->property("hovered").toBool());
        auto *background = row->property("background").value<QObject *>();
        QVERIFY(background && picker->property("optionHoverColor").isValid());
        QTRY_COMPARE(background->property("color"), picker->property("optionHoverColor"));
        QCOMPARE(picker->property("currentIndex").toInt(), 0);
        QTest::mouseClick(preview, Qt::LeftButton, {}, point);
        QTRY_COMPARE(picker->property("currentIndex").toInt(), 1);
        QVERIFY(result->property("text").toString().contains("Podcast"));
        picker->setProperty("currentIndex", 3);
        QVERIFY(result->property("text").toString().contains("Unspecified"));
        QCOMPARE(backend.lastSentenceSource(), previous);
        QCOMPARE(backend.sentenceSources(), names);
        QVERIFY(backend.notebook().isEmpty());
        auto *icon = tour->findChild<QQuickItem *>("tourEmblem");
        QVERIFY(icon);
        window->setProperty("width", 340);
        for (const auto *name : {"dashboard", "lexicon", "history", "stopwatch", "bug"}) {
            QVERIFY(QMetaObject::invokeMethod(tour, "advance"));
            QCOMPARE(icon->property("source").toUrl(), QUrl(QString("qrc:/icons/%1.svg").arg(name)));
            QTRY_COMPARE(icon->property("status").toInt(), 1);
        }
        QSignalSpy done(tour, SIGNAL(finished()));
        QVERIFY(QMetaObject::invokeMethod(tour, "advance"));
        QCOMPARE(done.size(), 1);
        QVERIFY(QMetaObject::invokeMethod(tour, "restart"));
        QCOMPARE(tour->property("index").toInt(), 0);
    }

    void labUsesExistingFeaturesWithoutDeveloperAccess()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        Translator translator(dir.filePath("language"));
        QQmlEngine engine;
        QCoreApplication::installTranslator(&translator);
        connect(&translator, &Translator::changed, &engine, &QQmlEngine::retranslate);
        connect(&backend, &Backend::interfaceLanguageChanged, &translator, [&] {
            translator.setOverride(backend.interfaceLanguage());
        });
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine, QUrl("qrc:/Main.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *settings = root->findChild<QObject *>("settingsDialog");
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        QVERIFY(settings && window);
        const auto find = [&](const QString &name) -> QQuickItem * {
            QList<QQuickItem *> todo{window->contentItem()};
            while (!todo.isEmpty()) {
                auto *item = todo.takeLast();
                if (item->objectName() == name && item->isVisible())
                    return item;
                todo.append(item->childItems());
            }
            return nullptr;
        };
        settings->setProperty("section", 6);
        QVERIFY(QMetaObject::invokeMethod(settings, "open"));
        QTRY_VERIFY(settings->property("opened").toBool());
        QTRY_VERIFY(find("labSettings"));
        QVERIFY(!settings->property("warningVisible").toBool());
        QVERIFY(!backend.spoilersRevealed());
        QVERIFY(!root->findChild<QObject *>("sentenceTimeline"));
        auto *language = find("interfaceLanguage");
        QVERIFY(language);
        QCOMPARE(language->property("count").toInt(), 5);
        const auto checkLanguage = [&](int index, QString code, QString title, QString dictionary) {
            language->setProperty("currentIndex", index);
            QVERIFY(QMetaObject::invokeMethod(language, "activated", Q_ARG(int, index)));
            QCOMPARE(backend.interfaceLanguage(), code);
            QCOMPARE(settings->property("title").toString(), title);
            auto *tab = find("sourceTab-wiktionary");
            QVERIFY(tab);
            QCOMPARE(tab->property("text").toString(), dictionary);
            QCOMPARE(QCoreApplication::translate("SourceBar", "Free Dictionary"), "Free Dictionary");
            QCOMPARE(language->property("currentValue").toString(), code);
        };
        checkLanguage(2, "zh-CN", "设置", "维基词典");
        checkLanguage(3, "zh-TW", "設定", "維基詞典");
        checkLanguage(4, "ja", "設定", "Wiktionary");
        QCOMPARE(Backend(dir.path()).interfaceLanguage(), "ja");
        backend.setInterfaceLanguage("invalid");
        QCOMPARE(backend.interfaceLanguage(), "ja");
        checkLanguage(1, "en", "Settings", "Wiktionary");
        write(dir.filePath("language"), "zh-CN\n");
        checkLanguage(0, "", "设置", "维基词典");
        checkLanguage(1, "en", "Settings", "Wiktionary");
        QCoreApplication::removeTranslator(&translator);
        auto *map = find("sidebarOption-wordmap");
        auto *pad = find("sidebarOption-notepad");
        QVERIFY(map && pad);
        QVERIFY(!map->property("checked").toBool());
        QVERIFY(QMetaObject::invokeMethod(map, "click"));
        QTRY_VERIFY(find("sidebarOption-wordmap")->property("checked").toBool());
        QVERIFY(!find("sidebarOption-notepad")->property("checked").toBool());
        QVERIFY(!root->findChild<QQuickItem *>("wordMapLoader")->property("item").value<QObject *>());
        Backend reopened(dir.path());
        QCOMPARE(reopened.sidebarPreferences(), backend.sidebarPreferences());
        settings->setProperty("section", 2);
        QVERIFY(!find("sidebarOption-wordmap"));
        QVERIFY(!find("sidebarOption-notepad"));
        QVERIFY(find("sidebarOption-dictionary"));
        settings->setProperty("section", 7);
        QVERIFY(settings->property("warningVisible").toBool());
        settings->setProperty("section", 6);
        QTRY_VERIFY(find("openSentenceTimeline"));
        QVERIFY(QMetaObject::invokeMethod(find("openSentenceTimeline"), "click"));
        QTRY_VERIFY(root->findChild<QObject *>("sentenceTimeline"));
        auto *timeline = root->findChild<QObject *>("sentenceTimeline");
        QTRY_VERIFY(timeline->property("opened").toBool());
        QVERIFY(QMetaObject::invokeMethod(timeline, "close"));
        QTRY_VERIFY(!root->findChild<QObject *>("sentenceTimeline"));
        QVERIFY(QMetaObject::invokeMethod(find("openEssayGuidance"), "click"));
        QTRY_COMPARE(root->property("currentPage").toString(), "practice");
        auto *session = root->findChild<QQuickItem *>("practiceLoader")->property("item").value<QObject *>();
        QVERIFY(session);
        QCOMPARE(session->property("section").toString(), "essay");
    }

    void dictionarySentenceDraftVisibility_data()
    {
        QTest::addColumn<bool>("animate");
        QTest::addColumn<bool>("interrupt");
        QTest::addColumn<bool>("shortDefinition");
        QTest::newRow("short definition") << true << false << true;
        QTest::newRow("animated") << true << false << false;
        QTest::newRow("wheel") << true << true << false;
        QTest::newRow("motion disabled") << false << false << false;
    }

    void dictionarySentenceDraftVisibility()
    {
        QFETCH(bool, animate);
        QFETCH(bool, interrupt);
        QFETCH(bool, shortDefinition);
        QTemporaryDir dir;
        Backend backend(dir.path());
        backend.setAnimationsEnabled(animate);
        backend.search("of the hour", "wiktionary");
        QCOMPARE(backend.status(), QString("found"));
        Theme theme(dir.path());
        Translator translator(dir.filePath("language"), dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine, QUrl("qrc:/Main.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        window->resize(380, 640);
        auto *result = root->findChild<QQuickItem *>("dictionaryResult");
        QVERIFY(result);
        const QVariantMap sense{{"definition", shortDefinition ? QString("To announce or declare.")
            : QString("A difficult situation. ").repeated(40)}};
        const QVariantMap entry{{"partOfSpeech", "noun"}, {"senses", QVariantList{sense}}};
        result->setProperty("entries", QVariantList{entry});
        const auto find = [result](const QString &name) -> QQuickItem * {
            QList<QQuickItem *> pending{result};
            while (!pending.isEmpty()) {
                auto *item = pending.takeLast();
                if (item->objectName() == name)
                    return item;
                pending.append(item->childItems());
            }
            return nullptr;
        };
        QTRY_VERIFY(find("addSentenceButton"));
        QTRY_VERIFY(result->width() > 0 && result->width() < window->width());
        if (!shortDefinition)
            QTRY_VERIFY(result->height() > window->height());
        auto *add = find("addSentenceButton");
        const auto center = add->mapToScene(add->boundingRect().center()).toPoint();
        QTest::mouseMove(window, QPoint(5, 5));
        QTest::mouseMove(window, center);
        QTRY_VERIFY(add->isVisible());
        const auto initial = result->property("viewportTop").toReal();
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, center);
        QTRY_VERIFY(find("sentenceDraft"));
        auto *draft = find("sentenceDraft");
        const auto draftTop = [&] {
            return draft->mapToItem(result, QPointF()).y() - result->property("viewportTop").toReal();
        };
        auto *editor = draft->parentItem();
        if (shortDefinition) {
            QTRY_VERIFY(draft->hasActiveFocus());
            QCOMPARE(result->property("viewportTop").toReal(), initial);
            QCOMPARE(editor->opacity(), 1.);
            QVERIFY(draftTop() + draft->height() <= result->property("viewportHeight").toReal());
            QVERIFY(draftTop() + editor->height() > result->property("viewportHeight").toReal());
            draft->setProperty("text", "A sentence under this definition.");
            auto *save = find("saveSentenceButton");
            QVERIFY(save && QMetaObject::invokeMethod(save, "click"));
            QCOMPARE(backend.notebookSize(), 1);
            root->setProperty("currentPage", "wordbook");
            auto *list = root->findChild<QQuickItem *>("wordbookList");
            QVERIFY(list);
            QTRY_COMPARE(list->property("count").toInt(), 1);
            return;
        }
        if (animate) {
            QCOMPARE(editor->opacity(), 0.);
            QTRY_VERIFY(result->property("viewportTop").toReal() > initial);
            QCOMPARE(editor->opacity(), 0.);
            QVERIFY(!draft->hasActiveFocus());
            if (interrupt) {
                const QPoint pos = result->mapToScene(QPointF(50, result->property("viewportTop").toReal() + 100)).toPoint();
                QWheelEvent wheel(pos, window->mapToGlobal(pos), {}, QPoint(0, 120),
                                  Qt::NoButton, Qt::NoModifier, Qt::NoScrollPhase, false);
                QCoreApplication::sendEvent(window, &wheel);
                QCOMPARE(editor->opacity(), 1.);
                QTest::qWait(600);
                QVERIFY(!draft->hasActiveFocus());
                QVERIFY(draftTop() > result->property("viewportHeight").toReal());
                return;
            }
            QTRY_VERIFY(editor->opacity() > 0 && editor->opacity() < 1);
            QVERIFY(!draft->hasActiveFocus());
        }
        QTRY_VERIFY(draftTop() + draft->height() <= result->property("viewportHeight").toReal());
        QVERIFY(draftTop() >= result->property("pinnedHeight").toReal());
        QTRY_VERIFY(draft->hasActiveFocus());
        QCOMPARE(editor->opacity(), 1.);
        QVERIFY(draftTop() + editor->height() <= result->property("viewportHeight").toReal() + 1);
    }

    void optionalPagesLoadOnlyOnDemand()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        Translator translator(dir.filePath("language"), dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine, QUrl("qrc:/Main.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *pad = root->findChild<QQuickItem *>("notepadLoader");
        auto *practice = root->findChild<QQuickItem *>("practiceLoader");
        QVERIFY(pad && practice);
        QVERIFY(!pad->property("item").value<QObject *>());
        QVERIFY(!practice->property("item").value<QObject *>());
        backend.setSidebarPreferences({{"hidden", QVariantList{"wordmap", "practice"}}});
        root->setProperty("currentPage", "notepad");
        QVERIFY(pad->property("item").value<QObject *>());
        backend.setSidebarPreferences({});
        QVERIFY(!pad->property("item").value<QObject *>());
        QVERIFY(!practice->property("item").value<QObject *>());
        root->setProperty("currentPage", "practice");
        auto *session = practice->property("item").value<QObject *>();
        QVERIFY(session);
        QVERIFY(session->setProperty("section", "sentence"));
        root->setProperty("currentPage", "dictionary");
        QCOMPARE(practice->property("item").value<QObject *>(), session);
        QCOMPARE(session->property("section").toString(), "sentence");
        auto *loader = root->findChild<QQuickItem *>("wordMapLoader");
        QVERIFY(loader);
        const auto item = [&] { return loader->property("item").value<QObject *>(); };
        QVERIFY(!item());
        QVERIFY(QMetaObject::invokeMethod(root.data(), "startWordFamily", Q_ARG(QVariant, QVariant("test"))));
        QCOMPARE(root->property("currentPage").toString(), "dictionary");
        QVERIFY(!item());
        backend.setSidebarPreferences({{"hidden", QVariantList{"notepad"}}});
        QVERIFY(!item());
        QVERIFY(backend.saveSentence("test", "noun", "Trial", "A test."));
        QVERIFY(QMetaObject::invokeMethod(root.data(), "startWordFamily", Q_ARG(QVariant, QVariant("test"))));
        QVERIFY(item());
        QCOMPARE(item()->property("initialWord").toString(), "test");
        QCOMPARE(item()->property("entries").value<QJSValue>().property("length").toInt(), 1);
        root->setProperty("currentPage", "dictionary");
        QVERIFY(item());
        QVERIFY(item()->property("creating").toBool());
        root->setProperty("currentPage", "wordmap");
        backend.setSidebarPreferences({});
        QVERIFY(!item());
        QCOMPARE(root->property("currentPage").toString(), "dictionary");
        backend.setSidebarPreferences({{"hidden", QVariantList{"notepad"}}});
        QVERIFY(!item());
    }

    void dashboardTracksWordbookAndFitsSmallWindows()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        Translator translator(dir.filePath("language"), dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        engine.rootContext()->setContextProperty("lexiconCountDigitFamily", QString());
        QQmlComponent component(&engine, QUrl("qrc:/Main.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        root->setProperty("currentPage", "dashboard");
        auto *page = root->findChild<QQuickItem *>("dashboardPage");
        QVERIFY(page);
        auto *cards = page->findChild<QQuickItem *>("dashboardCards");
        QVERIFY(cards);
        QCOMPARE(page->property("activeDays").toInt(), 0);
        for (int i = 0; i < 5; ++i)
            QVERIFY(backend.saveSentence("term", "noun", "A word", QString("Example %1.").arg(i)));
        QVERIFY(backend.saveSentence("other", "noun", "Another word", "One more."));
        QCOMPARE(page->property("activeDays").toInt(), 1);
        QCOMPARE(page->property("sentenceTotal").toInt(), 6);
        auto *book = page->property("wordbook").value<QObject *>();
        QVERIFY(book);
        QCOMPARE(book->property("goldCount").toInt(), 1);
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        window->resize(1100, 680);
        QTRY_COMPARE(cards->property("columns").toInt(), 4);
        window->resize(340, 400);
        QTRY_VERIFY(cards->property("columns").toInt() <= 2);
        QTRY_VERIFY(cards->height() > 0);
    }

    void sidebarPreferencesSurviveRestartAndReset()
    {
        QTemporaryDir dir;
        const QVariantMap layout{{"order", QVariantList{"practice", "dictionary", "notepad"}},
                                 {"hidden", QVariantList{"notepad"}}};
        {
            Backend backend(dir.path());
            QSignalSpy changed(&backend, &Backend::sidebarPreferencesChanged);
            backend.setSidebarPreferences(layout);
            backend.setPronunciationFormat(2);
            QCOMPARE(changed.size(), 1);
        }
        Backend reopened(dir.path());
        QCOMPARE(reopened.sidebarPreferences(), layout);
        reopened.setSidebarPreferences({});
        Backend reset(dir.path());
        QVERIFY(reset.sidebarPreferences().isEmpty());
        QCOMPARE(reset.pronunciationFormat(), 2);
    }

    void pronunciationSwitchIsLocalToTheDisplayedWord()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            PronunciationText {
                width: 260
                word: "uncanny"
                modelSettings: null
            }
        )", QUrl::fromLocalFile(QFINDTESTDATA("../src/WordCard.qml")));
        QQuickWindow window;
        window.resize(260, 100);
        QScopedPointer<QObject> row(component.create());
        QVERIFY2(row, qPrintable(component.errorString()));
        qobject_cast<QQuickItem *>(row.data())->setParentItem(window.contentItem());
        auto *button = row->findChild<QQuickItem *>("pronunciationSwitch");
        QVERIFY(button);
        window.show();
        QVERIFY(QTest::qWaitForWindowExposed(&window));
        const auto click = [&]() { QTest::mouseClick(&window, Qt::LeftButton, {}, QPoint(5, 5)); };
        const auto text = [&]() { return button->property("text").toString(); };
        QCOMPARE(text(), QString("US  /ənˈkæni/"));
        click();
        QCOMPARE(text(), QString("US  un-KAN-ee"));
        QCOMPARE(backend.pronunciationFormat(), 0);
        button->forceActiveFocus();
        QTest::keyClick(&window, Qt::Key_Space);
        QCOMPARE(text(), QString("US  /ənˈkæni/"));
        backend.setPronunciationFormat(1);
        QCOMPARE(text(), QString("US  un-KAN-ee"));
        click();
        QCOMPARE(text(), QString("US  /ənˈkæni/"));
        row->setProperty("word", "stark");
        QCOMPARE(text(), QString("US  STARK"));
        row->setProperty("preferred", QStringList{"/stɑːk/"});
        QCOMPARE(text(), QString("STAHK"));
        backend.setPronunciationFormat(2);
        QCOMPARE(text(), QString("/stɑːk/  STAHK"));
        click();
        QCOMPARE(text(), QString("/stɑːk/"));
        click();
        QCOMPARE(text(), QString("STAHK"));
        click();
        QCOMPARE(text(), QString("/stɑːk/  STAHK"));
        QCOMPARE(backend.pronunciationFormat(), 2);
    }

    void pronunciationFormatsAreOfflineAndPersistent()
    {
        QTemporaryDir dir;
        {
            Backend backend(dir.path());
            QCOMPARE(backend.pronunciationFormat(), 0);
            QCOMPARE(backend.wordPronunciations("Stark"), QStringList{"/stɑɹk/"});
            QVERIFY(!backend.requestWordPronunciation("stark"));
            QVERIFY(!backend.canEstimatePronunciation("stark"));
            QCOMPARE(backend.wordPronunciations("read").size(), 2);
            QCOMPARE(backend.displayPronunciations("uncanny", {}), QStringList{"US  /ənˈkæni/"});
            backend.setPronunciationFormat(1);
            QCOMPARE(backend.displayPronunciations("uncanny", {}), QStringList{"US  un-KAN-ee"});
            QCOMPARE(backend.displayPronunciations("stark", {}), QStringList{"US  STARK"});
            QCOMPARE(backend.displayPronunciations("uncanny", {"ʌnˈkæni"}), QStringList{"un-KAN-ee"});
            QCOMPARE(backend.displayPronunciations("stark", {"/stɑːk/"}), QStringList{"STAHK"});
            QVERIFY(backend.displayPronunciations("all the rage", {}).first().contains("by word"));
            QVERIFY(backend.wordPronunciations("xyzzyqzx").isEmpty());
            backend.setPronunciationFormat(2);
        }
        Backend reopened(dir.path());
        QCOMPARE(reopened.pronunciationFormat(), 2);
        QCOMPARE(reopened.displayPronunciations("uncanny", {}), QStringList{"US  /ənˈkæni/  un-KAN-ee"});
        QCOMPARE(reopened.wordPronunciations("uncanny"), QStringList{"/ənˈkæni/"});
        QCOMPARE(Pronunciation::normalize("[θɪŋ]"), QString("/θɪŋ/"));
        QCOMPARE(Pronunciation::simplified("/θɪŋ/"), QString("THING"));
        QVERIFY(Pronunciation::normalize("/hə-/").isEmpty());
        QVERIFY(Pronunciation::normalize("N/A").isEmpty());
    }

    void pronunciationEstimateIsOptInAndCannotOverrideCachedDictionary()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        backend.setDictionaryEnabled("wordnet", true);
        for (const auto &id : {"wiktionary", "freedictionary", "cambridge"})
            backend.setDictionaryEnabled(id, false);
        QTcpServer server;
        QVERIFY(server.listen(QHostAddress::LocalHost));
        const QString endpoint = QString("http://127.0.0.1:%1/v1/chat/completions").arg(server.serverPort());
        const QString word = "zzunlisted";
        backend.estimatePronunciation(word, endpoint, "fixture", {});
        QVERIFY(!backend.refiningWriting());
        QVERIFY(backend.requestWordPronunciation(word));
        QTRY_VERIFY(backend.canEstimatePronunciation(word));
        QVERIFY(!server.hasPendingConnections());
        backend.estimatePronunciation(word, endpoint, "fixture", {});
        QTRY_VERIFY(server.hasPendingConnections());
        auto *socket = server.nextPendingConnection();
        QTRY_VERIFY(socket->bytesAvailable() > 0);
        const auto content = QString::fromUtf8(QJsonDocument(QJsonObject{{"ipa", "/tɛst/"}}).toJson());
        const auto body = QJsonDocument(QJsonObject{
            {"choices", QJsonArray{QJsonObject{{"message", QJsonObject{{"content", content}}}}}}
        }).toJson();
        socket->write("HTTP/1.1 200 OK\r\nContent-Length: " + QByteArray::number(body.size()) + "\r\n\r\n" + body);
        socket->disconnectFromHost();
        QTRY_VERIFY(!backend.refiningWriting());
        QCOMPARE(backend.displayPronunciations(word, {}), QStringList{"AI estimate  /tɛst/"});
        QVERIFY(!backend.canEstimatePronunciation(word));
        QSettings cache(dir.filePath("notebook-links.ini"), QSettings::IniFormat);
        cache.setValue("pronunciations/zzunlisted", QStringList{"/tɪst/"});
        cache.sync();
        Backend reopened(dir.path());
        QCOMPARE(reopened.displayPronunciations(word, {}), QStringList{"/tɪst/"});
    }

    void wordbookPronunciationUsesSavedSourceAndDebouncesNavigation()
    {
        QTcpServer proxy;
        QVERIFY(proxy.listen(QHostAddress::LocalHost));
        QTemporaryDir dir;
        write(dir.path() + "/notebook.json",
              R"([{"word":"zzhello","source":"cambridge","senses":[]}])");
        Backend backend(dir.path());
        auto *network = backend.findChild<QNetworkAccessManager *>();
        QVERIFY(network);
        network->setProxy(QNetworkProxy(QNetworkProxy::HttpProxy, "127.0.0.1", proxy.serverPort()));

        QVERIFY(backend.requestWordPronunciation("zzhello"));
        QTRY_VERIFY(network->findChild<QNetworkReply *>());
        auto *savedSourceReply = network->findChild<QNetworkReply *>();
        QVERIFY(savedSourceReply->url().toString().contains("dictionary-api.eliaschen.dev/api/dictionary/en/zzhello"));
        backend.cancelWordPronunciation("zzhello");
        QTRY_VERIFY(!network->findChild<QNetworkReply *>());

        QVERIFY(backend.requestWordPronunciation("zzalpha"));
        QTest::qWait(50);
        QVERIFY(backend.requestWordPronunciation("zzbeta"));
        QTest::qWait(80);
        QVERIFY(!network->findChild<QNetworkReply *>());
        QTRY_VERIFY(network->findChild<QNetworkReply *>());
        QCOMPARE(network->findChildren<QNetworkReply *>().size(), 1);
        QVERIFY(network->findChild<QNetworkReply *>()->url().path().endsWith("/zzbeta"));
        backend.cancelWordPronunciation("zzbeta");
        QTRY_VERIFY(!network->findChild<QNetworkReply *>());
        QVERIFY(backend.history().isEmpty());
        QCOMPARE(backend.status(), QString("idle"));
    }

    void notebookUsesDownloadedFrequencyAcrossRestarts()
    {
        QTemporaryDir dir;
        {
            Backend backend(dir.path());
            QVERIFY(backend.saveSentence("willow", "noun", "A tree", "A willow shaded the path."));
            QSettings downloaded(dir.filePath("notebook-frequency.ini"), QSettings::IniFormat);
            const QString group = QStringLiteral("en-2022-%1/").arg(backend.frequencyYear());
            downloaded.setValue(group + "willow", 0.000004);
            downloaded.setValue(group + "unattested", 0.0);
        }

        Backend reopened(dir.path());
        QCOMPARE(reopened.wordFrequency("Willow"), 0.000004);
        QVERIFY(!reopened.requestWordFrequency("Willow"));
        QVERIFY(!reopened.requestWordFrequency("unattested"));
    }

#ifdef Q_OS_LINUX
    void updateReportsDownloadedBytesAndVerificationFailure_data()
    {
        QTest::addColumn<bool>("useMirror");
        QTest::newRow("GitHub") << false;
        QTest::newRow("GH-Proxy") << true;
    }

    void updateReportsDownloadedBytesAndVerificationFailure()
    {
        if (QSysInfo::currentCpuArchitecture() != "x86_64")
            QSKIP("The Linux release package targets x86-64.");
        QFETCH(bool, useMirror);

        QTemporaryDir dir;
        const auto gh = dir.filePath("gh");
        const auto curl = dir.filePath("curl");
        write(gh, R"(#!/bin/sh
case "$*" in
    *releases/latest)
        echo '{"tag_name":"v99.0.0","assets":[{"id":42,"name":"lexicon-99.0.0-1-x86_64.pkg.tar.zst","size":1024,"digest":"sha256:0000000000000000000000000000000000000000000000000000000000000000"}]}'
        ;;
    *releases/assets/42)
        test ! -f "${0%/gh}/expect-mirror" || exit 1
        head -c 512 /dev/zero
        sleep 1
        head -c 512 /dev/zero
        ;;
    *) exit 1 ;;
esac
)");
        write(curl, "#!/bin/sh\n"
              "test \"$1\" = --disable || exit 1\n"
              "for url do :; done\n"
              "test \"$url\" = 'https://gh-proxy.com/https://github.com/Shichen-Ding/Lexicat/"
              "releases/download/v99.0.0/lexicon-99.0.0-1-x86_64.pkg.tar.zst' || exit 1\n"
              "head -c 512 /dev/zero\n"
              "sleep 1\n"
              "head -c 512 /dev/zero\n");
        QVERIFY(QFile::setPermissions(gh, QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner));
        if (useMirror) {
            QVERIFY(QFile::setPermissions(curl, QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner));
            write(dir.filePath("expect-mirror"), "");
        }
        const auto originalPath = qgetenv("PATH");
        const auto originalVersion = QCoreApplication::applicationVersion();
        const auto restoreEnvironment = qScopeGuard([&] {
            qputenv("PATH", originalPath);
            QCoreApplication::setApplicationVersion(originalVersion);
        });
        QVERIFY(qputenv("PATH", QFile::encodeName(dir.path()) + ':' + originalPath));
        QCoreApplication::setApplicationVersion("0.1.8");

        Backend backend(dir.filePath("state"));
        QStringList stages;
        connect(&backend, &Backend::updateCheckChanged, this, [&] { stages.append(backend.updateStatus()); });
        QVERIFY(!backend.upToDate());
        QCoreApplication::setApplicationVersion("99.0.0");
        QVERIFY(!backend.showUpdateStatus());
        backend.checkForUpdates(false);
        QTRY_VERIFY(backend.upToDate());
        QVERIFY(!backend.showUpdateStatus());

        backend.checkForUpdates(true);
        backend.setPreferUpdateMirror(true);
        QTRY_VERIFY(backend.upToDate());
        QVERIFY(!backend.showUpdateStatus());

        backend.checkForUpdates(true);
        QTRY_VERIFY(backend.upToDate());
        QVERIFY(backend.showUpdateStatus());
        backend.setPreferUpdateMirror(false);
        QVERIFY(!backend.showUpdateStatus());
        QVERIFY(!backend.canInstallUpdate());
        QCoreApplication::setApplicationVersion("0.1.8");
        backend.checkForUpdates(true);
        QVERIFY(!backend.upToDate());
        QTRY_VERIFY(backend.canInstallUpdate());
        QVERIFY(!backend.upToDate());
        backend.installUpdate(false, useMirror);
        QCOMPARE(backend.updateProgress(), 0.0);
        QTRY_COMPARE(backend.updateProgress(), 0.5);
        QVERIFY(backend.updateDetail().contains("512"));
        QTRY_VERIFY(!backend.installingUpdate());
        QVERIFY(stages.contains("Verifying the download…"));
        QCOMPARE(backend.updateProgress(), -1.0);
        QCOMPARE(backend.updateStatus(), QString("The update download could not be verified. Try again."));
    }

    void githubSyncFindsMiseInstallFromDesktopPath()
    {
        QTemporaryDir dir;
        QVERIFY(QDir(dir.path()).mkpath("mise/shims"));
        QVERIFY(QDir(dir.path()).mkpath("mise/installs/gh/global/gh_test_linux_amd64/bin"));
        const auto shim = dir.filePath("mise/shims/gh");
        const auto executable = dir.filePath("mise/installs/gh/global/gh_test_linux_amd64/bin/gh");
        write(shim, "#!/bin/sh\nexit 1\n");
        write(executable, "#!/bin/sh\n"
              "if [ \"$*\" = 'api --hostname github.com user' ]; then\n"
              "  echo '{\"login\":\"tester\",\"node_id\":\"account\"}'\n"
              "  exit 0\n"
              "fi\n"
              "exit 1\n");
        const auto permissions = QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner;
        QVERIFY(QFile::setPermissions(shim, permissions));
        QVERIFY(QFile::setPermissions(executable, permissions));

        const auto originalPath = qgetenv("PATH");
        const auto restorePath = qScopeGuard([&] { qputenv("PATH", originalPath); });
        QVERIFY(qputenv("PATH", QFile::encodeName(dir.filePath("mise/shims"))));
        Backend backend(dir.filePath("state"));
        backend.syncWithGitHub();
        QTRY_COMPARE(backend.githubSyncStatus(), QString("Could not open the private Lexicat repository."));
        QVERIFY(backend.githubSyncEnabled());
    }
#endif

    void githubSyncTransfersNotebookDeltas()
    {
        const auto git = QStandardPaths::findExecutable("git");
        if (git.isEmpty())
            QSKIP("Git is optional");
        QTemporaryDir cloud, local, other;
        QVERIFY(cloud.isValid() && local.isValid() && other.isValid());
        const auto gh = cloud.filePath("gh");
        QVERIFY(QFile::copy(QFINDTESTDATA("fake-gh.sh"), gh));
        QVERIFY(QFile::setPermissions(gh, QFileDevice::ReadOwner | QFileDevice::ExeOwner));
        write(cloud.filePath("session"), "");
        write(cloud.filePath("repository"), R"({"full_name":"tester/lexicon-notebook","node_id":"repo","private":true,"default_branch":"main"})");
        const auto server = cloud.filePath("server");
        QCOMPARE(QProcess::execute(git, {"init", "--bare", "--initial-branch=main", server}), 0);
        // Route only the test repository to a local Git server. Measure the
        // actual push stream, including ref updates and the transmitted pack.
        const auto wrapper = cloud.filePath("git");
        write(wrapper, "#!/bin/sh\nreal=\"" + git.toUtf8() + "\"\n" + R"SH(
root=${0%/*}
export GIT_ALLOW_PROTOCOL=file
server() {
    "$real" --git-dir="$root/server" -c user.name=test -c user.email=test@example.org "$@"
}
if ! server rev-parse --verify HEAD >/dev/null 2>&1; then
    blob=$(echo keep | server hash-object -w --stdin)
    tree=$(printf '100644 blob %s\tREADME.md\n' "$blob" | server mktree)
    server update-ref HEAD "$(server commit-tree "$tree" -m initial)" || exit 2
fi
case " $* " in
    *" push "*)
        if test -f "$root/race"; then
            rm "$root/race"
            server update-ref HEAD "$(server commit-tree HEAD^{tree} -p HEAD -m concurrent)" || exit 2
        fi
        export GIT_EXEC_PATH="$root" ;;
esac
exec "$real" -c "url.file://$root/server.insteadOf=https://github.com/tester/lexicon-notebook.git" "$@"
)SH");
        const auto receive = cloud.filePath("git-receive-pack");
        write(receive, "#!/bin/sh\ntee \"${0%/*}/stream\" | \"" + git.toUtf8() + "\" receive-pack \"$@\"\n");
        for (const auto &file : {wrapper, receive})
            QVERIFY(QFile::setPermissions(file, QFileDevice::ReadOwner | QFileDevice::ExeOwner));
        const auto originalPath = qgetenv("PATH");
        const auto restorePath = qScopeGuard([&] { qputenv("PATH", originalPath); });
        QVERIFY(qputenv("PATH", QFile::encodeName(cloud.path()) + ':' + originalPath));
        const QString synced = "Notebook synced with GitHub.";
        Backend first(local.path()), second(other.path());
        QByteArray text;
        for (int i = 0; i < 10000; ++i)
            text += QCryptographicHash::hash(QByteArray::number(i), QCryptographicHash::Sha256).toHex();
        QVERIFY(first.saveSentence("large", "adjective", "Big", QString::fromLatin1(text)));
        first.syncWithGitHub();
        QTRY_COMPARE(first.githubSyncStatus(), synced);
        const auto stream = cloud.filePath("stream");
        const auto initial = QFileInfo(stream).size();
        QVERIFY(initial > 200000);
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        QCOMPARE(second.notebook(), first.notebook());
        QVERIFY(first.saveSentence("birch", "noun", "A tree", "A birch grew.", {}, "Forest"));
        QVERIFY(first.setSentenceSourceArchived("Forest", true));
        first.syncWithGitHub();
        QTRY_COMPARE(first.githubSyncStatus(), synced);
        const auto delta = QFileInfo(stream).size();
        qInfo() << "Git upload bytes, initial and incremental" << initial << delta;
        QVERIFY(delta > 0 && delta < initial / 10);
        // Each device retains its own word order.
        const auto byWord = [](const Backend &device) {
            QVariantMap words;
            for (const auto &item : device.notebook())
                words.insert(item.toMap().value("word").toString(), item);
            return words;
        };
        QVERIFY(QFile::remove(stream));
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        QCOMPARE(byWord(second), byWord(first));
        QVERIFY(!QFile::exists(stream));
        QCOMPARE(second.archivedSentenceSources(), QStringList{"Forest"});
        write(cloud.filePath("race"), "");
        QVERIFY(second.saveSentence("oak", "noun", "A tree", "An oak grew."));
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), QString("GitHub rejected the update. Sync will check again."));
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        first.syncWithGitHub();
        QTRY_COMPARE(first.githubSyncStatus(), synced);
        QCOMPARE(byWord(second), byWord(first));
        // Applying a merge must not trigger a second automatic sync.
        QSignalSpy firstChanges(&first, &Backend::githubSyncChanged);
        QSignalSpy secondChanges(&second, &Backend::githubSyncChanged);
        QTest::qWait(1800);
        QCOMPARE(firstChanges.count(), 0);
        QCOMPARE(secondChanges.count(), 0);
        QCOMPARE(QProcess::execute(git, {"--git-dir=" + server, "cat-file", "-e", "HEAD:README.md"}), 0);
        QVERIFY(!QFile::exists(cloud.filePath("put-request")));
    }

    void massRemovalNeedsFreshApprovalOnEachDevice()
    {
        QTemporaryDir cloud, a, b;
        const auto gh = cloud.filePath("gh");
        QVERIFY(QFile::copy(QFINDTESTDATA("fake-gh.sh"), gh));
        QVERIFY(QFile::setPermissions(gh, QFileDevice::ReadOwner | QFileDevice::ExeOwner));
        const auto originalPath = qgetenv("PATH");
        const auto restorePath = qScopeGuard([&] { qputenv("PATH", originalPath); });
        QVERIFY(qputenv("PATH", QFile::encodeName(cloud.path()) + ':' + originalPath));
        write(cloud.filePath("session"), "");
        Backend first(a.path()), second(b.path());
        const QString synced = "Notebook synced with GitHub.";
        for (int i = 0; i < 10; ++i)
            QVERIFY(first.saveSentence(QString::number(i), "noun", "Test", "A test."));
        first.syncWithGitHub();
        QTRY_COMPARE(first.githubSyncStatus(), synced);
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        const auto baseline = second.notebookRevision();
        const auto full = NotebookStore::read(a.path());
        QVERIFY(NotebookBackup::snapshot(a.path(), full.toJson(QJsonDocument::Compact), false));
        const QJsonDocument one(QJsonArray{full.array().first()});
        QVERIFY(NotebookStore::save(a.path(), one));
        first.syncWithGitHub();
        QTRY_VERIFY(!first.pendingLoss().isEmpty());
        const auto token = first.pendingLoss();
        QVERIFY(NotebookStore::save(a.path(), QJsonDocument(QJsonArray{})));
        first.confirmSyncLoss(token);
        QTRY_VERIFY(!first.githubSyncBusy());
        QVERIFY(!first.pendingLoss().isEmpty());
        QVERIFY(first.pendingLoss() != token);
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        QCOMPARE(second.notebookRevision(), baseline);
        first.confirmSyncLoss(first.pendingLoss());
        QTRY_COMPARE(first.githubSyncStatus(), synced);
        second.syncWithGitHub();
        QTRY_VERIFY(!second.pendingLoss().isEmpty());
        QCOMPARE(second.notebookRevision(), baseline);
        second.confirmSyncLoss(second.pendingLoss());
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        QVERIFY(second.notebook().isEmpty());
        QVERIFY(NotebookBackup::snapshot(a.path(), one.toJson(QJsonDocument::Compact), false));
        const auto pinned = NotebookBackup::files(a.path()).filter("protected-");
        QCOMPARE(pinned.size(), 1);
        QCOMPARE(QJsonDocument::fromJson(NotebookBackup::read(a.filePath("backups/" + pinned.first()))), full);
        auto entry = one.array().first().toObject();
        entry["senses"] = QJsonArray{};
        QVERIFY(NotebookBackup::loss(one.array(), QJsonArray{entry}).suspicious);
    }

    void githubSyncHandlesLargeNotebookByBlobId()
    {
        QTemporaryDir cloud, local, other;
        QVERIFY(cloud.isValid() && local.isValid() && other.isValid());
        const auto gh = cloud.filePath("gh");
        QVERIFY(QFile::copy(QFINDTESTDATA("fake-gh.sh"), gh));
        QVERIFY(QFile::setPermissions(gh, QFileDevice::ReadOwner | QFileDevice::ExeOwner));
        const auto originalPath = qgetenv("PATH");
        const auto restorePath = qScopeGuard([&] { qputenv("PATH", originalPath); });
        QVERIFY(qputenv("PATH", QFile::encodeName(cloud.path()) + ':' + originalPath));
        write(cloud.filePath("session"), "");
        Backend first(local.path());
        QVERIFY(first.saveSentence("large", "adjective", "Big", QString(1100000, 'x')));
        first.syncWithGitHub();
        const QString synced = "Notebook synced with GitHub.";
        QTRY_COMPARE_WITH_TIMEOUT(first.githubSyncStatus(), synced, 15000);
        QFile uploaded(cloud.filePath("notebook"));
        QVERIFY(uploaded.open(QIODevice::ReadOnly));
        auto blob = QJsonDocument::fromJson(uploaded.readAll()).object();
        uploaded.close();
        const auto data = QByteArray::fromBase64(blob.value("content").toString().toLatin1());
        QVERIFY(data.size() > 1024 * 1024);
        QCOMPARE(data, QJsonDocument::fromJson(data).toJson(QJsonDocument::Compact));
        const QString sha(40, 'a');
        blob.insert("sha", sha);
        write(uploaded.fileName(), QJsonDocument(blob).toJson());
        write(cloud.filePath("blob-id"), sha.toLatin1());
        const QJsonObject metadata{{"sha", sha}, {"encoding", "none"}, {"size", data.size()}};
        write(cloud.filePath("large-metadata"), QJsonDocument(metadata).toJson());
        Backend second(other.path());
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        QCOMPARE(second.notebook(), first.notebook());
        blob.insert("sha", QString(40, 'b'));
        write(uploaded.fileName(), QJsonDocument(blob).toJson());
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), QString("The GitHub notebook is invalid or incomplete."));
        QCOMPARE(second.notebook(), first.notebook());
    }

    void githubSyncRestoresRemoteEditsAndProtectsConflicts()
    {
        QTemporaryDir cloud;
        QTemporaryDir firstDir;
        QTemporaryDir secondDir;
        QVERIFY(cloud.isValid() && firstDir.isValid() && secondDir.isValid());
        QFile gh(cloud.filePath("gh"));
        QVERIFY(gh.open(QIODevice::WriteOnly));
        QFile fixture(QFINDTESTDATA("fake-gh.sh"));
        QVERIFY(fixture.open(QIODevice::ReadOnly));
        const QByteArray script = fixture.readAll();
        QCOMPARE(gh.write(script), script.size());
        QVERIFY(gh.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner));
        gh.close();
        const auto originalPath = qgetenv("PATH");
        const auto restorePath = qScopeGuard([&] { qputenv("PATH", originalPath); });
        QVERIFY(qputenv("PATH", QFile::encodeName(cloud.path()) + ':' + originalPath));

        const QString synced = "Notebook synced with GitHub.";
        // The earned calendar survives even when the synced words no longer show the streak.
        QSettings earned(firstDir.filePath("appearance.ini"), QSettings::IniFormat);
        earned.setValue("calendarUnlocked", true);
        earned.sync();
        Backend first(firstDir.path());
        first.search("of the hour");
        QCOMPARE(first.history(), QStringList{"of the hour"});
        QVERIFY(first.saveSentence("willow", "noun", "A tree", "The willow grew."));
        QVERIFY(first.saveSentence("birch", "noun", "A tree", "The birch grew."));
        first.syncWithGitHub();
        QTRY_COMPARE(first.githubLoginCode(), QString("TEST-1234"));
        QVERIFY(first.githubLoginActive());
        QCOMPARE(first.githubLoginUrl(), QString("https://github.com/login/device"));
        first.cancelGitHubSignIn();
        QTRY_VERIFY(!first.githubSyncBusy());
        QVERIFY(first.githubLoginCode().isEmpty());

        QFile clipboardMode(cloud.filePath("clipboard-mode"));
        QVERIFY(clipboardMode.open(QIODevice::WriteOnly));
        clipboardMode.close();
        first.syncWithGitHub();
        QTRY_COMPARE(first.githubLoginCode(), QString("TEST-5678"));
        QCOMPARE(first.githubLoginUrl(), QString("https://github.com/login/device"));
        QFile approval(cloud.filePath("approved"));
        QVERIFY(approval.open(QIODevice::WriteOnly));
        approval.close();
        QTRY_COMPARE(first.githubSyncStatus(), synced);

        QFile legacyState(secondDir.filePath("state.json"));
        QVERIFY(legacyState.open(QIODevice::WriteOnly));
        QVERIFY(legacyState.write(R"({"history":["legacy lookup"]})") > 0);
        legacyState.close();
        Backend second(secondDir.path());
        QVERIFY(!second.calendarUnlocked());
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        QCOMPARE(second.notebook().size(), 2);
        QCOMPARE(second.history(), (QStringList{"of the hour", "legacy lookup"}));
        QVERIFY(second.calendarUnlocked());
        QVERIFY(second.calendarNotice());

        QVERIFY(first.saveSentence("willow", "noun", "A tree", "Local willow."));
        QVERIFY(first.saveSentence("birch", "noun", "A tree", "Local birch."));
        QVERIFY(second.deleteNotebookWord("willow"));
        QVERIFY(second.deleteNotebookWord("birch"));
        first.clearHistory();
        first.syncWithGitHub();
        QTRY_COMPARE(first.githubSyncStatus(), synced);

        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncConflict(), QString("birch"));
        QVERIFY(second.notebook().isEmpty());
        QVERIFY(second.history().isEmpty());
        QVERIFY(second.calendarUnlocked());

        second.search("of the hour");
        QTRY_VERIFY(!second.githubSyncBusy());
        // A lookup schedules an automatic sync even while a notebook conflict is open.
        QTRY_VERIFY_WITH_TIMEOUT([&] {
            QFile remoteHistory(cloud.filePath("recent-lookups.json"));
            if (!remoteHistory.open(QIODevice::ReadOnly))
                return false;
            const auto payload = QJsonDocument::fromJson(remoteHistory.readAll()).object();
            const auto data = QByteArray::fromBase64(payload.value("content").toString().toLatin1());
            return QJsonDocument::fromJson(data).object().value("lookups").toObject().contains("of the hour");
        }(), 5000);
        QTRY_VERIFY(!second.githubSyncBusy());
        QCOMPARE(second.githubSyncConflict(), QString("birch"));
        second.resolveGitHubConflict(false);
        QTRY_COMPARE(second.githubSyncConflict(), QString("willow"));
        second.resolveGitHubConflict(true);
        QTRY_COMPARE(second.githubSyncStatus(), synced);
        QCOMPARE(second.notebook().size(), 1);
        QCOMPARE(second.notebook().first().toMap().value("word").toString(), QString("birch"));

        second.clearHistory();
        second.syncWithGitHub();
        QTRY_COMPARE(second.githubSyncStatus(), synced);

        Backend reopened(firstDir.path());
        QTRY_COMPARE(reopened.githubSyncStatus(), synced);
        QVERIFY(reopened.history().isEmpty());
        QCOMPARE(reopened.notebook(), second.notebook());
        reopened.disconnectGitHub();
        QVERIFY(!reopened.githubSyncEnabled());
        Backend disconnected(firstDir.path());
        QVERIFY(!disconnected.githubSyncEnabled());
        QCOMPARE(disconnected.notebook(), second.notebook());

        // Restoring an older snapshot must not silently erase a newer cloud edit.
        const auto local = firstDir.filePath("older.json.br");
        QVERIFY(NotebookBackup::write(local, R"([{"word":"birch","senses":[{"partOfSpeech":"noun","definition":"A tree","sentences":["Older."]}]}])"));
        QVERIFY(disconnected.restoreNotebook(QUrl::fromLocalFile(local), disconnected.notebookRevision()).isEmpty());
        QVERIFY(!disconnected.githubSyncEnabled());
        disconnected.syncWithGitHub();
        QTRY_COMPARE(disconnected.githubSyncConflict(), QString("birch"));
        disconnected.resolveGitHubConflict(false);
        QTRY_COMPARE(disconnected.githubSyncStatus(), synced);
        QCOMPARE(disconnected.notebook(), second.notebook());
        disconnected.disconnectGitHub();

        QFile repo(cloud.filePath("repository"));
        QVERIFY(repo.open(QIODevice::WriteOnly | QIODevice::Truncate));
        QVERIFY(repo.write(R"({"full_name":"tester/lexicon-notebook","node_id":"repo","private":false})") > 0);
        repo.close();
        disconnected.syncWithGitHub();
        QTRY_COMPARE(disconnected.githubSyncStatus(),
                     QString("Sync needs the original private repository tester/lexicon-notebook."));
        QCOMPARE(disconnected.notebook(), second.notebook());
    }

    void notebookMergesSavesFromTwoWindows()
    {
        QTemporaryDir dir;
        Backend first(dir.path());
        Backend second(dir.path());
        QVERIFY(first.saveSentence("willow", "", "A tree", "A willow shaded the path."));
        QVERIFY(second.saveSentence("amble", "", "Walk slowly", "We ambled home."));
        Backend reopened(dir.path());
        QCOMPARE(reopened.notebook().size(), 2);
    }

    void notebookRenamesAndDeletesWordsAcrossWindows()
    {
        QTemporaryDir dir;
        Backend first(dir.path());
        QVERIFY(first.saveSentence("bank", "noun", "A river edge", "We sat on the bank."));
        Backend second(dir.path());
        QVERIFY(first.saveSentence("bank", "noun", "A financial institution", "The bank was closed."));
        const Backend saved(dir.path());
        const auto senses = saved.notebook().constFirst().toMap().value("senses");
        QVERIFY(first.saveSentence("willow", "", "A tree", "A willow shaded the path."));

        QVERIFY(!second.renameNotebookWord("bank", " WILLOW "));
        QVERIFY(!second.renameNotebookWord("bank", "   "));
        QVERIFY(second.renameNotebookWord("bank", "Bank"));
        QCOMPARE(second.notebook().constFirst().toMap().value("word").toString(), QString("Bank"));
        QVERIFY(second.renameNotebookWord("Bank", " River   bank "));

        Backend renamed(dir.path());
        QCOMPARE(renamed.notebook().size(), 2);
        const auto entry = renamed.notebook().constFirst().toMap();
        QCOMPARE(entry.value("word").toString(), QString("River bank"));
        QCOMPARE(entry.value("senses"), senses);

        QVERIFY(second.deleteNotebookWord("RIVER BANK"));
        QCOMPARE(second.notebook().size(), 1);
        Backend reopened(dir.path());
        QCOMPARE(reopened.notebook().size(), 1);
        QCOMPARE(reopened.notebook().constFirst().toMap().value("word").toString(), QString("willow"));
    }

    void builtInPhraseOpensAsADefinition()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        backend.search("Of  the hour", "wiktionary");

        QCOMPARE(backend.status(), QString("found"));
        QCOMPARE(backend.entries().size(), 1);
        const auto entry = backend.entries().first().toMap();
        QCOMPARE(entry.value("partOfSpeech").toString(), QString("phrase"));
        const auto senses = entry.value("senses").toList();
        QCOMPARE(senses.size(), 1);
        QVERIFY(!senses.first().toMap().value("definition").toString().isEmpty());
    }

    void emptySearchResetsTheResult()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        backend.search("   ");
        QCOMPARE(backend.status(), QString("idle"));
        QVERIFY(backend.entries().isEmpty());
    }

    void notebookKeepsSentencesByMeaningAcrossRestarts()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QVERIFY(backend.saveSentence("bank", "noun", "A river edge", "We sat on the bank."));
        QVERIFY(backend.saveSentence("Bank", "noun", "A financial institution", "The bank was closed."));
        QVERIFY(backend.saveSentence("willow", "", "A kind of tree", "A willow shaded the path."));
        QCOMPARE(backend.notebook().first().toMap().value("word").toString(), QString("willow"));

        Backend reopened(dir.path());
        QVERIFY(reopened.saveSentence("bank", "noun", "A river edge", "The bank was muddy."));
        QVERIFY(reopened.saveSentence("bank", "noun", "A river edge", "The bank was muddy."));
        QCOMPARE(reopened.notebook().size(), 2);
        const auto bank = reopened.notebook().first().toMap();
        QCOMPARE(bank.value("word").toString(), QString("bank"));
        const auto senses = bank.value("senses").toList();
        QCOMPARE(senses.size(), 2);
        QCOMPARE(senses.at(0).toMap().value("sentences").toStringList(),
                 QStringList({"We sat on the bank.", "The bank was muddy."}));
        QCOMPARE(senses.at(1).toMap().value("sentences").toStringList(),
                 QStringList({"The bank was closed."}));
        QVERIFY(reopened.history().isEmpty());
    }

    void sentencePickerCreatesAndReusesSources()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("lexiconTextFamily", QString());
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import QtQuick.Controls
            ApplicationWindow {
                visible: true
                width: 440
                height: 450
                SentenceNotes {
                    objectName: "notes"
                    width: parent.width
                    word: "test"
                    definition: "Trial"
                    editableAttribution: true
                    sentences: backend.notebook[0]?.senses[0]?.sentences ?? []
                    sentenceSources: backend.notebook[0]?.senses[0]?.sentenceSources ?? ({})
                    definitionContent: Text { text: "Trial" }
                    sentenceEditors: QtObject { property var activeAddition }
                    Component.onCompleted: beginAddingSentence()
                }
            }
        )", QUrl("qrc:/SourceTest.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *picker = root->findChild<QQuickItem *>("sentenceSourcePicker");
        auto *draft = root->findChild<QQuickItem *>("sentenceDraft");
        auto *name = root->findChild<QQuickItem *>("sentenceSourceName");
        auto *save = root->findChild<QQuickItem *>("saveSentenceButton");
        QVERIFY(picker && draft && name && save);
        const auto center = [](QQuickItem *item) {
            return item->mapToScene(QPointF(item->width() / 2, item->height() / 2));
        };
        QTRY_VERIFY(qAbs(center(picker).y() - center(save).y()) < 1);
        QVERIFY(draft->height() >= 120);
        const auto menuInk = picker->property("ink");
        QCOMPARE(picker->property("currentText").toString(), "-");
        picker->setProperty("currentIndex", 1);
        QVERIFY(QMetaObject::invokeMethod(picker, "activated", Q_ARG(int, 1)));
        auto *saveSource = root->findChild<QQuickItem *>("saveSourceButton");
        QVERIFY(saveSource && !saveSource->isEnabled());
        name->setProperty("text", "Disco");
        QVERIFY(saveSource->isEnabled());
        QVERIFY(QMetaObject::invokeMethod(saveSource, "clicked"));
        QVERIFY(QMetaObject::invokeMethod(picker, "editOption", Q_ARG(int, 0)));
        QCOMPARE(name->property("text").toString(), "Disco");
        name->setProperty("text", "Disco Elysium");
        QVERIFY(saveSource->isEnabled());
        QVERIFY(QMetaObject::invokeMethod(saveSource, "clicked"));
        QVERIFY(!name->isVisible());
        QCOMPARE(picker->property("currentText").toString(), "Disco Elysium");
        QVERIFY(!save->isEnabled());
        QVERIFY(backend.notebook().isEmpty());
        Backend reopened(dir.path());
        QCOMPARE(reopened.sentenceSources(), QStringList{"Disco Elysium"});
        QVERIFY(!reopened.saveSentenceSource("-"));
        draft->setProperty("text", "A test.");
        QVERIFY(save->isEnabled());
        QVERIFY(QMetaObject::invokeMethod(save, "clicked"));
        QTRY_VERIFY(!root->findChild<QQuickItem *>("sentenceSourcePicker"));
        QCOMPARE(backend.sentenceSources(), QStringList{"Disco Elysium"});
        // Repeater delegates belong to the visual tree, outside QObject::findChild.
        const auto visualItem = [&](const QString &name) -> QQuickItem * {
            QList<QQuickItem *> items{qobject_cast<QQuickWindow *>(root.data())->contentItem()};
            while (!items.isEmpty()) {
                auto *item = items.takeLast();
                if (item->objectName() == name)
                    return item;
                items.append(item->childItems());
            }
            return nullptr;
        };
        auto *attribution = visualItem("editSentenceSource");
        QVERIFY(attribution);
        QCOMPARE(attribution->property("text").toString(), "Disco Elysium");
        const auto labelPosition = center(attribution);
        const auto initialHeight = root->findChild<QQuickItem *>("notes")->height();
        QVERIFY(QMetaObject::invokeMethod(attribution, "clicked"));
        picker = visualItem("sentenceSourcePicker");
        QVERIFY(picker);
        draft = visualItem("sentenceDraft");
        QVERIFY(!draft || !draft->isVisible());
        auto *popup = picker->property("popup").value<QObject *>();
        QVERIFY(popup);
        QTRY_VERIFY(popup->property("visible").toBool());
        QTRY_VERIFY(popup->property("opened").toBool());
        QVERIFY(attribution->isVisible());
        QCOMPARE(center(attribution), labelPosition);
        QCOMPARE(center(picker), labelPosition);
        QCOMPARE(picker->property("ink"), menuInk);
        QTest::mouseMove(attribution->window(), labelPosition.toPoint());
        QTRY_VERIFY(attribution->property("hovered").toBool());
        QCOMPARE(picker->property("ink"), menuInk);
        QCOMPARE(root->findChild<QQuickItem *>("notes")->height(), initialHeight);
        auto *cancel = visualItem("cancelSentenceButton");
        QVERIFY(cancel && !cancel->isVisible());
        const auto before = backend.notebook();
        QSignalSpy changed(&backend, &Backend::notebookChanged);
        QVERIFY(backend.setSentenceSourceArchived("Disco Elysium", true));
        QCOMPARE(picker->property("displayText").toString(), "Disco Elysium");
        QCOMPARE(picker->property("currentIndex").toInt(), -1);
        QCOMPARE(backend.savedSentenceSource("A test."), "Disco Elysium");
        QVERIFY(backend.setSentenceSourceArchived("Disco Elysium", false));
        QCOMPARE(picker->property("currentIndex").toInt(), 0);
        QCOMPARE(picker->property("displayText").toString(), "Disco Elysium");
        QVERIFY(QMetaObject::invokeMethod(picker, "activated", Q_ARG(int, 0)));
        QTRY_VERIFY(!visualItem("sentenceSourcePicker"));
        QCOMPARE(changed.count(), 0);
        QCOMPARE(backend.notebook(), before);
        QVERIFY(QMetaObject::invokeMethod(attribution, "clicked"));
        picker = visualItem("sentenceSourcePicker");
        QVERIFY(picker);
        picker->setProperty("currentIndex", 1);
        QVERIFY(QMetaObject::invokeMethod(picker, "activated", Q_ARG(int, 1)));
        QTRY_VERIFY(!visualItem("sentenceSourcePicker"));
        const auto sense = backend.notebook().first().toMap().value("senses").toList().first().toMap();
        QCOMPARE(sense.value("sentences").toStringList(), QStringList{"A test."});
        QVERIFY(!sense.contains("sentenceSources"));
        root->setProperty("width", 300);
        auto *notes = root->findChild<QQuickItem *>("notes");
        QVERIFY(notes);
        QVERIFY(QMetaObject::invokeMethod(notes, "beginAddingSentence"));
        QTRY_VERIFY(root->findChild<QQuickItem *>("sentenceSourcePicker") &&
                    root->findChild<QQuickItem *>("sentenceSourcePicker")->property("count").toInt() == 3);
        picker = root->findChild<QQuickItem *>("sentenceSourcePicker");
        QCOMPARE(picker->property("currentText").toString(), "-");
        picker->setProperty("currentIndex", 0);
        QVERIFY(QMetaObject::invokeMethod(picker, "activated", Q_ARG(int, 0)));
        QCOMPARE(picker->property("currentText").toString(), "Disco Elysium");
        QTRY_VERIFY(qAbs(picker->mapToItem(notes, QPointF(picker->width(), 0)).x() - notes->width()) < 1);
        save = root->findChild<QQuickItem *>("saveSentenceButton");
        QVERIFY(save);
        QTRY_VERIFY(center(picker).y() > center(save).y());
        draft = root->findChild<QQuickItem *>("sentenceDraft");
        QVERIFY(draft);
        QTRY_VERIFY(draft->height() < 120);
        draft->setProperty("text", "Another test.");
        QVERIFY(QMetaObject::invokeMethod(save, "clicked"));
        QTRY_VERIFY(!root->findChild<QQuickItem *>("sentenceSourcePicker"));
        QVERIFY(backend.saveSentenceSource("Journal"));
        QVERIFY(QMetaObject::invokeMethod(notes, "beginAddingSentence"));
        picker = root->findChild<QQuickItem *>("sentenceSourcePicker");
        draft = root->findChild<QQuickItem *>("sentenceDraft");
        QVERIFY(picker && draft);
        QCOMPARE(picker->property("currentText").toString(), "Journal");
        draft->setProperty("text", "Another test.");
        QCOMPARE(picker->property("currentText").toString(), "Disco Elysium");
        picker->setProperty("currentIndex", 2);
        QVERIFY(QMetaObject::invokeMethod(picker, "activated", Q_ARG(int, 2)));
        draft->setProperty("text", "Another test. ");
        QCOMPARE(picker->property("currentText").toString(), "-");
        QVERIFY(QMetaObject::invokeMethod(visualItem("cancelSentenceButton"), "clicked"));
        QTRY_VERIFY(!visualItem("sentenceSourcePicker"));
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        window->resize(340, 380);
        notes->setY(160);
        QTRY_VERIFY(visualItem("editSentenceSource"));
        auto *label = visualItem("editSentenceSource");
        const auto sentence = label->property("text").toString() == "-" ? "A test." : "Another test.";
        QVERIFY(QMetaObject::invokeMethod(label, "clicked"));
        picker = visualItem("sentenceSourcePicker");
        QVERIFY(picker);
        popup = picker->property("popup").value<QObject *>();
        QTRY_VERIFY(popup->property("opened").toBool());
        auto *create = visualItem("newSourceAction");
        QVERIFY(create);
        QTest::mouseClick(window, Qt::LeftButton, {}, center(create).toPoint());
        QTRY_VERIFY(!popup->property("visible").toBool());
        QTRY_VERIFY(visualItem("sentenceSourceName") && visualItem("sentenceSourceName")->hasActiveFocus());
        name = visualItem("sentenceSourceName");
        saveSource = visualItem("saveSourceButton");
        QVERIFY(saveSource && saveSource->isVisible());
        QVERIFY(center(name).y() > 0 && center(saveSource).y() < window->height());
        name->setProperty("text", "New book");
        QTRY_VERIFY(saveSource->isEnabled());
        QTest::mouseClick(window, Qt::LeftButton, {}, center(saveSource).toPoint());
        QTRY_COMPARE(backend.savedSentenceSource(sentence), "New book");
    }

    void timelineBulkLabelsPreserveHistory()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QVERIFY(backend.saveSentence("one", "noun", "First", "Shared."));
        QVERIFY(backend.saveSentence("two", "noun", "Second", "Shared."));
        QVERIFY(backend.saveSentence("two", "noun", "Second", "Separate."));
        QVERIFY(backend.saveSentence("three", "noun", "Third", "Protected.", {}, "Book"));
        QVERIFY(backend.saveSentenceSource("Game"));
        QVERIFY(backend.saveSentenceSource("Old"));
        QVERIFY(backend.setSentenceSourceArchived("Old", true));
        const auto before = backend.notebook();
        const auto revision = backend.refreshTimelineRevision();
        QVERIFY(!backend.assignTimelineSource({"Shared."}, {}, "Old", revision));
        QVERIFY(!backend.assignTimelineSource({"Shared.", "Protected."}, {}, "Game", revision));
        QVERIFY(!backend.assignTimelineSource({"Shared.", "Gone."}, {}, "Game", revision));
        QCOMPARE(backend.notebook(), before);
        QVERIFY(backend.assignTimelineSource({"Shared.", "Separate."}, {}, "Game", revision));
        QVERIFY(!NotebookBackup::files(dir.path()).filter("before-").isEmpty());
        Backend reopened(dir.path());
        const auto after = reopened.notebook();
        QCOMPARE(after.size(), before.size());
        int copies = 0;
        for (int i = 0; i < before.size(); ++i) {
            auto record = after[i].toMap();
            auto senses = record["senses"].toList();
            for (auto &value : senses) {
                auto sense = value.toMap();
                if (!sense["sentences"].toStringList().contains("Shared."))
                    continue;
                QCOMPARE(sense.take("sentenceSources").toMap().value("Shared.").toString(), "Game");
                value = sense;
                ++copies;
            }
            record["senses"] = senses;
            QCOMPARE(record, before[i].toMap());
        }
        QCOMPARE(copies, 2);
        QCOMPARE(reopened.savedSentenceSource("Separate."), "Game");
        QCOMPARE(reopened.savedSentenceSource("Protected."), "Book");
        const auto stale = backend.notebookRevision();
        QVERIFY(reopened.assignTimelineSource({"Shared."}, "Game", "Book", stale));
        QVERIFY(!backend.assignTimelineSource({"Separate."}, "Game", "Book", stale));
        QCOMPARE(backend.refreshTimelineRevision(), reopened.notebookRevision());
        QCOMPARE(backend.savedSentenceSource("Shared."), "Book");
        QCOMPARE(backend.savedSentenceSource("Separate."), "Game");
    }

    void timelineDateAndSourceFilters()
    {
        QTemporaryDir dir;
        write(dir.filePath("notebook.json"), R"([{"word":"older","created":"2024-01-01T12:00:00",
            "updated":"2024-05-01T12:00:00","senses":[{"definition":"Earlier",
            "partOfSpeech":"adjective","sentences":["Shared.","Unique."]}]},
            {"word":"newer","created":"2024-02-01T12:00:00","updated":"2024-06-01T12:00:00",
            "senses":[{"definition":"Later","partOfSpeech":"adjective","sentences":["Shared."]}]}])");
        Backend backend(dir.path());
        QVERIFY(backend.saveSentenceSource("Game"));
        Theme theme(dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import QtQuick.Controls
            ApplicationWindow {
                visible: true
                width: 780
                height: 720
                SentenceTimeline { Component.onCompleted: open() }
            }
        )", QUrl("qrc:/TimelineTest.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        const auto find = [&](const char *name) { return root->findChild<QObject *>(name); };
        auto *timeline = find("sentenceTimeline");
        auto *basis = find("timelineBasis");
        auto *mode = find("timelineComparison");
        auto *list = find("timelineList");
        QVERIFY(timeline && basis && mode && list);
        QTRY_COMPARE(list->property("count").toInt(), 3);
        QVERIFY(QMetaObject::invokeMethod(find("timelinePickDate"), "click"));
        auto *calendar = find("timelineCalendar");
        QTRY_VERIFY(calendar->property("opened").toBool());
        QVERIFY(QMetaObject::invokeMethod(calendar, "close"));
        timeline->setProperty("day", QDateTime(QDate(2024, 1, 1), QTime(12, 0)));
        basis->setProperty("currentIndex", 1);
        mode->setProperty("currentIndex", 1);
        QCOMPARE(list->property("count").toInt(), 2);
        mode->setProperty("currentIndex", 4);
        QCOMPARE(list->property("count").toInt(), 3);
        mode->setProperty("currentIndex", 3);
        QCOMPARE(list->property("count").toInt(), 0);
        mode->setProperty("currentIndex", 2);
        basis->setProperty("currentIndex", 2);
        QCOMPARE(list->property("count").toInt(), 3);
        basis->setProperty("currentIndex", 1);
        find("timelineScope")->setProperty("currentIndex", 1);
        QCOMPARE(list->property("count").toInt(), 1);
        QVERIFY(QMetaObject::invokeMethod(find("timelineBulk"), "click"));
        auto *review = find("timelineReview");
        QTRY_VERIFY(review->property("opened").toBool());
        QCOMPARE(review->property("extra").toInt(), 1);
        auto *target = find("timelineDestination");
        QCOMPARE(target->property("currentIndex").toInt(), -1);
        target->setProperty("currentIndex", 0);
        QVERIFY(QMetaObject::invokeMethod(review, "applied"));
        QTRY_COMPARE(list->property("count").toInt(), 0);
        QCOMPARE(backend.savedSentenceSource("Shared."), "Game");
        QVERIFY(backend.savedSentenceSource("Unique.").isEmpty());
    }

    void sentenceTimelineSeparatesLegacyCluesFromTextEdits()
    {
        QTemporaryDir dir;
        const QByteArray records = R"([{"word":"older","created":"2024-01-01T00:00:00Z",
            "updated":"2024-05-01T00:00:00Z","senses":[{"definition":"Earlier",
            "partOfSpeech":"adjective","sentences":["Old example.","Second example."]}]}])";
        write(dir.filePath("notebook.json"), records);
        auto earlier = records;
        earlier.replace("2024-05", "2024-02").replace(",\"Second example.\"", "");
        QVERIFY(QDir(dir.path()).mkpath("backups"));
        QVERIFY(NotebookBackup::write(dir.filePath("backups/daily-2024-02-01.json.br"), earlier));
        Backend backend(dir.path());
        QVERIFY(backend.saveSentence("new", "adjective", "Recent", "New example."));
        QVERIFY(backend.reviseSentence("new", "adjective", "Recent", "New example.", "Edited."));
        const auto before = backend.notebook();
        QSignalSpy ready(&backend, &Backend::sentenceTimelineReady);
        backend.loadSentenceTimeline();
        QTRY_COMPARE(ready.count(), 1);
        const auto rows = ready.takeFirst().first().toList();
        QCOMPARE(rows.size(), 3);
        QCOMPARE(rows[0].toMap().value("sentence").toString(), "Edited.");
        QCOMPARE(rows[0].toMap().value("kind").toString(), "sentence");
        QCOMPARE(rows[1].toMap().value("kind").toString(), "word");
        QCOMPARE(rows[2].toMap().value("kind").toString(), "backup");
        QCOMPARE(rows[2].toMap().value("time").toDateTime().toUTC().date(), QDate(2024, 2, 1));
        QCOMPARE(backend.notebook(), before);
        QVERIFY(backend.reviseSentence("new", "adjective", "Recent", "Edited.", "Edited.", "Game"));
        Backend reopened(dir.path());
        QSignalSpy reloaded(&reopened, &Backend::sentenceTimelineReady);
        reopened.loadSentenceTimeline();
        QTRY_COMPARE(reloaded.count(), 1);
        const auto first = reloaded.takeFirst().first().toList().first().toMap();
        QCOMPARE(first.value("time"), rows[0].toMap().value("time"));
        QCOMPARE(first.value("source").toString(), "Game");
        QVERIFY(reopened.deleteSentence("new", "adjective", "Recent", "Edited."));
        QCOMPARE(reopened.notebook().size(), 1);
    }

    void sourceArchiveRoundTrip()
    {
        QTemporaryDir dir, copy;
        write(dir.filePath("notebook.json"), R"([{"word":"old","created":"2024-01-01T00:00:00Z",
            "updated":"2024-02-01T00:00:00Z","senses":[{"definition":"Earlier","partOfSpeech":"adj",
            "sentences":["An old book."],"sentenceSources":{"An old book.":"Book"}}]}])");
        Backend backend(dir.path());
        QVERIFY(backend.archivedSentenceSources().isEmpty());
        QVERIFY(backend.saveSentenceSource("Book"));
        QVERIFY(backend.saveSentence("book", "noun", "Text", "An old book.", {}, "Book"));
        const auto before = backend.notebook();
        const auto stats = backend.activityCounts();
        QSignalSpy rows(&backend, &Backend::notebookChanged);
        QVERIFY(backend.setSentenceSourceArchived("Book", true));
        QCOMPARE(rows.count(), 0);
        QCOMPARE(backend.notebook(), before);
        QCOMPARE(backend.activityCounts(), stats);
        QCOMPARE(backend.notebookSources(), QStringList({"Book", "Book"}));
        QVERIFY(backend.lastSentenceSource().isEmpty());
        QVERIFY(!backend.saveSentenceSource("Book"));
        QVERIFY(!backend.saveSentence("new", "", "Fresh", "New.", {}, "Book"));
        Backend reopened(dir.path());
        QCOMPARE(reopened.archivedSentenceSources(), QStringList{"Book"});
        QVERIFY(reopened.lastSentenceSource().isEmpty());
        QVERIFY(reopened.saveSentenceSource("Unused"));
        QVERIFY(reopened.setSentenceSourceArchived("Unused", true));
        Backend preferences(dir.path());
        QVERIFY(preferences.archivedSentenceSources().contains("Unused"));
        QVERIFY(preferences.renameSentenceSource("Unused", "Unused 2"));
        QVERIFY(preferences.archivedSentenceSources().contains("Unused 2"));
        QVERIFY(preferences.deleteSentenceSource("Unused 2"));
        QVERIFY(!preferences.sentenceSources().contains("Unused 2"));
        const auto url = QUrl::fromLocalFile(copy.filePath("archive.json"));
        QVERIFY(reopened.exportNotebook(url, reopened.notebook()));
        Backend restored(copy.path());
        QVERIFY(restored.restoreNotebook(url, restored.notebookRevision()).isEmpty());
        QCOMPARE(restored.archivedSentenceSources(), QStringList{"Book"});
        QCOMPARE(restored.notebook(), before);
        QVERIFY(restored.renameSentenceSource("Book", "Novel"));
        QCOMPARE(restored.archivedSentenceSources(), QStringList{"Novel"});
        QCOMPARE(restored.savedSentenceSource("An old book."), "Novel");
        QVERIFY(restored.setSentenceSourceArchived("Novel", false));
        QVERIFY(restored.archivedSentenceSources().isEmpty());
        QVERIFY(restored.saveSentenceSource("Novel"));
        QVERIFY(restored.deleteSentenceSource("Novel"));
        QVERIFY(restored.lastSentenceSource().isEmpty());
        QVERIFY(restored.sentenceSources().isEmpty());
        QVERIFY(restored.savedSentenceSource("An old book.").isEmpty());
        QCOMPARE(restored.notebookSize(), 2);
        QCOMPARE(restored.activityCounts(), stats);
        QVERIFY(reopened.saveSentence("another", "", "Other", "An old book.", {}, ""));
        QCOMPARE(reopened.savedSentenceSource("An old book."), "Book");
    }

    void sourceMenuKeepsSelection()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        backend.setAnimationsEnabled(false);
        for (int i = 0; i < 26; ++i) {
            const auto name = QString("Title %1").arg(i, 2, 10, QChar('0'));
            QVERIFY(backend.saveSentenceSource(name));
            if (i >= 22)
                QVERIFY(backend.setSentenceSourceArchived(name, true));
        }
        Theme theme(dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import QtQuick.Controls
            import QtQuick.Controls.Material
            ApplicationWindow {
                visible: true
                width: 440
                height: 480
                property bool dark: true
                Material.theme: dark ? Material.Dark : Material.Light
                Material.accent: theme.accent
                SourceDropdown {
                    objectName: "picker"
                    x: 260; y: 390; width: 150; height: 42
                    menuWidth: 252
                    font.pixelSize: 13
                    deleteColor: Material.color(Material.Red)
                    markSelection: true
                    onDeleteRequested: name => backend.deleteSentenceSource(name)
                    Component.onCompleted: { refresh(); currentIndex = 0 }
                }
            }
        )", QUrl("qrc:/ArchiveTest.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        auto *picker = root->findChild<QQuickItem *>("picker");
        QVERIFY(window && picker);
        auto *popup = picker->property("popup").value<QObject *>();
        auto *menu = picker->findChild<QObject *>("sourceContextMenu");
        QVERIFY(popup && menu);
        const auto find = [&](const QString &name) -> QQuickItem * {
            QList<QQuickItem *> items{window->contentItem()};
            while (!items.isEmpty()) {
                auto *item = items.takeLast();
                if (item->objectName() == name && item->isVisible())
                    return item;
                items.append(item->childItems());
            }
            return nullptr;
        };
        const auto click = [&](QQuickItem *item) {
            QTest::mouseClick(window, Qt::LeftButton, {}, item->mapToScene(item->boundingRect().center()).toPoint());
        };
        QTRY_VERIFY(window->isExposed());
        click(picker);
        QTRY_VERIFY(popup->property("opened").toBool());
        QVERIFY(popup->property("height").toReal() <= picker->y());
        QCOMPARE(picker->property("count").toInt(), 24);
        QTRY_VERIFY(find("sourceActions-Title 01"));
        click(find("sourceActions-Title 01"));
        QTRY_VERIFY(menu->property("opened").toBool());
        QCOMPARE(picker->property("currentText").toString(), "Title 00");
        QVERIFY(popup->property("opened").toBool());
        QObject *previousBackground = nullptr;
        for (const auto &name : {"editSourceAction", "archiveSourceAction", "deleteSourceAction"}) {
            auto *action = find(name);
            QVERIFY(action);
            auto *background = action->property("background").value<QObject *>();
            QVERIFY(background);
            QTest::mouseMove(window, action->mapToScene(action->boundingRect().center()).toPoint());
            QTRY_COMPARE(background->property("color"), picker->property("optionHoverColor"));
            if (previousBackground)
                QTRY_COMPARE(previousBackground->property("color").value<QColor>().alpha(), 0);
            previousBackground = background;
        }
        QVERIFY(QMetaObject::invokeMethod(menu, "close"));
        QTRY_VERIFY(!menu->property("visible").toBool());
        QTRY_VERIFY(find("sourceActions-Title 00"));
        click(find("sourceActions-Title 00"));
        QTRY_VERIFY(menu->property("opened").toBool());
        QVERIFY(popup->property("opened").toBool());
        QCOMPARE(picker->property("currentText").toString(), "Title 00");
        QTRY_VERIFY(find("archiveSourceAction"));
        click(find("archiveSourceAction"));
        QTRY_COMPARE(backend.archivedSentenceSources().size(), 5);
        QTRY_VERIFY(!menu->property("visible").toBool());
        QCOMPARE(picker->property("currentText").toString(), "-");
        QVERIFY(popup->property("opened").toBool());
        auto *list = find("sourceOptionsList");
        QVERIFY(list);
        QVERIFY(QMetaObject::invokeMethod(list, "positionViewAtEnd"));
        QTRY_VERIFY(find("archivedSourcesToggle"));
        click(find("archivedSourcesToggle"));
        QTRY_VERIFY(picker->property("expanded").toBool());
        QVERIFY(QMetaObject::invokeMethod(list, "positionViewAtEnd"));
        QTRY_VERIFY(find("sourceActions-Title 00"));
        const auto darkInk = picker->property("ink").value<QColor>();
        window->setProperty("dark", false);
        QTRY_VERIFY(picker->property("ink").value<QColor>() != darkInk);
        window->setProperty("dark", true);
        QTRY_COMPARE(picker->property("ink").value<QColor>(), darkInk);
        for (const auto &color : {"#EBBCBA", "#E5C890", "#A7C080", "#81C8BE", "#81A1C1", "#C4A7E7", "#EF9F76", ""}) {
            theme.setAccentOverride(color);
            QCoreApplication::processEvents();
            QVERIFY(popup->property("opened").toBool());
        }
        click(find("sourceActions-Title 00"));
        QTRY_VERIFY(menu->property("opened").toBool());
        QTRY_VERIFY(find("archiveSourceAction"));
        QTRY_COMPARE(find("archiveSourceAction")->property("text").toString(), "Restore");
        click(find("archiveSourceAction"));
        QTRY_COMPARE(backend.archivedSentenceSources().size(), 4);
        QTRY_VERIFY(!menu->property("visible").toBool());
        QCOMPARE(picker->property("currentText").toString(), "-");
        QVERIFY(QMetaObject::invokeMethod(list, "positionViewAtBeginning"));
        QTRY_VERIFY(find("sourceActions-Title 00"));
        click(find("sourceActions-Title 00"));
        QTRY_VERIFY(menu->property("opened").toBool());
        QTRY_VERIFY(find("deleteSourceAction"));
        click(find("deleteSourceAction"));
        auto *confirm = picker->findChild<QObject *>("deleteSourceDialog");
        QVERIFY(confirm);
        QTRY_VERIFY(confirm->property("opened").toBool());
        QVERIFY(backend.sentenceSources().contains("Title 00"));
        QVERIFY(QMetaObject::invokeMethod(confirm, "reject"));
        QTRY_VERIFY(!confirm->property("visible").toBool());
        QVERIFY(backend.sentenceSources().contains("Title 00"));
        QVERIFY(QMetaObject::invokeMethod(confirm, "open"));
        QTRY_VERIFY(confirm->property("opened").toBool());
        QVERIFY(QMetaObject::invokeMethod(confirm, "accept"));
        QVERIFY(!backend.sentenceSources().contains("Title 00"));
    }

    void renameSourceUpdatesEveryCopyAndDefault()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        QVERIFY(backend.saveSentenceSource("Other"));
        QVERIFY(backend.saveSentenceSource("Game"));
        QVERIFY(backend.saveSentence("one", "noun", "First", "Sample.", "cambridge", "Game"));
        QVERIFY(backend.saveSentence("two", "noun", "Second", "Sample.", {}, "Game"));
        QVERIFY(backend.saveSentence("two", "noun", "Second", "Different.", {}, "Game"));
        QVERIFY(!backend.renameSentenceSource("Game", "Other"));
        QVERIFY(!backend.renameSentenceSource("Game", "-"));
        QVERIFY(!backend.renameSentenceSource("Unknown", "New"));
        QVERIFY(backend.renameSentenceSource("Game", " Game 2 "));
        Backend reopened(dir.path());
        QCOMPARE(reopened.lastSentenceSource(), "Game 2");
        QCOMPARE(reopened.sentenceSources(), QStringList({"Game 2", "Other"}));
        QCOMPARE(reopened.savedSentenceSource("Sample."), "Game 2");
        QCOMPARE(reopened.savedSentenceSource("Different."), "Game 2");
        QCOMPARE(reopened.notebook().last().toMap().value("source").toString(), "cambridge");
        QVERIFY(reopened.renameSentenceSource("Other", "Book"));
        QCOMPARE(reopened.lastSentenceSource(), "Game 2");
    }

    void matchingSentencesShareSourcesAcrossWordsAndMeanings()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Backend other(dir.path());
        const QString text = "We go over the reports.";
        QVERIFY(backend.saveSentence("go", "verb", "Move", text, "cambridge"));
        QVERIFY(backend.saveSentence("go", "verb", "Continue", text));
        QVERIFY(backend.saveSentence("report", "noun", "Record", "  " + text, {}, "Book"));
        QCOMPARE(other.lastSentenceSource(), "Book");
        QVERIFY(other.saveSentence("over", "adverb", "Again", text));
        QVERIFY(other.saveSentence("over", "adverb", "Again", text + " More.", {}, "Journal"));
        QCOMPARE(other.savedSentenceSource(text), "Book");
        QCOMPARE(other.lastSentenceSource(), "Journal");
        const auto verify = [&](const Backend &reader, const QString &name) {
            int copies = 0;
            for (const auto &entry : reader.notebook()) {
                for (const auto &value : entry.toMap().value("senses").toList()) {
                    const auto sense = value.toMap();
                    if (sense.value("sentences").toStringList().contains(text)) {
                        ++copies;
                        QCOMPARE(sense.value("sentenceSources").toMap().value(text).toString(), name);
                    }
                }
            }
            QCOMPARE(copies, 4);
            QCOMPARE(reader.savedSentenceSource(text + " More."), "Journal");
        };
        verify(other, "Book");
        const auto before = QJsonDocument::fromVariant(other.notebook());
        QVERIFY(backend.reviseSentence("go", "verb", "Move", text, text, "Game"));
        verify(backend, "Game");
        Backend reopened(dir.path());
        QCOMPARE(reopened.lastSentenceSource(), "Game");
        QVERIFY(!reopened.reviseSentence("go", "verb", "Move", "Missing.", text, "Wrong"));
        QCOMPARE(reopened.lastSentenceSource(), "Game");
        QVERIFY(reopened.reviseSentence("report", "noun", "Record", text, text, QString("")));
        verify(reopened, "");
        QCOMPARE(reopened.lastSentenceSource(), "");
        QVERIFY(reopened.saveSentence("go", "verb", "Move", text, "cambridge", "Book"));
        verify(reopened, "Book");
        QCOMPARE(QJsonDocument::fromVariant(reopened.notebook()), before);
    }

    void sentenceSourcesFollowEditsAndStaySeparateFromDictionaries()
    {
        QTemporaryDir dir;
        {
            Backend backend(dir.path());
            QVERIFY(backend.saveSentence("test", "noun", "Trial", "First.", "cambridge", " Book "));
            QVERIFY(backend.saveSentence("test", "noun", "Trial", "Second.", {}, "Journal"));
            QVERIFY(backend.reviseSentence("test", "noun", "Trial", "First.", "Edited."));
        }
        Backend reopened(dir.path());
        QCOMPARE(reopened.sentenceSources(), QStringList({"Book", "Journal"}));
        const auto entry = reopened.notebook().first().toMap();
        QCOMPARE(entry.value("source").toString(), "cambridge");
        const auto sense = entry.value("senses").toList().first().toMap();
        const auto sources = sense.value("sentenceSources").toMap();
        QCOMPARE(sources.value("Edited.").toString(), "Book");
        QVERIFY(!sources.contains("First."));
        QVERIFY(reopened.reviseSentence("test", "noun", "Trial", "Edited.", "Edited.", QString("")));
        QCOMPARE(reopened.sentenceSources(), QStringList{"Journal"});
        QVERIFY(reopened.deleteSentence("test", "noun", "Trial", "Second."));
        QVERIFY(reopened.sentenceSources().isEmpty());
    }

    void revisedSentenceKeepsItsPositionAndDictionary()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        const QString definition = "Inactive but able to become active.";
        QVERIFY(backend.saveSentence("dormant", "adjective", definition,
                                     "It was dormant.", "cambridge"));
        QVERIFY(backend.saveSentence("dormant", "adjective", definition, "It stayed dormant."));
        const auto created = backend.notebook().first().toMap().value("created");

        Backend second(dir.path());
        QVERIFY(second.reviseSentence("Dormant", "adjective", definition,
                                       "It was dormant.", "  The volcano was dormant.  "));
        QVERIFY(!backend.reviseSentence("dormant", "adjective", definition,
                                        "It was dormant.", "A stale edit."));
        QVERIFY(!backend.reviseSentence("dormant", "adjective", definition,
                                        "It stayed dormant.", "The volcano was dormant."));

        Backend reopened(dir.path());
        const auto entry = reopened.notebook().first().toMap();
        const auto sense = entry.value("senses").toList().first().toMap();
        QCOMPARE(entry.value("created"), created);
        QCOMPARE(sense.value("sentences").toStringList(),
                 QStringList({"The volcano was dormant.", "It stayed dormant."}));
        reopened.search("  DORMANT ");
        QCOMPARE(reopened.source(), QString("cambridge"));
        reopened.search("dormant", "wiktionary");
        QCOMPARE(reopened.source(), QString("wiktionary"));
    }

    void deletingLastSentenceRemovesOnlyItsMeaning()
    {
        QTemporaryDir dir;
        Backend first(dir.path());
        QVERIFY(first.saveSentence("bank", "noun", "A river edge", "We sat on the bank.", "cambridge"));
        Backend second(dir.path());
        QVERIFY(first.saveSentence("bank", "noun", "A river edge", "The bank was muddy."));
        QVERIFY(second.deleteSentence("Bank", "noun", "A river edge", "We sat on the bank."));
        auto entry = second.notebook().first().toMap();
        auto sense = entry.value("senses").toList().first().toMap();
        QCOMPARE(sense.value("sentences").toStringList(), QStringList({"The bank was muddy."}));
        QVERIFY(!first.reviseSentence("bank", "noun", "A river edge", "The bank was muddy.", " "));
        QVERIFY(first.saveSentence("bank", "noun", "A financial institution", "She went to the bank."));
        QVERIFY(second.deleteSentence("bank", "noun", "A river edge", "The bank was muddy."));

        Backend reopened(dir.path());
        QCOMPARE(reopened.notebook().size(), 1);
        entry = reopened.notebook().first().toMap();
        QCOMPARE(entry.value("source").toString(), QString("cambridge"));
        const auto senses = entry.value("senses").toList();
        QCOMPARE(senses.size(), 1);
        QCOMPARE(senses.first().toMap().value("definition").toString(), QString("A financial institution"));
        QVERIFY(reopened.deleteSentence("bank", "noun", "A financial institution", "She went to the bank."));
        QVERIFY(reopened.notebook().isEmpty());

        QTemporaryDir oldProfile;
        QFile legacy(oldProfile.filePath("notebook.json"));
        QVERIFY(legacy.open(QIODevice::WriteOnly | QIODevice::Truncate));
        QVERIFY(legacy.write(R"([{"word":"bank","senses":[{"definition":"A river edge","partOfSpeech":"noun","sentences":[]}]}])") > 0);
        legacy.close();
        Backend oldData(oldProfile.path());
        QVERIFY(oldData.notebook().isEmpty());
    }

    void definitionClarityPersistsAndGuidesOnlyNewRequests()
    {
        QTemporaryDir dir;
        QTcpServer server;
        QVERIFY(server.listen(QHostAddress::LocalHost));
        const QString endpoint = QStringLiteral("http://127.0.0.1:%1/v1/chat/completions").arg(server.serverPort());
        Backend backend(dir.path());
        QCOMPARE(backend.definitionClarity(), QString("accessible"));
        backend.setDefinitionClarity("invalid");
        QCOMPARE(backend.definitionClarity(), QString("accessible"));
        QVERIFY(backend.saveSentence("brief", "adjective", "Of short duration", "A brief call."));
        const auto original = backend.notebook();
        const QMap<QString, QByteArray> levels{
            {"accessible", "familiar everyday words"}, {"precise", "moderately advanced words"},
            {"simple", "very common, basic words"}
        };
        QSignalSpy finished(&backend, &Backend::definitionRefined);
        for (auto it = levels.cbegin(); it != levels.cend(); ++it) {
            backend.setDefinitionClarity(it.key());
            Backend reopened(dir.path());
            QCOMPARE(reopened.definitionClarity(), it.key());
            QVERIFY(!server.hasPendingConnections());
            backend.refineDefinition(1, "brief", "adjective", "Of short duration", "Of short duration",
                                     "wiktionary", endpoint, "fixture", {});
            QTRY_VERIFY(server.hasPendingConnections());
            auto *socket = server.nextPendingConnection();
            QByteArray request;
            QTRY_VERIFY((request += socket->readAll()).contains("Of short duration"));
            QVERIFY(request.contains(it.value()));
            QVERIFY(!request.contains("A brief call."));
            const QJsonObject message{{"content", R"({"definition":"Lasting a short time"})"}};
            const auto reply = QJsonDocument(QJsonObject{
                {"choices", QJsonArray{QJsonObject{{"message", message}}}}
            }).toJson(QJsonDocument::Compact);
            socket->write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: "
                          + QByteArray::number(reply.size()) + "\r\n\r\n" + reply);
            socket->disconnectFromHost();
            QTRY_COMPARE(finished.size(), 1);
            QVERIFY(finished.takeFirst().last().toString().isEmpty());
            const auto saved = backend.notebook();
            backend.setDefinitionClarity(it.key() == "simple" ? "precise" : "simple");
            QCOMPARE(backend.notebook(), saved);
            QVERIFY(backend.restoreDefinition("brief", "adjective", "Of short duration"));
            QCOMPARE(QJsonValue::fromVariant(backend.notebook().first().toMap().value("senses")),
                     QJsonValue::fromVariant(original.first().toMap().value("senses")));
        }
    }

    void writingRefinementSendsOnlyDraftAndHeadwords()
    {
        QTemporaryDir dir;
        QTcpServer server;
        QVERIFY(server.listen(QHostAddress::LocalHost));
        const QString endpoint = QStringLiteral("http://127.0.0.1:%1/v1/chat/completions").arg(server.serverPort());
        const QString draft = "It were cold.\n\nWe stayed inside.";
        const QString refined = "It was gelid.\n\nWe stayed inside.";
        const QString notes = "Changed ‘were’ to ‘was’ to agree with ‘it’.";
        Backend backend(dir.path());
        QVERIFY(backend.saveSentence("gelid", "adjective", "Very cold", "A private saved sentence."));
        backend.saveWritingDraft(draft);
        backend.saveWritingProvider(endpoint, "fixture-model");

        Backend reopened(dir.path());
        QCOMPARE(reopened.writingDraft(), draft);
        QCOMPARE(reopened.writingProvider().value("endpoint").toString(), endpoint);
        QCOMPARE(reopened.writingProvider().value("model").toString(), QString("fixture-model"));

        QSignalSpy finished(&backend, &Backend::writingRefined);
        backend.refineWriting(draft, endpoint, "fixture-model", "test-key",
                              {{"topic", "Should schools close on snow days?"}, {"question", "What is your argument?"}});
        QVERIFY(backend.refiningWriting());

        QTRY_VERIFY(server.hasPendingConnections());
        auto *socket = server.nextPendingConnection();
        QByteArray request;
        const auto readRequest = [&] {
            request += socket->readAll();
            const auto separator = request.indexOf("\r\n\r\n");
            return separator >= 0 && QJsonDocument::fromJson(request.mid(separator + 4)).isObject();
        };
        QTRY_VERIFY(readRequest());
        QVERIFY(request.startsWith("POST /v1/chat/completions "));
        QVERIFY(request.toLower().contains("authorization: bearer test-key"));
        QVERIFY(!request.contains("A private saved sentence."));

        const auto body = QJsonDocument::fromJson(request.mid(request.indexOf("\r\n\r\n") + 4)).object();
        QCOMPARE(body.value("model").toString(), QString("fixture-model"));
        const auto userMessage = body.value("messages").toArray().at(1).toObject();
        const auto input = QJsonDocument::fromJson(userMessage.value("content").toString().toUtf8()).object();
        QCOMPARE(input.value("draft").toString(), draft);
        QCOMPARE(input.value("wordbook").toArray(), QJsonArray{"gelid"});
        QCOMPARE(input.value("exercise").toObject().value("question").toString(), QString("What is your argument?"));

        const auto refinement = QJsonDocument(QJsonObject{{"revision", refined}, {"notes", notes}});
        const QString content = QString::fromUtf8(refinement.toJson(QJsonDocument::Compact));
        const QByteArray response = QJsonDocument(QJsonObject{
            {"choices", QJsonArray{QJsonObject{{"message", QJsonObject{{"content", content}}}}}}
        }).toJson(QJsonDocument::Compact);
        socket->write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: "
                      + QByteArray::number(response.size()) + "\r\n\r\n" + response);
        QTRY_COMPARE(finished.size(), 1);
        QCOMPARE(finished.first(), QVariantList({draft, refined, notes, QString{}}));
        QVERIFY(!backend.refiningWriting());
        QCOMPARE(backend.writingDraft(), draft);
    }

    void practiceUnlocksAndReordersAtFiveAndTwentyWords()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import QtQuick.Controls
            ApplicationWindow {
                width: 320
                height: 400
                property color surfaceColor: "black"
                property color textPrimary: "white"
                property color textSecondary: "gray"
                property int searchRadius: 8
                property string selected: ""
                PracticeMenu {
                    width: parent.width
                    objectName: "practiceMenu"
                    onChosen: section => selected = section
                }
            }
        )", QUrl("qrc:/MenuTest.qml"));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        window->show();
        QVERIFY(QTest::qWaitForWindowExposed(window));
        auto *lock = window->findChild<QQuickItem *>("meaningMatchLock");
        auto *count = window->findChild<QQuickItem *>("matchProgress");
        QVERIFY(lock && count && !lock->isVisible());
        auto *sentence = window->findChild<QQuickItem *>("sentenceWritingLock");
        auto *progress = window->findChild<QQuickItem *>("sentenceProgress");
        QVERIFY(sentence && progress && sentence->isVisible());
        auto *sentenceBadge = window->findChild<QQuickItem *>("sentenceNewBadge");
        auto *matchBadge = window->findChild<QQuickItem *>("matchNewBadge");
        QVERIFY(sentenceBadge && matchBadge);
        QVERIFY(!sentenceBadge->isVisible() && !matchBadge->isVisible());
        QCOMPARE(sentence->y(), 0);
        auto *menu = window->findChild<QQuickItem *>("practiceMenu");
        QVERIFY(menu);
        menu->setProperty("previewCount", 5);
        QVERIFY(sentenceBadge->isVisible() && lock->isVisible());
        QCOMPARE(count->property("text").toString(), QString("0/15"));
        menu->setProperty("previewCount", 15);
        QVERIFY(lock->isVisible() && !matchBadge->isVisible());
        QCOMPARE(count->property("text").toString(), QString("10/15"));
        menu->setProperty("previewCount", 20);
        QVERIFY(matchBadge->isVisible() && sentenceBadge->isVisible());
        QTest::qWait(50);
        QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(30, 25));
        QVERIFY(window->property("selected").toString().isEmpty());
        QVERIFY(backend.openedPracticeExercises().isEmpty());
        QVERIFY(backend.notebook().isEmpty());
        menu->setProperty("previewCount", -1);
        QVERIFY(sentence->isVisible() && !lock->isVisible());
        QCOMPARE(progress->property("text").toString(), QString("0/5"));
        for (int i = 0; i < 4; ++i)
            QVERIFY(backend.saveSentence(QString("word%1").arg(i), "noun", "Meaning", "Example."));
        QVERIFY(backend.saveSentence("word0", "verb", "Another meaning", "Second example."));
        QCOMPARE(progress->property("text").toString(), QString("4/5"));
        QVERIFY(!lock->isVisible());
        QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(30, 25));
        QVERIFY(window->property("selected").toString().isEmpty());
        QVERIFY(backend.saveSentence("word4", "noun", "Meaning", "Example."));
        QVERIFY(!sentence->isVisible());
        QVERIFY(sentenceBadge->isVisible() && !matchBadge->isVisible());
        QCOMPARE(sentenceBadge->property("color").value<QColor>(), QColor(theme.accent()));
        backend.setSeenPracticeGoal(5);
        QVERIFY(sentenceBadge->isVisible());
        QVERIFY(backend.openedPracticeExercises().isEmpty());
        QVERIFY(lock->isVisible());
        QCOMPARE(count->property("text").toString(), QString("0/15"));
        QTRY_COMPARE(lock->y(), 0);
        QTRY_VERIFY(sentenceBadge->mapToScene(QPointF()).y() > lock->height());
        QTest::mouseClick(window, Qt::LeftButton, {},
                          sentenceBadge->mapToScene(sentenceBadge->boundingRect().center()).toPoint());
        QCOMPARE(window->property("selected").toString(), QString("sentence"));
        QVERIFY(!sentenceBadge->isVisible());
        QCOMPARE(backend.openedPracticeExercises(), QStringList{"sentence"});
        for (int i = 5; i < 19; ++i)
            QVERIFY(backend.saveSentence(QString("word%1").arg(i), "noun", "Meaning", "Example."));
        QCOMPARE(count->property("text").toString(), QString("14/15"));
        QTest::mouseClick(window, Qt::LeftButton, {}, lock->mapToScene(lock->boundingRect().center()).toPoint());
        QCOMPARE(window->property("selected").toString(), QString("sentence"));
        QVERIFY(backend.saveSentence("last", "noun", "Final word", "Last example."));
        QTRY_VERIFY(!lock->isVisible());
        QVERIFY(matchBadge->isVisible() && !sentenceBadge->isVisible());
        QCOMPARE(matchBadge->property("color").value<QColor>(), QColor(theme.accent()));
        QCOMPARE(backend.seenPracticeGoal(), 5);
        backend.setSeenPracticeGoal(20);
        QVERIFY(matchBadge->isVisible());
        QTest::qWait(50);
        QTest::mouseClick(window, Qt::LeftButton, {}, QPoint(30, 25));
        QCOMPARE(window->property("selected").toString(), QString("match"));
        QVERIFY(!matchBadge->isVisible());
        Backend reopened(dir.path());
        QCOMPARE(reopened.seenPracticeGoal(), 20);
        QCOMPARE(reopened.openedPracticeExercises(), (QStringList{"sentence", "match"}));
        QVERIFY(backend.deleteNotebookWord("last"));
        QVERIFY(lock->isVisible());
        QCOMPARE(count->property("text").toString(), QString("14/15"));
    }

    void meaningMatchUsesSavedSensesAndReviewsMistakes()
    {
        QTemporaryDir dir;
        Backend backend(dir.path());
        Theme theme(dir.path());
        QVERIFY(backend.saveSentence("bank", "noun", "River edge", "By the water."));
        QVERIFY(backend.saveSentence("bank", "verb", "Tilt sideways", "The plane banked."));
        QVERIFY(backend.saveSentence("bank", "noun", "Financial institution", "Deposit money."));
        QVERIFY(backend.saveSentence("oak", "noun", "A tree", "An oak."));
        QVERIFY(backend.saveSentence("run", "verb", "Move fast", "I run."));
        QQmlEngine engine;
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.rootContext()->setContextProperty("theme", &theme);
        QQmlComponent component(&engine);
        component.setData(R"(
            import QtQuick
            import QtQuick.Controls
            ApplicationWindow {
                width: 400
                height: 540
                property color surfaceColor: "black"
                property color textSecondary: "gray"
                property int searchRadius: 8
                MeaningMatch { objectName: "game"; width: parent.width }
            }
        )", QUrl::fromLocalFile(QFINDTESTDATA("../src/Practice.qml")));
        QScopedPointer<QObject> root(component.create());
        QVERIFY2(root, qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(root.data());
        auto *game = root->findChild<QQuickItem *>("game");
        QVERIFY(game);
        window->show();
        QVERIFY(QTest::qWaitForWindowExposed(window));
        const auto question = [&] { return game->property("question").value<QJSValue>(); };
        QVERIFY(game->property("question").isNull());
        QVERIFY(backend.saveSentence("lamp", "noun", "Light source", "A lamp."));
        QVERIFY(backend.saveSentence("lamp", "noun", "Light source", "Another lamp."));
        const auto q = question();
        QCOMPARE(q.property("cards").property("length").toInt(), 3);
        const int correct = q.property("correct").toInt();
        const int wrong = (correct + 1) % 3;
        const auto card = [&](int index) -> QQuickItem * {
            for (auto *item : game->childItems())
                if (item->property("index").toInt() == index && item->property("revealed").isValid())
                    return item;
            return nullptr;
        };
        QTRY_VERIFY(card(2) && card(2)->y() > card(1)->y());
        const auto click = [&](int index, int x) {
            QTest::mouseClick(window, Qt::LeftButton, {}, card(index)->mapToScene(QPointF(x, 21)).toPoint());
        };
        for (int i = 0; i < 3; ++i) {
            auto *pos = card(i)->findChild<QQuickItem *>("choicePartOfSpeech");
            QVERIFY(pos && pos->isVisible() && pos->width() > 0);
            QCOMPARE(pos->property("text").toString(), QString("noun"));
            QVERIFY(!card(i)->findChild<QQuickItem *>("matchDefinition")->isVisible());
        }
        QQuickItem *bulb = nullptr;
        for (auto *item : card(correct)->childItems())
            if (item->property("glyph").toString() == "lightbulb")
                bulb = item;
        QVERIFY(bulb);
        for (int percent : {80, 140, 100}) {
            backend.setFontSizePercent(percent);
            QTRY_COMPARE(bulb->y() + bulb->height() / 2, card(correct)->height() / 2);
        }
        QTest::qWait(50);
        click(correct, 40);
        QCOMPARE(game->property("selected").toInt(), correct);
        click(wrong, 376);
        click(wrong, 376);
        QCOMPARE(game->property("hints").toInt(), 1);
        QCOMPARE(game->property("selected").toInt(), correct);
        QTest::qWait(160);
        click(wrong, 40);
        QVERIFY(!game->property("submitted").toBool());
        click(wrong, 40);
        QVERIFY(game->property("submitted").toBool());
        const auto verifyMeanings = [&] {
            const QMap<QString, QString> definitions = {
                {"By the water.", "River edge"}, {"Deposit money.", "Financial institution"},
                {"An oak.", "A tree"}, {"A lamp.", "Light source"}, {"Another lamp.", "Light source"}
            };
            const auto current = question();
            for (int i = 0; i < 3; ++i) {
                const auto labels = card(i)->findChildren<QQuickItem *>("matchDefinition");
                QVERIFY(labels.size() == 1 && labels.first()->isVisible());
                const auto meaning = labels.first()->property("text").toString();
                const auto sentence = current.property("cards").property(i).property("sentence").toString();
                QCOMPARE(meaning, definitions.value(sentence));
                if (i == current.property("correct").toInt())
                    QCOMPARE(meaning, current.property("target").property("sense").property("definition").toString());
                if (card(i)->property("revealed").toBool())
                    QCOMPARE(card(i)->findChild<QQuickItem *>("matchHint")->property("text").toString(), sentence);
            }
        };
        verifyMeanings();
        QTest::qWait(100);
        click(correct, 376);
        QCOMPARE(game->property("hints").toInt(), 2);
        QTest::qWait(900);
        QVERIFY(game->property("submitted").toBool());
        auto *next = game->findChild<QQuickItem *>("nextMeaning");
        QVERIFY(next && next->isVisible());
        QVERIFY(next->mapToScene(next->boundingRect().bottomRight()).y() <= window->height());
        QTest::mouseClick(window, Qt::LeftButton, {}, next->mapToScene(next->boundingRect().center()).toPoint());
        QTRY_VERIFY(card(2) && card(2)->y() > card(1)->y());
        QCOMPARE(game->property("selected").toInt(), -1);
        QCOMPARE(card(correct)->property("revealed").toInt(), 0);
        click(question().property("correct").toInt(), 40);
        QTest::keyClick(window, Qt::Key_Return);
        QTest::qWait(900);
        QVERIFY(game->property("solved").toBool());
        QVERIFY(next->isVisible());
        verifyMeanings();
        QVERIFY(next->mapToScene(next->boundingRect().bottomRight()).y() <= window->height());
        QTest::mouseClick(window, Qt::LeftButton, {}, next->mapToScene(next->boundingRect().center()).toPoint());
        QCOMPARE(game->property("selected").toInt(), -1);
        QCOMPARE(game->property("hints").toInt(), 2);
    }

    void sentencePracticeKeepsAttemptsSeparateAndRetriesInvalidFeedback()
    {
        QTemporaryDir dir;
        QTcpServer server;
        QVERIFY(server.listen(QHostAddress::LocalHost));
        const QString endpoint = QStringLiteral("http://127.0.0.1:%1/v1/chat/completions").arg(server.serverPort());
        const auto respond = [](QTcpSocket *socket, const QJsonObject &result) {
            const QString content = QString::fromUtf8(QJsonDocument(result).toJson(QJsonDocument::Compact));
            const QByteArray response = QJsonDocument(QJsonObject{
                {"choices", QJsonArray{QJsonObject{{"message", QJsonObject{{"content", content}}}}}}
            }).toJson(QJsonDocument::Compact);
            socket->write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: "
                          + QByteArray::number(response.size()) + "\r\n\r\n" + response);
            socket->disconnectFromHost();
        };

        Backend backend(dir.path());
        const QString word = "call off";
        const QString draft = "She called the trip off yesterday.";
        QVERIFY(backend.saveSentence(word, "verb", "Cancel", "Private sentence."));
        QVERIFY(backend.saveSentence("gelid", "adjective", "Cold", "Private note."));
        const auto before = backend.notebook();
        backend.savePracticeDraft(word, draft, false, false);
        QCOMPARE(backend.nextPracticeWord({}), word);
        QCOMPARE(backend.nextPracticeWord({word}), QString("gelid"));
        QSignalSpy checked(&backend, &Backend::practiceChecked);
        const QJsonObject feedback{{"verdict", "natural"}, {"usage", "Natural separable phrasal verb."},
            {"edits", QJsonArray{}}, {"challenge", "What about a search?"}};
        const auto check = [&](const QJsonObject &reply, bool challenge, bool accepted = true) {
            backend.checkPracticeSentence(word, endpoint, "fixture", {});
            QTRY_VERIFY(server.hasPendingConnections());
            auto *socket = server.nextPendingConnection();
            QByteArray request;
            QTRY_VERIFY((request += socket->readAll()).contains("call off"));
            QVERIFY(!request.contains("Private sentence."));
            QVERIFY(!request.contains("gelid"));
            QCOMPARE(request.contains("What about a search?"), challenge);
            respond(socket, reply);
            QTRY_COMPARE(checked.size(), 1);
            QCOMPARE(checked.takeFirst().last().toString().isEmpty(), accepted);
        };
        check({}, false, false);
        auto uncertain = feedback;
        uncertain.insert("verdict", "unsure");
        uncertain.insert("suggestion", "Who was travelling?");
        check(uncertain, false, false);
        QCOMPARE(backend.sentencePractice(word).value("draft").toString(), draft);
        QVERIFY(backend.sentencePractice(word).value("history").toList().isEmpty());
        auto withEdits = feedback;
        const QString suggestion = "If the trip was cancelled yesterday, move ‘yesterday’ to the start.";
        withEdits.insert("suggestion", suggestion);
        withEdits.insert("edits", QJsonArray{
            QJsonObject{{"original", "the trip"}, {"replacement", "her trip"}, {"why", "Clarify whose trip."}, {"kind", "optional"}},
            QJsonObject{{"original", "trip"}, {"replacement", "journey"}, {"why", "Overlaps."}},
            QJsonObject{{"original", "e"}, {"replacement", "a"}, {"why", "Ambiguous."}},
            QJsonObject{{"original", "absent"}, {"replacement", "x"}, {"why", "Not in draft."}}});
        check(withEdits, false);
        const auto review = backend.sentencePractice(word).value("history").toList().first().toMap();
        QCOMPARE(review.value("suggestion").toString(), suggestion);
        QCOMPARE(review.value("verdict").toString(), QString("natural"));
        const auto edits = review.value("edits").toList();
        QCOMPARE(edits.first().toMap().value("kind").toString(), QString("optional"));
        QCOMPARE(edits.size(), 1);
        QCOMPARE(edits.first().toMap().value("start").toInt(), draft.indexOf("the trip"));
        backend.checkPracticeSentence(word, endpoint, "fixture", {});
        QVERIFY(!backend.refiningWriting());
        checked.clear();
        backend.savePracticeDraft(word, "She called off the trip.", false, false);
        check(feedback, false);
        backend.savePracticeDraft(word, "The search was called off.", true, true);
        check(feedback, true);
        Backend reopened(dir.path());
        const auto attempts = reopened.sentencePractice(word).value("history").toList();
        QCOMPARE(attempts.size(), 3);
        QCOMPARE(attempts.last().toMap().value("suggestion").toString(), suggestion);
        QCOMPARE(reopened.sentenceUsage().size(), 3);
        reopened.savePracticeDraft("gelid", "A gelid wind blew.", false, false);
        const auto usage = reopened.sentenceUsage();
        QCOMPARE(usage.size(), 4);
        QCOMPARE(usage.first().toMap().value("word").toString(), QString("gelid"));
        QVERIFY(usage.first().toMap().value("draft").toBool());
        QVERIFY(usage.at(2).toMap().value("revised").toBool());
        QCOMPARE(usage.last().toMap().value("sentence").toString(), draft);
        QCOMPARE(attempts.last().toMap().value("sentence").toString(), draft);
        QVERIFY(attempts.at(1).toMap().value("revised").toBool());
        QVERIFY(attempts.first().toMap().value("hinted").toBool());
        QVERIFY(!attempts.first().toMap().value("revised").toBool());
        QCOMPARE(backend.notebook(), before);
        QVERIFY(reopened.writingExercises().isEmpty());
    }

    void writingTutorAdaptsAndKeepsOriginalAndRevisedWriting()
    {
        QTemporaryDir dir;
        QTcpServer server;
        QVERIFY(server.listen(QHostAddress::LocalHost));
        const QString endpoint = QStringLiteral("http://127.0.0.1:%1/v1/chat/completions").arg(server.serverPort());
        const auto respond = [](QTcpSocket *socket, const QJsonObject &result) {
            const QString content = QString::fromUtf8(QJsonDocument(result).toJson(QJsonDocument::Compact));
            const QByteArray response = QJsonDocument(QJsonObject{
                {"choices", QJsonArray{QJsonObject{{"message", QJsonObject{{"content", content}}}}}}
            }).toJson(QJsonDocument::Compact);
            socket->write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: "
                          + QByteArray::number(response.size()) + "\r\n\r\n" + response);
            socket->disconnectFromHost();
        };

        Backend backend(dir.path());
        backend.saveWritingDraft("A separate private free-writing draft.");
        QSignalSpy generated(&backend, &Backend::writingExerciseGenerated);
        backend.generateWritingExercise(endpoint, "fixture-model", {}, "Argumentative", "Advanced", 250);
        QTRY_VERIFY(server.hasPendingConnections());
        auto *socket = server.nextPendingConnection();
        QByteArray request;
        const auto readRequest = [&] {
            request += socket->readAll();
            const auto separator = request.indexOf("\r\n\r\n");
            return separator >= 0 && QJsonDocument::fromJson(request.mid(separator + 4)).isObject();
        };
        QTRY_VERIFY(readRequest());
        QVERIFY(!request.contains("A separate private free-writing draft."));
        QVERIFY(request.contains("recent_topics"));
        QVERIFY(request.contains("Advanced"));

        const QString topic = "Should cities make public transit free?";
        const auto stage = [](const QString &title, const QString &objective, const QString &instruction,
                              const QString &first, const QString &second, int minimum, int maximum) {
            return QJsonObject{{"title", title}, {"objective", objective}, {"instruction", instruction},
                {"questions", QJsonArray{first, second}}, {"min_words", minimum}, {"max_words", maximum}};
        };
        const auto position = stage("Who benefits when the fare disappears?", "State a position on making transit free.",
            "Frame fare removal from the perspective of riders in your city.",
            "Who would benefit from free transit?", "What concern would shape your position?", 80, 120);
        const auto example = stage("The cost of a month of fares", "Test your position against a rider's budget.",
            "Consider how recurring fares affect someone who rides every day.",
            "Who spends a lot on fares?", "How would a monthly budget change without fares?", 130, 170);
        const auto connection = stage("From fare relief to access", "Connect your point about students' costs to access.",
            "Build on your observation that students pay for every trip by explaining what those trips make possible.",
            "What could students reach more easily?", "How would that support your position on free transit?", 150, 230);
        respond(socket, {{"topic", topic}, {"stages", QJsonArray{position}}});
        QTRY_COMPARE(generated.size(), 1);
        QVERIFY(!generated.takeFirst().at(1).toString().isEmpty());
        QVERIFY(backend.writingExercises().isEmpty());

        backend.generateWritingExercise(endpoint, "fixture-model", {}, "Argumentative", "Advanced", 250);
        QTRY_VERIFY(server.hasPendingConnections());
        socket = server.nextPendingConnection();
        request.clear();
        QTRY_VERIFY(readRequest());
        respond(socket, {{"topic", topic}, {"stages", QJsonArray{position, example}}});
        QTRY_COMPARE(generated.size(), 1);
        QCOMPARE(generated.first().at(1).toString(), QString{});

        const auto exercise = [&] { return backend.writingExercises().first().toMap(); };
        const auto stages = [&] { return exercise().value("stages").toList(); };
        const auto firstStage = [&] { return stages().first().toMap(); };
        const auto id = exercise().value("id").toString();
        const auto section = firstStage().value("id").toString();
        QCOMPARE(firstStage().value("objective"), position.value("objective").toVariant());
        QCOMPARE(firstStage().value("questions").toList().size(), 2);
        QCOMPARE(firstStage().value("min_words").toInt(), 80);
        const QString original = "Fares are a big problem. For students, each fare is a big problem.";
        backend.saveExerciseSection(id, section, original);
        const QString title = backend.saveWritingExerciseDraft(id);
        QCOMPARE(title, QString("Exercise: ") + topic);

        QSignalSpy reviewed(&backend, &Backend::writingExerciseReviewed);
        backend.submitWritingExercise(id, endpoint, "fixture-model", {});
        QCOMPARE(reviewed.size(), 1);
        QVERIFY(!reviewed.takeFirst().at(2).toString().isEmpty());

        QSignalSpy evaluated(&backend, &Backend::writingStageEvaluated);
        const auto runEvaluation = [&](const QString &stageId, const QJsonObject &result) {
            backend.evaluateWritingStage(id, stageId, endpoint, "fixture-model", {});
            QTRY_VERIFY(server.hasPendingConnections());
            socket = server.nextPendingConnection();
            request.clear();
            QTRY_VERIFY(readRequest());
            respond(socket, result);
            QTRY_COMPARE(evaluated.size(), 1);
        };
        runEvaluation(section, {{"strength", "Missing plan."}});
        QVERIFY(!evaluated.takeFirst().at(2).toString().isEmpty());
        QCOMPARE(firstStage().value("draft").toString(), original);
        QCOMPARE(stages().size(), 2);

        const auto suggestion = [](const QString &passage, const QString &anchor, const QString &replacement) {
            return QJsonObject{{"original", passage}, {"anchor", anchor}, {"explanation", "More precise"},
                {"category", "Precision"}, {"meaning_change", false},
                {"alternatives", QJsonArray{QJsonObject{{"text", replacement}}}}};
        };
        const QJsonObject feedback{{"strength", "Identifies a group affected by fares."},
            {"reasoning", "Link costs to access."}, {"language", "The precision change is optional."},
            {"suggestions", QJsonArray{
                suggestion("big problem", "big problem", "ambiguous replacement"),
                suggestion("big problem", "each fare is a big problem", "financial burden"),
                suggestion("a big problem", "each fare is a big problem", "an obstacle")}},
            {"remaining", QJsonArray{connection}}};
        auto malformed = feedback;
        malformed.insert("remaining", QJsonArray{QJsonObject{{"title", "Missing guidance"}}});
        runEvaluation(section, malformed);
        QVERIFY(!evaluated.takeFirst().at(2).toString().isEmpty());
        QCOMPARE(stages().last().toMap().value("title"), example.value("title").toVariant());

        runEvaluation(section, feedback);
        QCOMPARE(evaluated.takeFirst().at(2).toString(), QString{});
        QCOMPARE(stages().size(), 2);
        QCOMPARE(stages().last().toMap().value("title"), connection.value("title").toVariant());
        QCOMPARE(stages().last().toMap().value("instruction"), connection.value("instruction").toVariant());
        QCOMPARE(firstStage().value("suggestions").toList().size(), 2);
        auto changed = backend.editWritingSuggestion(id, section, 0, 0, "apply");
        QCOMPARE(changed.value("draft").toString(), QString("Fares are a big problem. For students, each fare is a financial burden."));
        QVERIFY(backend.editWritingSuggestion(id, section, 1, 0, "apply").isEmpty());

        const QString prefix = "Transit matters. ";
        backend.saveExerciseSection(id, section, prefix + changed.value("draft").toString());
        changed = backend.editWritingSuggestion(id, section, 0, -1, "undo");
        QCOMPARE(changed.value("draft").toString(), prefix + original);
        changed = backend.editWritingSuggestion(id, section, 0, 0, "apply");
        const auto revised = changed.value("draft").toString();
        QVERIFY(revised.contains("financial burden"));
        QCOMPARE(changed.value("original").toString(), original);

        const auto next = stages().last().toMap().value("id").toString();
        backend.selectWritingStage(id, next);
        const QString ending = "Lower fares would make it easier to get to class.";
        backend.saveExerciseSection(id, next, ending);
        auto endingFeedback = feedback;
        endingFeedback.insert("remaining", QJsonArray{});
        endingFeedback.insert("suggestions", QJsonArray{});
        runEvaluation(next, endingFeedback);
        QVERIFY(request.contains("completed_objectives"));
        QVERIFY(request.contains("Identifies a group affected by fares."));
        QVERIFY(request.contains("Lower fares would make it easier to get to class."));
        QVERIFY(request.contains("Connect your point about students"));
        QCOMPARE(evaluated.takeFirst().at(2).toString(), QString{});

        backend.submitWritingExercise(id, endpoint, "fixture-model", {});
        QTRY_VERIFY(server.hasPendingConnections());
        socket = server.nextPendingConnection();
        request.clear();
        QTRY_VERIFY(readRequest());
        QVERIFY(!request.contains("A separate private free-writing draft."));
        const auto body = QJsonDocument::fromJson(request.mid(request.indexOf("\r\n\r\n") + 4)).object();
        const auto userMessage = body.value("messages").toArray().at(1).toObject();
        const auto input = QJsonDocument::fromJson(userMessage.value("content").toString().toUtf8()).object();
        QCOMPARE(input.value("original_essay").toString(), original + "\n\n" + ending);
        QCOMPARE(input.value("revised_essay").toString(), revised + "\n\n" + ending);

        const QJsonObject assessment{{"strengths", "Clear position."}, {"argumentation", "Costs support the argument."},
            {"organization", "Direct progression."}, {"language", "Accessible English."},
            {"recurring_issues", "Repetition."}, {"score", ""}};
        respond(socket, {{"original", assessment}, {"revised", assessment}});
        QTRY_COMPARE(reviewed.size(), 1);
        QCOMPARE(reviewed.takeFirst().at(2).toString(), QString{});
        backend.submitWritingExercise(id, endpoint, "fixture-model", {});
        QCOMPARE(reviewed.size(), 1);
        QVERIFY(!backend.refiningWriting());

        Backend reopened(dir.path());
        const auto saved = reopened.writingExercises().first().toMap();
        QCOMPARE(saved.value("title").toString(), title);
        QCOMPARE(saved.value("current").toString(), next);
        const auto review = saved.value("review").toMap();
        QCOMPARE(review.value("originalEssay").toString(), original + "\n\n" + ending);
        QCOMPARE(review.value("revisedEssay").toString(), revised + "\n\n" + ending);
        QCOMPARE(review.value("originalCount").toInt(), 23);
        QVERIFY(!review.value("assisted").toMap().isEmpty());

        QTemporaryDir legacyDir;
        QSettings legacySettings(legacyDir.filePath("writing-notebook.ini"), QSettings::IniFormat);
        legacySettings.setValue("exercises/" + id + "/topic", topic);
        legacySettings.setValue("exercises/" + id + "/tutor", QVariantMap{{"wordLimit", 250},
            {"genre", "Argumentative"}, {"difficulty", "Advanced"}, {"current", section},
            {"stages", QVariantList{QVariantMap{{"id", section}, {"title", "Start writing"}, {"draft", original}}}}});
        legacySettings.sync();

        Backend legacy(legacyDir.path());
        QSignalSpy guided(&legacy, &Backend::writingGuidanceGenerated);
        legacy.generateWritingGuidance(id, section, endpoint, "fixture-model", {});
        QTRY_VERIFY(server.hasPendingConnections());
        socket = server.nextPendingConnection();
        request.clear();
        QTRY_VERIFY(readRequest());
        QVERIFY(request.contains("Should cities make public transit free?"));
        QVERIFY(request.contains("For students, each fare is a big problem."));
        respond(socket, {{"stages", QJsonArray{position, example}}});
        QTRY_COMPARE(guided.size(), 1);
        QCOMPARE(guided.first().at(2).toString(), QString{});
        const auto repaired = legacy.writingExercises().first().toMap();
        const auto repairedStages = repaired.value("stages").toList();
        QCOMPARE(repaired.value("current").toString(), section);
        QCOMPARE(repairedStages.size(), 2);
        QCOMPARE(repairedStages.first().toMap().value("draft").toString(), original);
        QCOMPARE(repairedStages.first().toMap().value("title"), position.value("title").toVariant());
    }

    void writingTutorPreservesLegacyDrafts()
    {
        QTemporaryDir dir;
        const QString id = "5ae55484-3321-40dc-b42d-15404fb50e69";
        const QString group = "exercises/" + id;
        QSettings settings(dir.filePath("writing-notebook.ini"), QSettings::IniFormat);
        settings.setValue(group + "/topic", "An older exercise");
        settings.setValue(group + "/title", "My saved exercise");
        settings.setValue(group + "/drafts/introduction", "My opening.");
        settings.setValue(group + "/drafts/counterargument", "A different view.");
        settings.setValue(group + "/review", QVariantMap{{"overview", "An older review."}});
        settings.sync();

        Backend backend(dir.path());
        const auto exercise = backend.writingExercises().first().toMap();
        const auto stages = exercise.value("stages").toList();
        QCOMPARE(exercise.value("title").toString(), QString("My saved exercise"));
        QCOMPARE(exercise.value("review").toMap().value("overview").toString(), QString("An older review."));
        QCOMPARE(stages.size(), 2);
        QCOMPARE(stages.first().toMap().value("draft").toString(), QString("My opening."));
        QCOMPARE(stages.last().toMap().value("draft").toString(), QString("A different view."));
    }

    void automaticWordFormsOnlyQueueUncachedHeadwords()
    {
        QTemporaryDir dir;
        QSettings links(dir.filePath("notebook-links.ini"), QSettings::IniFormat);
        links.setValue("forms/coagulate", QStringList{"coagulating"});
        links.sync();

        QTcpServer proxy;
        QVERIFY(proxy.listen(QHostAddress::LocalHost));
        Backend backend(dir.path());
        auto *network = backend.findChild<QNetworkAccessManager *>();
        QVERIFY(network);
        network->setProxy(QNetworkProxy(QNetworkProxy::HttpProxy, "127.0.0.1", proxy.serverPort()));
        QSignalSpy scanning(&backend, &Backend::scanningWordFormsChanged);
        backend.enableAutomaticWordForms();
        QVERIFY(backend.saveSentence("coagulate", "verb", "To thicken", "The liquid was coagulating."));
        QCOMPARE(scanning.size(), 0);
        QCOMPARE(backend.savedWordForms("coagulate"), QStringList{"coagulating"});

        QVERIFY(backend.saveSentence("stir", "verb", "To mix", "She stirred it."));
        QCOMPARE(scanning.size(), 1);
        QCOMPARE(network->findChildren<QNetworkReply *>().size(), 1);
        QVERIFY(backend.saveSentence("stir", "verb", "To mix", "He stirred it."));
        QCOMPARE(network->findChildren<QNetworkReply *>().size(), 1);
        QVERIFY(backend.saveSentence("whisk", "verb", "To beat", "He whisked the eggs."));
        network->findChild<QNetworkReply *>()->abort();
        QTRY_VERIFY(network->findChild<QNetworkReply *>()
                    && network->findChild<QNetworkReply *>()->url().path().endsWith("/whisk"));
        network->findChild<QNetworkReply *>()->abort();
        QTRY_COMPARE(scanning.size(), 2);
    }

    void suggestionsReplaceAnInFlightRequest()
    {
        QTcpServer proxy;
        QVERIFY(proxy.listen(QHostAddress::LocalHost));
        QTemporaryDir dir;
        Backend backend(dir.path());
        auto *network = backend.findChild<QNetworkAccessManager *>();
        QVERIFY(network);
        network->setProxy(QNetworkProxy(QNetworkProxy::HttpProxy, "127.0.0.1", proxy.serverPort()));

        backend.updateSuggestions("ap");
        QTRY_VERIFY(proxy.hasPendingConnections());
        auto *firstReply = network->findChild<QNetworkReply *>();
        QVERIFY(firstReply);
        QVERIFY(firstReply->isRunning());
        const QPointer<QNetworkReply> original = firstReply;
        QSignalSpy finished(firstReply, &QNetworkReply::finished);

        backend.updateSuggestions("app");
        QTRY_COMPARE(finished.size(), 1);
        QTRY_VERIFY(original.isNull());
        auto *replacement = network->findChild<QNetworkReply *>();
        QVERIFY(replacement);
        QVERIFY(replacement->isRunning());
        const QPointer<QNetworkReply> pending = replacement;
        backend.clearSuggestions();
        QTRY_VERIFY(pending.isNull());
    }

    void themeFallsBack()
    {
        QTemporaryDir dir;
        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QString("#FFD60A"));
        QCOMPARE(theme.accentForeground(), QString("black"));
    }

    void themeReadsAccent()
    {
        QTemporaryDir dir;
        QDir(dir.path()).mkpath("theme");
        QFile colors(dir.path() + "/theme/colors.toml");
        QVERIFY(colors.open(QIODevice::WriteOnly));
        colors.write("accent = \"#112233\"\n");
        colors.close();

        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QString("#112233"));
        QCOMPARE(theme.accentForeground(), QString("white"));
    }

    void themeFollowsHyprlandRounding()
    {
        QTemporaryDir dir;
        const QString response = dir.filePath("response.json"), command = dir.filePath("hyprctl");
        auto writeFile = [](const QString &path, const QByteArray &data) {
            QFile file(path);
            return file.open(QIODevice::WriteOnly) && file.write(data) == data.size();
        };
        QVERIFY(writeFile(command, "#!/bin/sh\ncat '" + response.toUtf8() + "'\n"));
        QVERIFY(QFile::setPermissions(command, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner));
        QVERIFY(writeFile(response, "{\"int\":0}"));

        Theme theme(dir.path(), nullptr, command);
        QCOMPARE(theme.radius(), 0);
        QVERIFY(writeFile(response, "{\"int\":6}"));
        QTRY_COMPARE(theme.radius(), 6);
    }

    void translatorFallsBackToEnglish()
    {
        QTemporaryDir dir;
        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("en"));
        QVERIFY(translator.translate("Main", "Search").isNull());
    }

    void translatorFollowsTheLanguageFile()
    {
        QTemporaryDir dir;
        write(dir.path() + "/language", "pt-BR\n");
        write(dir.path() + "/pt.json", R"({"Search": "Pesquisar", "Quit": "Sair"})");
        write(dir.path() + "/pt-BR.json", R"({"Search": "Buscar"})");

        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("pt-BR"));
        QCOMPARE(translator.translate("Main", "Search"), QString("Buscar"));
        QCOMPARE(translator.translate("Main", "Quit"), QString("Sair"));
        QVERIFY(translator.translate("Main", "Recent").isNull());
    }

    void translatorSetsLayoutDirection()
    {
        QTemporaryDir dir;
        write(dir.path() + "/language", "ar\n");
        write(dir.path() + "/ar.json", R"({"Search": "بحث"})");

        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("ar"));
        QCOMPARE(QGuiApplication::layoutDirection(), Qt::RightToLeft);
    }

private:
    static void write(const QString &path, const QByteArray &contents)
    {
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(contents);
    }
};

QTEST_MAIN(LexiconTests)
#include "lexicon_tests.moc"
