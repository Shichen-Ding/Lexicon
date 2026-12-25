#pragma once

#include <QJsonDocument>
#include <QString>

namespace NotebookStore {
// The historical filename is a non-array descriptor. Older readers refuse
// to modify it. All writers continue using notebook.json.lock.
QString path(const QString &state);
QString lockPath(const QString &state);
bool active(const QString &state);
QByteArray encode(const QJsonDocument &records);
QJsonDocument decode(const QByteArray &frame);
QByteArray readFrame(const QString &state);
QJsonDocument read(const QString &state);
bool save(const QString &state, const QJsonDocument &records, QByteArray *written = nullptr);
bool prepare(const QString &state, bool (*valid)(const QVariantList &));
}
