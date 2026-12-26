#include "notebookstore.h"

#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonObject>
#include <QLockFile>
#include <QSaveFile>
#include <QScopeGuard>
#include <QTemporaryDir>
#include <msgpack.h>
#include <zstd.h>
#include <cmath>
#include <limits>
#include <memory>

namespace {
constexpr qsizetype maxBytes = 100 * 1024 * 1024;
const QByteArray descriptor = R"({"format":"lexicon-wordbook","version":2,"file":"notebook.msgpack.zst"})";

bool packText(msgpack_packer &out, const QString &s)
{
    const auto bytes = s.toUtf8();
    if (QString::fromUtf8(bytes) != s)
        return false;
    return !msgpack_pack_str(&out, bytes.size())
        && !msgpack_pack_str_body(&out, bytes.constData(), bytes.size());
}

bool pack(msgpack_packer &out, const QJsonValue &value)
{
    switch (value.type()) {
    case QJsonValue::Null: return !msgpack_pack_nil(&out);
    case QJsonValue::Bool: return !(value.toBool() ? msgpack_pack_true(&out) : msgpack_pack_false(&out));
    case QJsonValue::String: return packText(out, value.toString());
    case QJsonValue::Double:
        if (value.toInteger(0) == value.toInteger(1))
            return !msgpack_pack_int64(&out, value.toInteger());
        return !msgpack_pack_double(&out, value.toDouble());
    case QJsonValue::Array: {
        const auto a = value.toArray();
        if (msgpack_pack_array(&out, a.size()))
            return false;
        for (const auto &item : a)
            if (!pack(out, item))
                return false;
        return true;
    }
    case QJsonValue::Object: {
        const auto m = value.toObject();
        if (msgpack_pack_map(&out, m.size()))
            return false;
        for (auto i = m.begin(); i != m.end(); ++i)
            if (!packText(out, i.key()) || !pack(out, i.value()))
                return false;
        return true;
    }
    default: return false;
    }
}

QJsonValue unpack(const msgpack_object &value)
{
    const auto &v = value.via;
    switch (value.type) {
    case MSGPACK_OBJECT_NIL: return QJsonValue::Null;
    case MSGPACK_OBJECT_BOOLEAN: return v.boolean;
    case MSGPACK_OBJECT_POSITIVE_INTEGER:
        if (v.u64 > quint64(std::numeric_limits<qint64>::max()))
            return QJsonValue::Undefined;
        return qint64(v.u64);
    case MSGPACK_OBJECT_NEGATIVE_INTEGER: return qint64(v.i64);
    case MSGPACK_OBJECT_FLOAT64:
        if (!std::isfinite(v.f64))
            return QJsonValue::Undefined;
        return v.f64;
    case MSGPACK_OBJECT_STR: {
        const QByteArrayView bytes(v.str.ptr, v.str.size);
        if (!bytes.isValidUtf8())
            return QJsonValue::Undefined;
        return QString::fromUtf8(bytes);
    }
    case MSGPACK_OBJECT_ARRAY: {
        QJsonArray a;
        for (uint32_t i = 0; i < v.array.size; ++i) {
            const auto item = unpack(v.array.ptr[i]);
            if (item.isUndefined())
                return item;
            a.append(item);
        }
        return a;
    }
    case MSGPACK_OBJECT_MAP: {
        QJsonObject m;
        for (uint32_t i = 0; i < v.map.size; ++i) {
            const auto &pair = v.map.ptr[i];
            const auto key = unpack(pair.key);
            const auto item = unpack(pair.val);
            if (!key.isString() || item.isUndefined() || m.contains(key.toString()))
                return QJsonValue::Undefined;
            m.insert(key.toString(), item);
        }
        return m;
    }
    default: return QJsonValue::Undefined;
    }
}

QByteArray contents(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly) || file.size() > maxBytes + 1024 * 1024)
        return {};
    const auto bytes = file.readAll();
    return file.error() == QFileDevice::NoError ? bytes : QByteArray{};
}

bool replace(const QString &path, const QByteArray &bytes)
{
    QSaveFile file(path);
    return !bytes.isEmpty() && file.open(QIODevice::WriteOnly)
        && file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner)
        && file.write(bytes) == bytes.size() && file.commit();
}

QByteArray digest(const QString &path)
{
    QFile f(path);
    QCryptographicHash sha(QCryptographicHash::Sha256);
    if (!f.open(QIODevice::ReadOnly) || !sha.addData(&f) || f.error() != QFileDevice::NoError)
        return {};
    return sha.result().toHex();
}

// Keep a verified, non-rotating legacy profile before changing the pointer.
// The Git object cache and downloaded dictionary caches are disposable.
bool preserve(const QString &state)
{
    QDir dir(state);
    auto names = dir.entryList({"*.ini", "*.json"}, QDir::Files, QDir::Name);
    names.removeAll("notebook-links.ini");
    names.removeAll("notebook-frequency.ini");
    QTemporaryDir stage(dir.filePath(".legacy-XXXXXX"));
    if (!stage.isValid())
        return false;
    QByteArray manifest;
    for (const auto &name : names) {
        const auto hash = digest(dir.filePath(name));
        if (hash.isEmpty() || !QFile::copy(dir.filePath(name), stage.filePath(name))
            || digest(stage.filePath(name)) != hash)
            return false;
        manifest += hash + "  " + name.toUtf8() + '\n';
    }
    if (!replace(stage.filePath("SHA256SUMS"), manifest))
        return false;
    const auto target = dir.filePath("legacy-v1-" + QString::fromLatin1(
        QCryptographicHash::hash(manifest, QCryptographicHash::Sha256).toHex().left(16)));
    if (QDir(target).exists()) {
        for (const auto &name : names)
            if (digest(target + "/" + name) != digest(stage.filePath(name)))
                return false;
        return contents(target + "/SHA256SUMS") == manifest;
    }
    if (!dir.rename(stage.path(), target))
        return false;
    stage.setAutoRemove(false);
    return true;
}
}

QString NotebookStore::path(const QString &state) { return state + "/notebook.msgpack.zst"; }
QString NotebookStore::lockPath(const QString &state) { return state + "/notebook.json.lock"; }

bool NotebookStore::active(const QString &state)
{
    return contents(state + "/notebook.json") == descriptor;
}

static QByteArray compressRecords(const msgpack_sbuffer &buffer)
{
    std::unique_ptr<ZSTD_CCtx, decltype(&ZSTD_freeCCtx)> context(ZSTD_createCCtx(), ZSTD_freeCCtx);
    if (!context || ZSTD_isError(ZSTD_CCtx_setParameter(context.get(), ZSTD_c_checksumFlag, 1)))
        return {};
    QByteArray frame(ZSTD_compressBound(buffer.size), Qt::Uninitialized);
    const auto size = ZSTD_compress2(context.get(), frame.data(), frame.size(), buffer.data, buffer.size);
    if (ZSTD_isError(size))
        return {};
    frame.resize(size);
    return frame;
}

QByteArray NotebookStore::encode(const QJsonDocument &records)
{
    if (!records.isArray())
        return {};
    msgpack_sbuffer buffer;
    msgpack_sbuffer_init(&buffer);
    const auto cleanup = qScopeGuard([&] { msgpack_sbuffer_destroy(&buffer); });
    msgpack_packer writer;
    msgpack_packer_init(&writer, &buffer, msgpack_sbuffer_write);
    if (!pack(writer, records.array()) || buffer.size > maxBytes)
        return {};
    return compressRecords(buffer);
}

static bool commitFrame(const QString &state, QByteArray frame, QByteArray *written)
{
    if (!replace(NotebookStore::path(state), frame))
        return false;
    if (written) {
        frame.squeeze();
        *written = frame;
    }
    return true;
}

bool NotebookStore::PreparedEdit::prepare(QVariantList records)
{
    m_records.clear();
    m_packed.clear();
    m_packed.reserve(records.size());
    msgpack_sbuffer buffer;
    msgpack_sbuffer_init(&buffer);
    const auto cleanup = qScopeGuard([&] { msgpack_sbuffer_destroy(&buffer); });
    msgpack_packer writer;
    msgpack_packer_init(&writer, &buffer, msgpack_sbuffer_write);
    for (const auto &record : records) {
        msgpack_sbuffer_clear(&buffer);
        if (!pack(writer, QJsonValue::fromVariant(record)))
            return false;
        m_packed.append(QByteArray(buffer.data, buffer.size));
    }
    m_records = std::move(records);
    return true;
}

bool NotebookStore::PreparedEdit::save(const QString &state, const QVariantList &updated,
                                       QByteArray *written) const
{
    if (!active(state) || m_records.isEmpty())
        return false;
    msgpack_sbuffer buffer;
    msgpack_sbuffer_init(&buffer);
    const auto cleanup = qScopeGuard([&] { msgpack_sbuffer_destroy(&buffer); });
    msgpack_packer writer;
    msgpack_packer_init(&writer, &buffer, msgpack_sbuffer_write);
    if (msgpack_pack_array(&writer, updated.size()))
        return false;
    for (qsizetype i = 0; i < updated.size(); ++i) {
        const auto row = updated.at(i).toMap();
        const auto unchanged = [&](qsizetype j) {
            return j >= 0 && j < m_records.size() && row.isSharedWith(m_records.at(j).toMap());
        };
        // Moving a word to the front shifts the preceding rows by one.
        const auto j = unchanged(i) ? i : unchanged(i - 1) ? i - 1 : -1;
        if (j >= 0) {
            const auto &bytes = m_packed.at(j);
            if (msgpack_sbuffer_write(&buffer, bytes.constData(), bytes.size()))
                return false;
        } else if (!pack(writer, QJsonValue::fromVariant(updated.at(i)))) {
            return false;
        }
        if (buffer.size > maxBytes)
            return false;
    }
    return commitFrame(state, compressRecords(buffer), written);
}

QJsonDocument NotebookStore::decode(const QByteArray &frame)
{
    const auto size = ZSTD_getFrameContentSize(frame.constData(), frame.size());
    // Require the content checksum bit in the Zstandard frame descriptor.
    if (!size || size > maxBytes || frame.size() < 5 || !(frame.at(4) & 4)
        || ZSTD_findFrameCompressedSize(frame.constData(), frame.size()) != size_t(frame.size()))
        return {};
    QByteArray data(size, Qt::Uninitialized);
    if (ZSTD_decompress(data.data(), size, frame.constData(), frame.size()) != size)
        return {};
    msgpack_unpacked result;
    msgpack_unpacked_init(&result);
    const auto cleanup = qScopeGuard([&] { msgpack_unpacked_destroy(&result); });
    size_t consumed = 0;
    if (msgpack_unpack_next(&result, data.constData(), size, &consumed) != MSGPACK_UNPACK_SUCCESS
        || consumed != size)
        return {};
    const auto value = unpack(result.data);
    return value.isArray() ? QJsonDocument(value.toArray()) : QJsonDocument{};
}

QByteArray NotebookStore::readFrame(const QString &state)
{
    return active(state) ? contents(path(state)) : QByteArray{};
}

QJsonDocument NotebookStore::read(const QString &state)
{
    return decode(readFrame(state));
}

bool NotebookStore::save(const QString &state, const QJsonDocument &records, QByteArray *written)
{
    if (!active(state))
        return false;
    auto frame = encode(records);
    return commitFrame(state, std::move(frame), written);
}

bool NotebookStore::prepare(const QString &state, bool (*valid)(const QVariantList &))
{
    if (active(state))
        return true;
    if (!QDir().mkpath(state))
        return false;
    QLockFile sync(state + "/github-sync.lock");
    sync.setStaleLockTime(0);
    QLockFile lock(lockPath(state));
    lock.setStaleLockTime(0);
    if (!sync.tryLock() || !lock.tryLock())
        return false;
    if (active(state))
        return true;
    const auto legacy = state + "/notebook.json";
    const bool existing = QFile::exists(legacy);
    if (!existing && (QFile::exists(state + "/github-sync.json")
                      || QDir(state + "/backups").exists()
                      || !QDir(state).entryList({"legacy-v1-*"}, QDir::Dirs).isEmpty()))
        return false;
    const auto raw = existing ? contents(legacy) : QByteArray("[]");
    const auto doc = QJsonDocument::fromJson(raw);
    if (!doc.isArray() || !valid(doc.array().toVariantList()))
        return false;
    const auto canonical = doc.toJson(QJsonDocument::Compact);
    const auto frame = encode(doc);
    if (frame.isEmpty() || decode(frame).toJson(QJsonDocument::Compact) != canonical)
        return false;
    // A crash after staging leaves JSON authoritative. Never discard a
    // different binary on retry: it could be newer than the JSON.
    if (QFile::exists(path(state))) {
        if (decode(contents(path(state))).toJson(QJsonDocument::Compact) != canonical)
            return false;
    }
    if (existing && !preserve(state))
        return false;
    if (!QFile::exists(path(state)) && !replace(path(state), frame))
        return false;
    if (decode(contents(path(state))).toJson(QJsonDocument::Compact) != canonical
        || (existing ? contents(legacy) != raw : QFile::exists(legacy)))
        return false;
    return replace(legacy, descriptor);
}
