#pragma once

#include <QJsonDocument>
#include <QString>
#include <QVariantList>

namespace NotebookStore {
// The historical filename is a non-array descriptor. Older readers refuse
// to modify it. All writers continue using notebook.json.lock.
QString path(const QString &state);
QString lockPath(const QString &state);
bool active(const QString &state);
// Temporary, validated editor snapshot. Packed rows are reusable only when
// the corresponding QVariantMap still shares its original storage.
struct PreparedEdit {
    const QVariantList &records() const { return m_records; }
    bool prepare(QVariantList rows);
    bool save(const QString &state, const QVariantList &updated, QByteArray *written) const;
private:
    QVariantList m_records;
    QList<QByteArray> m_packed;
};
QByteArray encode(const QJsonDocument &records);
QJsonDocument decode(const QByteArray &frame);
QByteArray readFrame(const QString &state);
QJsonDocument read(const QString &state);
bool save(const QString &state, const QJsonDocument &records, QByteArray *written = nullptr);
bool prepare(const QString &state, bool (*valid)(const QVariantList &));
}
