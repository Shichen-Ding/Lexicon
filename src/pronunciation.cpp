#include "pronunciation.h"

#include <QFile>
#include <QHash>
#include <QRegularExpression>
#include <QSet>
#include <algorithm>

namespace {
struct Phone {
    QString ipa;
    QString spelling;
    bool vowel;
    int stress = 0;
    bool boundary = false;
};

// Broad English IPA. Keep affricates and diphthongs together during syllabification.
const QHash<QString, QString> vowels{
    {"æ","a"},{"a","a"},{"ɑ","ah"},{"ɒ","o"},{"ʌ","uh"},{"ə","uh"},{"ɐ","uh"},
    {"ɚ","er"},{"ɝ","ur"},{"ɜ","ur"},{"ɛ","eh"},{"e","eh"},{"ɪ","i"},{"i","ee"},
    {"ʊ","u"},{"u","oo"},{"ʉ","oo"},{"ɔ","aw"},{"o","oh"},{"ɨ","ih"},
    {"aɪ","eye"},{"ɑɪ","eye"},{"aʊ","ow"},{"ɑʊ","ow"},{"eɪ","ay"},{"ɛɪ","ay"},
    {"oʊ","oh"},{"əʊ","oh"},{"ɔɪ","oy"},{"ɪə","eer"},{"eə","air"},{"ɛə","air"},
    {"ʊə","oor"},{"ɒʊ","oh"},{"əɹ","er"},{"ɜɹ","ur"},{"ɑɹ","ar"},{"ɔɹ","or"},
    {"ɛɹ","air"},{"ɪɹ","eer"},{"ʊɹ","oor"}
};
const QHash<QString, QString> consonants{
    {"b","b"},{"d","d"},{"f","f"},{"ɡ","g"},{"g","g"},{"h","h"},{"j","y"},{"k","k"},
    {"l","l"},{"ɫ","l"},{"m","m"},{"n","n"},{"ŋ","ng"},{"p","p"},{"ɹ","r"},
    {"s","s"},{"t","t"},{"v","v"},{"w","w"},{"z","z"},{"ð","th"},{"θ","th"},
    {"ʃ","sh"},{"ʒ","zh"},{"dʒ","j"},{"tʃ","ch"},{"ɾ","d"},{"x","kh"},{"ʔ","t"},
    {"ɹ̩","er"},{"ʍ","wh"}
};

int onset(const QList<Phone> &phones, int first, int end)
{
    static const QSet<QString> clusters{
        "bl","br","by","dr","dw","dy","fl","fr","fy","gl","gr","gw","gy","kl","kr","kw","ky",
        "my","ny","pl","pr","py","sk","sl","sm","sn","sp","st","sw","tr","tw","ty",
        "thr","thw","shr","hy","vy","spl","spr","str","skr","skw","sky","spy","sty"
    };
    if (first == end || phones[end-1].spelling == "ng")
        return end;
    QString cluster;
    for (int i = end-1; i >= first; --i) {
        cluster.prepend(phones[i].spelling);
        if (i < end-1 && !clusters.contains(cluster))
            return i+1;
    }
    return first;
}

QString render(const QList<Phone> &phones, bool ipa)
{
    QList<int> nuclei;
    for (int i = 0; i < phones.size(); ++i)
        if (phones[i].vowel)
            nuclei << i;
    if (nuclei.isEmpty())
        return {};
    QStringList syllables;
    int start = 0;
    for (int n = 0; n < nuclei.size(); ++n) {
        const int v = nuclei[n];
        int end = phones.size();
        if (n+1 < nuclei.size()) {
            const int next = nuclei[n+1];
            end = onset(phones, v+1, next);
            // A stressed short vowel is easier to read with its coda (KAN-ee).
            if (!ipa && phones[v].stress == 1 && phones[next].stress == 0 && end == v+1
                && next == v+2 && QStringLiteral("æɛɪʌɒʊ").contains(phones[v].ipa)
                && phones[end].spelling != "y" && phones[end].spelling != "w")
                ++end;
            for (int i = v+1; i <= next; ++i)
                if (phones[i].boundary)
                    end = i;
        }
        QString part;
        if (ipa && nuclei.size() > 1)
            part = phones[v].stress == 1 ? "ˈ" : phones[v].stress == 2 ? "ˌ" : "";
        for (int i = start; i < end; ++i)
            part += ipa ? phones[i].ipa : phones[i].spelling;
        if (!ipa) {
            if (part.contains("eye") && !part.endsWith("eye"))
                part.replace("eye", "igh");
            // Short vowels in closed syllables are familiar without a trailing h.
            if (end > v+1) {
                if (phones[v].ipa == "ʌ" || phones[v].ipa == "ə")
                    part.replace("uh", "u");
                if (phones[v].ipa == "ɛ")
                    part.replace("eh", "e");
                part.replace("ngk", "nk");
            }
            if (part.endsWith("eye") && part.size() > 3)
                part = part.left(part.size()-3) + "y";
            if (phones[v].stress == 1 || nuclei.size() == 1)
                part = part.toUpper();
        }
        syllables << part;
        start = end;
    }
    return syllables.join(ipa ? "" : "-");
}

QString arpabet(const QByteArray &line)
{
    static const QHash<QByteArray, QString> symbols{
        {"AA","ɑ"},{"AE","æ"},{"AH","ʌ"},{"AO","ɔ"},{"AW","aʊ"},{"AY","aɪ"},
        {"EH","ɛ"},{"ER","ɝ"},{"EY","eɪ"},{"IH","ɪ"},{"IY","i"},{"OW","oʊ"},
        {"OY","ɔɪ"},{"UH","ʊ"},{"UW","u"},{"CH","tʃ"},{"DH","ð"},{"G","ɡ"},
        {"HH","h"},{"JH","dʒ"},{"NG","ŋ"},{"R","ɹ"},{"SH","ʃ"},{"TH","θ"},
        {"Y","j"},{"ZH","ʒ"}
    };
    QList<Phone> phones;
    for (auto token : line.split(' ')) {
        if (token.startsWith('#'))
            break;
        if (token.isEmpty())
            continue;
        const bool vowel = token.back() >= '0' && token.back() <= '2';
        const int stress = vowel ? token.back()-'0' : 0;
        if (vowel)
            token.chop(1);
        QString sound = symbols.value(token, QString::fromLatin1(token.toLower()));
        if (!stress && token == "AH")
            sound = "ə";
        if (!stress && token == "ER")
            sound = "ɚ";
        phones.append({sound, consonants.value(sound), vowel, stress});
    }
    return render(phones, true);
}

// Keep the resource in one buffer. A line offset costs four bytes, and
// variants in CMUdict are not always in bytewise alphabetical order.
class PronunciationIndex
{
public:
    PronunciationIndex()
    {
        QFile file(":/cmudict/cmudict.dict");
        if (!file.open(QIODevice::ReadOnly))
            return;
        data = file.readAll();
        offsets.reserve(data.count('\n') + 1);
        for (qsizetype start = 0; start < data.size();) {
            offsets.append(quint32(start));
            const auto end = data.indexOf('\n', start);
            if (end < 0)
                break;
            start = end + 1;
        }
        std::sort(offsets.begin(), offsets.end(), [this](quint32 a, quint32 b) {
            return headword(a) < headword(b);
        });
    }

    QByteArray value(QByteArrayView key) const
    {
        const auto it = std::lower_bound(offsets.begin(), offsets.end(), key,
            [this](quint32 offset, QByteArrayView target) { return headword(offset) < target; });
        if (it == offsets.end() || headword(*it) != key)
            return {};
        const auto start = *it + key.size() + 1;
        return data.mid(start, data.indexOf('\n', start) - start).trimmed();
    }

private:
    QByteArrayView headword(quint32 offset) const
    {
        return QByteArrayView(data).sliced(offset, data.indexOf(' ', offset) - offset);
    }

    QByteArray data;
    QList<quint32> offsets;
};

QStringList lookup(const QString &word)
{
    static const PronunciationIndex index;
    const auto key = word.toUtf8();
    QStringList result;
    for (int n = 1; ; ++n) {
        const auto line = index.value(n == 1 ? key : key + '(' + QByteArray::number(n) + ')');
        if (line.isEmpty())
            break;
        const auto ipa = arpabet(line);
        if (!ipa.isEmpty() && !result.contains(ipa))
            result << ipa;
    }
    return result;
}
}

QString Pronunciation::normalize(QString ipa)
{
    ipa = ipa.simplified().normalized(QString::NormalizationForm_C);
    if ((ipa.startsWith('/') && ipa.endsWith('/')) || (ipa.startsWith('[') && ipa.endsWith(']')))
        ipa = ipa.mid(1, ipa.size()-2).trimmed();
    static const QRegularExpression invalid(QStringLiteral("[^a-zæðθŋᵻɐ-ʶʰˈˌːˑ. ()‿\\p{M}]"));
    static const QRegularExpression nucleus(QStringLiteral("[aeiouæɑɒɔəɚɛɜɝɪʊʌʉɐɨᵻ̩]"));
    if (ipa.size() > 256 || ipa.contains(invalid) || !ipa.contains(nucleus)
        || ipa == "unknown" || ipa == "null" || ipa == "undefined")
        return {};
    return "/" + ipa + "/";
}

QString Pronunciation::simplified(const QString &ipa)
{
    auto text = normalize(ipa);
    if (text.isEmpty())
        return {};
    text = text.normalized(QString::NormalizationForm_D);
    text.remove('/').remove("ː").remove("ˑ").remove("͡").remove("͜").remove("ʰ")
        .remove("̯").remove("̃").remove("̬").replace("ᵻ","ɪ")
        .remove("(").remove(")").replace("r","ɹ").replace("‿"," ")
        .replace("n̩","ən").replace("l̩","əl").replace("m̩","əm");
    QStringList result;
    for (const auto &word : text.split(' ', Qt::SkipEmptyParts)) {
        QList<Phone> phones;
        int stress = 0;
        bool boundary = false;
        for (int i = 0; i < word.size();) {
            const auto c = word.at(i);
            if (c == QChar(0x02c8) || c == QChar(0x02cc) || c == '.') {
                if (c != '.')
                    stress = c == QChar(0x02c8) ? 1 : 2;
                boundary = true;
                ++i;
                continue;
            }
            QString sound = word.mid(i, 2);
            if (!vowels.contains(sound) && !consonants.contains(sound))
                sound = word.mid(i, 1);
            const bool vowel = vowels.contains(sound);
            const auto spelling = vowel ? vowels.value(sound) : consonants.value(sound);
            if (spelling.isEmpty())
                return {};
            phones.append({sound, spelling, vowel, vowel ? stress : 0, boundary});
            boundary = false;
            if (vowel)
                stress = 0;
            i += sound.size();
        }
        const auto part = render(phones, false);
        if (part.isEmpty())
            return {};
        result << part;
    }
    return result.join(' ');
}

QStringList Pronunciation::offline(const QString &word, bool &composed)
{
    composed = false;
    const auto key = word.simplified().toLower().replace("’","'");
    if (key.isEmpty())
        return {};
    auto forms = lookup(key);
    if (forms.isEmpty()) {
        static const QRegularExpression separator("[ -]+");
        const auto parts = key.split(separator, Qt::SkipEmptyParts);
        if (parts.size() < 2)
            return {};
        QStringList sounds;
        for (const auto &part : parts) {
            const auto options = lookup(part);
            if (options.isEmpty())
                return {};
            sounds << options.first();
        }
        forms << sounds.join(' ');
        composed = true;
    }
    for (auto &form : forms)
        form = "/" + form + "/";
    return forms;
}
