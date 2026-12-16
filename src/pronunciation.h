#pragma once
#include <QStringList>

namespace Pronunciation {
QString normalize(QString ipa);
QString simplified(const QString &ipa);
QStringList offline(const QString &word, bool &composed);
}
