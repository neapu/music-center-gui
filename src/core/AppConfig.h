#pragma once

#include <QString>
#include <QUrl>

class AppConfig
{
public:
    explicit AppConfig(const QString &overrideUrl = QString());

    QString baseUrl() const;
    QUrl apiUrl(const QString &path, const QString &query = QString()) const;
    QUrl wsUrl() const;
    QString coverUrl(const QString &fileName) const;
    QString lyricsUrl(const QString &fileName) const;
    QString backgroundUrl(const QString &fileName) const;

private:
    static QString normalizeBaseUrl(const QString &raw);
    QString m_baseUrl;
};
