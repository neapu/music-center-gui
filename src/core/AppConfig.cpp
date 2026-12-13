#include "AppConfig.h"

#include <QProcessEnvironment>
#include <QUrl>

AppConfig::AppConfig(const QString &overrideUrl)
{
    QString raw = overrideUrl.trimmed();
    if (raw.isEmpty()) {
        raw = qEnvironmentVariable("MUSIC_CENTER_URL").trimmed();
    }
    if (raw.isEmpty()) {
        raw = QStringLiteral("http://127.0.0.1:3000");
    }
    m_baseUrl = normalizeBaseUrl(raw);
}

QString AppConfig::normalizeBaseUrl(const QString &raw)
{
    QString url = raw.trimmed();
    if (!url.startsWith(QStringLiteral("http://"), Qt::CaseInsensitive) &&
        !url.startsWith(QStringLiteral("https://"), Qt::CaseInsensitive)) {
        url.prepend(QStringLiteral("http://"));
    }
    while (url.endsWith(QLatin1Char('/'))) {
        url.chop(1);
    }
    return url;
}

QString AppConfig::baseUrl() const
{
    return m_baseUrl;
}

QUrl AppConfig::apiUrl(const QString &path, const QString &query) const
{
    QString full = m_baseUrl;
    if (!path.startsWith(QLatin1Char('/'))) {
        full.append(QLatin1Char('/'));
    }
    full.append(path);
    if (!query.isEmpty()) {
        full.append(QLatin1Char('?'));
        full.append(query);
    }
    return QUrl(full);
}

QUrl AppConfig::wsUrl() const
{
    QUrl url(m_baseUrl);
    if (url.scheme().compare(QStringLiteral("https"), Qt::CaseInsensitive) == 0) {
        url.setScheme(QStringLiteral("wss"));
    } else {
        url.setScheme(QStringLiteral("ws"));
    }
    url.setPath(QStringLiteral("/ws/player"));
    return url;
}

QString AppConfig::coverUrl(const QString &fileName) const
{
    if (fileName.trimmed().isEmpty()) {
        return QString();
    }
    return m_baseUrl + QStringLiteral("/static/cover/") + QString::fromUtf8(QUrl::toPercentEncoding(fileName));
}

QString AppConfig::lyricsUrl(const QString &fileName) const
{
    if (fileName.trimmed().isEmpty()) {
        return QString();
    }
    return m_baseUrl + QStringLiteral("/static/lyrics/") + QString::fromUtf8(QUrl::toPercentEncoding(fileName));
}

QString AppConfig::backgroundUrl(const QString &fileName) const
{
    if (fileName.trimmed().isEmpty()) {
        return QString();
    }
    return m_baseUrl + QStringLiteral("/static/background/") + QString::fromUtf8(QUrl::toPercentEncoding(fileName));
}
