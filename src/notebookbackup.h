#pragma once

#include <QByteArray>
#include <QString>
#include <QStringList>

namespace NotebookBackup {
// A standard Brotli stream containing a versioned JSON object. An empty
// result denotes failure. Even an empty Wordbook has a two-byte payload.
QByteArray encode(const QByteArray &json);
QByteArray decode(const QByteArray &compressed);
QByteArray read(const QString &path);
bool write(const QString &path, const QByteArray &json);
QStringList files(const QString &state);
bool snapshot(const QString &state, const QByteArray &json, bool beforeChange);
}
