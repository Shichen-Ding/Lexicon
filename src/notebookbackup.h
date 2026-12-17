#pragma once

#include <QByteArray>
#include <QJsonArray>
#include <QString>
#include <QStringList>

namespace NotebookBackup {
struct Loss {
    int words = 0;
    int sentences = 0;
    bool suspicious = false;
};
Loss loss(const QJsonArray &before, const QJsonArray &after);
// A standard Brotli stream containing a versioned JSON object. An empty
// result denotes failure. Even an empty Wordbook has a two-byte payload.
QByteArray encode(const QByteArray &json);
QByteArray decode(const QByteArray &compressed);
QByteArray read(const QString &path);
bool write(const QString &path, const QByteArray &json);
QStringList files(const QString &state);
bool snapshot(const QString &state, const QByteArray &json, bool beforeChange);
}
