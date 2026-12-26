#include "backend.h"
#include "notebookbackup.h"

#include <QDateTime>
#include <QJsonDocument>
#include <QThread>
#include <algorithm>

namespace {
struct Timeline {
    QVariantList rows;
    int skipped = 0;
};

// A backup can show that a sentence was present by an earlier word update.
// It cannot tell us which sentence was responsible for that update.
void buildTimeline(Timeline &result, const QVariantList &entries, const QString &state)
{
    using Key = QPair<QString, QString>;
    QHash<Key, QDateTime> clues;
    for (const auto &value : entries) {
        const auto entry = value.toMap();
        const auto word = entry.value("word").toString();
        const auto created = QDateTime::fromString(entry.value("created").toString(), Qt::ISODate);
        const auto updated = QDateTime::fromString(entry.value("updated").toString(), Qt::ISODate);
        for (const auto &item : entry.value("senses").toList()) {
            const auto sense = item.toMap();
            const auto times = sense.value("sentenceUpdated").toMap();
            const auto sources = sense.value("sentenceSources").toMap();
            for (const auto &text : sense.value("sentences").toStringList()) {
                const auto stamp = QDateTime::fromString(times.value(text).toString(), Qt::ISODate);
                if (!stamp.isValid())
                    clues.insert({word, text}, updated);
                result.rows.append(QVariantMap{
                    {"word", word}, {"sentence", text}, {"source", sources.value(text).toString()},
                    {"part", sense.value("partOfSpeech")},
                    {"definition", sense.value("originalDefinition", sense.value("definition"))},
                    {"created", created.toLocalTime()}, {"updated", updated.toLocalTime()},
                    {"time", stamp.isValid() ? stamp : updated},
                    {"kind", stamp.isValid() ? "sentence" : "word"}});
            }
        }
    }

    if (!clues.isEmpty()) {
        for (const auto &file : NotebookBackup::files(state)) {
            if (QThread::currentThread()->isInterruptionRequested())
                return;
            const auto doc = QJsonDocument::fromJson(NotebookBackup::read(state + "/backups/" + file));
            if (!doc.isArray()) {
                ++result.skipped;
                continue;
            }
            for (const auto &record : doc.array()) {
                const auto entry = record.toObject();
                const auto word = entry.value("word").toString();
                const auto update = QDateTime::fromString(entry.value("updated").toString(), Qt::ISODate);
                if (!update.isValid())
                    continue;
                for (const auto &sense : entry.value("senses").toArray()) {
                    for (const auto &text : sense.toObject().value("sentences").toArray()) {
                        auto it = clues.find({word, text.toString()});
                        if (it != clues.end() && (!it->isValid() || update < *it))
                            *it = update;
                    }
                }
            }
        }
    }
    for (auto &value : result.rows) {
        auto row = value.toMap();
        auto time = row.value("time").toDateTime();
        if (row.value("kind") == "word") {
            const auto clue = clues.value({row.value("word").toString(), row.value("sentence").toString()});
            if (clue.isValid() && clue != time) {
                time = clue;
                row["kind"] = "backup";
            }
        }
        row["time"] = time.toLocalTime();
        value = row;
    }
    std::stable_sort(result.rows.begin(), result.rows.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value("time").toDateTime() > b.toMap().value("time").toDateTime();
    });
}
}

void Backend::loadSentenceTimeline()
{
    if (m_loadingTimeline)
        return;
    m_loadingTimeline = true;
    const auto result = std::make_shared<Timeline>();
    auto *worker = QThread::create([result, entries = m_notebook, state = m_stateDirectory] {
        buildTimeline(*result, expandNotebook(entries), state);
    });
    worker->setParent(this);
    connect(worker, &QThread::finished, this, [this, worker, result] {
        m_loadingTimeline = false;
        worker->deleteLater();
        emit sentenceTimelineReady(result->rows, result->skipped);
    });
    worker->start();
}
