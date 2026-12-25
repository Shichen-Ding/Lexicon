#pragma once

#include <QJsonDocument>
#include <QJsonObject>
#include <QVariantList>

// Read-only, compact projection of a validated record. The saved notebook
// and its filtered Wordbook view share the byte array for identical rows.
// All writes still use the locked, validated storage snapshot.
struct NotebookRow {
    QString word;
    QByteArray json;

    explicit NotebookRow(const QVariantMap &entry)
        : word(entry.value("word").toString()),
          json(QJsonDocument::fromVariant(entry).toJson(QJsonDocument::Compact))
    {
        json.squeeze();
    }

    QVariantMap toMap() const
    {
        return QJsonDocument::fromJson(json).object().toVariantMap();
    }

    bool operator==(const NotebookRow &other) const { return json == other.json; }
};

inline QVariantList expandNotebook(const QList<NotebookRow> &rows)
{
    QVariantList result;
    result.reserve(rows.size());
    for (const auto &row : rows)
        result.append(row.toMap());
    return result;
}
