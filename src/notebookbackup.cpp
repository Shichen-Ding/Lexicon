#include "notebookbackup.h"

#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <algorithm>
#include <QRegularExpression>
#include <QSaveFile>
#include <QUuid>
#include <brotli/decode.h>
#include <brotli/encode.h>
#include <memory>

namespace {
constexpr qsizetype maxPayload = 100 * 1024 * 1024;
constexpr qsizetype maxEnvelope = maxPayload + 1024;
constexpr qsizetype maxCompressed = maxEnvelope + 1024 * 1024;

const QByteArray prefix = QByteArrayLiteral("{\"format\":\"lexicon-wordbook\",\"version\":1,\"sha256\":\"");
const QByteArray separator = QByteArrayLiteral("\",\"records\":");

QByteArray digest(const QByteArray &data)
{
    return QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex();
}

QByteArray decompress(const QByteArray &input)
{
    if (input.isEmpty() || input.size() > maxCompressed)
        return {};
    std::unique_ptr<BrotliDecoderState, decltype(&BrotliDecoderDestroyInstance)> decoder(
        BrotliDecoderCreateInstance(nullptr, nullptr, nullptr), BrotliDecoderDestroyInstance);
    if (!decoder)
        return {};

    size_t remaining = input.size();
    auto next = reinterpret_cast<const uint8_t *>(input.constData());
    QByteArray output;
    uint8_t chunk[32768];
    for (;;) {
        size_t available = sizeof chunk;
        auto dest = chunk;
        const auto result = BrotliDecoderDecompressStream(decoder.get(), &remaining, &next,
                                                          &available, &dest, nullptr);
        const qsizetype count = sizeof chunk - available;
        if (output.size() + count > maxEnvelope)
            return {};
        output.append(reinterpret_cast<const char *>(chunk), count);
        if (result == BROTLI_DECODER_RESULT_SUCCESS && remaining == 0)
            return output;
        if (result != BROTLI_DECODER_RESULT_NEEDS_MORE_OUTPUT)
            return {};
    }
}
}

QByteArray NotebookBackup::encode(const QByteArray &json)
{
    if (json.isEmpty() || json.size() > maxPayload)
        return {};
    // Embed the original array verbatim. Hash those bytes, independent of
    // Qt's number formatting or key ordering in a future reader.
    const auto data = prefix + digest(json) + separator + json + '}';
    size_t size = BrotliEncoderMaxCompressedSize(data.size());
    QByteArray compressed(size, Qt::Uninitialized);
    if (!BrotliEncoderCompress(5, BROTLI_DEFAULT_WINDOW, BROTLI_MODE_TEXT, data.size(),
                              reinterpret_cast<const uint8_t *>(data.constData()), &size,
                              reinterpret_cast<uint8_t *>(compressed.data())))
        return {};
    compressed.resize(size);
    return compressed;
}

QByteArray NotebookBackup::decode(const QByteArray &compressed)
{
    const auto data = decompress(compressed);
    const auto offset = prefix.size() + 64;
    if (!data.startsWith(prefix) || data.mid(offset, separator.size()) != separator || !data.endsWith('}'))
        return {};
    const auto start = offset + separator.size();
    const auto json = data.mid(start, data.size() - start - 1);
    if (json.size() > maxPayload || digest(json) != data.mid(prefix.size(), 64)
        || !QJsonDocument::fromJson(json).isArray())
        return {};
    return json;
}

QByteArray NotebookBackup::read(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return {};
    const auto bytes = file.read(maxCompressed + 1);
    return file.error() == QFileDevice::NoError ? decode(bytes) : QByteArray{};
}

bool NotebookBackup::write(const QString &path, const QByteArray &json)
{
    const auto bytes = encode(json);
    if (bytes.isEmpty() || decode(bytes) != json)
        return false;
    QSaveFile file(path);
    return file.open(QIODevice::WriteOnly)
        && file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner)
        && file.write(bytes) == bytes.size() && file.commit() && read(path) == json;
}

NotebookBackup::Loss NotebookBackup::loss(const QJsonArray &before, const QJsonArray &after)
{
    // Count losses per headword so unrelated additions cannot mask removals.
    const auto counts = [](const QJsonObject &entry) {
        int examples = 0;
        for (const auto &sense : entry.value("senses").toArray())
            examples += sense.toObject().value("sentences").toArray().size();
        return examples;
    };
    const auto key = [](const QJsonObject &entry) {
        return entry.value("word").toString().simplified().toCaseFolded();
    };
    QHash<QString, int> remaining;
    for (const auto &value : after) {
        const auto entry = value.toObject();
        remaining.insert(key(entry), counts(entry));
    }
    Loss removed;
    int sentences = 0;
    for (const auto &value : before) {
        const auto entry = value.toObject();
        const auto found = remaining.constFind(key(entry));
        if (found == remaining.cend())
            ++removed.words;
        const auto n = counts(entry);
        sentences += n;
        removed.sentences += qMax(0, n - (found == remaining.cend() ? 0 : *found));
    }
    const auto large = [](int lost, int total) {
        return lost >= 50 || (lost >= 5 && lost * 10 >= total);
    };
    removed.suspicious = (!before.isEmpty() && after.isEmpty())
        || (sentences && removed.sentences == sentences && !remaining.isEmpty()
            && std::all_of(remaining.cbegin(), remaining.cend(), [](int n) { return !n; }))
        || large(removed.words, before.size()) || large(removed.sentences, sentences);
    return removed;
}

QStringList NotebookBackup::files(const QString &state)
{
    static const QRegularExpression names(
        R"(^(protected-[a-f0-9]{64}|daily-\d{4}-\d{2}-\d{2}|before-\d{8}-\d{9}-[a-f0-9]{32})\.json\.br$)");
    return QDir(state + "/backups").entryList({"*.json.br"}, QDir::Files | QDir::NoSymLinks, QDir::Time)
        .filter(names);
}

bool NotebookBackup::snapshot(const QString &state, const QByteArray &json, bool beforeChange)
{
    const QDir dir(state + "/backups");
    if (!dir.mkpath("."))
        return false;
    const auto previous = files(state).filter(beforeChange ? "before-" : "daily-");
    if (!previous.isEmpty()) {
        const auto latest = read(dir.filePath(previous.first()));
        if (latest == json)
            return true;
        if (!beforeChange && !latest.isEmpty() && loss(QJsonDocument::fromJson(latest).array(),
                                                      QJsonDocument::fromJson(json).array()).suspicious) {
            // Never rotate the last good snapshot out after a sudden drop.
            const auto pinned = dir.filePath("protected-" + QString::fromLatin1(digest(latest)) + ".json.br");
            if (read(pinned) != latest && !write(pinned, latest))
                return false;
        }
    }

    const auto name = beforeChange
        ? "before-" + QDateTime::currentDateTimeUtc().toString("yyyyMMdd-hhmmsszzz")
            + "-" + QUuid::createUuid().toString(QUuid::Id128) + ".json.br"
        : "daily-" + QDate::currentDate().toString(Qt::ISODate) + ".json.br";
    if (!write(dir.filePath(name), json))
        return false;

    // Rotate only our own files, and only after a verified replacement.
    int remaining = beforeChange ? 9 : 29;
    for (const auto &old : previous) {
        if (old != name && remaining-- <= 0)
            QFile::remove(dir.filePath(old));
    }
    return true;
}
