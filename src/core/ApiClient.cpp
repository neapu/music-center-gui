#include "ApiClient.h"

#include <QJsonArray>
#include <QJsonParseError>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrl>

ApiClient::ApiClient(const AppConfig &config, QObject *parent)
    : QObject(parent)
    , m_config(config)
{
    m_nam.setTransferTimeout(10000);
}

void ApiClient::fetchMusic(JsonCallback cb)
{
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/music")),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::fetchMusicByHash(const QString &hash, JsonCallback cb)
{
    const QString encoded = QString::fromUtf8(QUrl::toPercentEncoding(hash));
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/music/") + encoded),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::fetchPlaylists(JsonCallback cb)
{
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/playlists")),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::fetchPlaylistDetail(const QString &playlistId, JsonCallback cb)
{
    const QString encoded = QString::fromUtf8(QUrl::toPercentEncoding(playlistId));
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/playlists/") + encoded),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::addTracksToPlaylist(const QString &playlistId, const QStringList &hashes, JsonCallback cb)
{
    const QString encoded = QString::fromUtf8(QUrl::toPercentEncoding(playlistId));
    QJsonArray arr;
    for (const QString &h : hashes) {
        arr.append(h);
    }
    QJsonObject body;
    body.insert(QStringLiteral("hashes"), arr);
    sendJsonRequest(QStringLiteral("POST"),
                    m_config.apiUrl(QStringLiteral("/api/v1/playlists/") + encoded + QStringLiteral("/tracks")),
                    body,
                    true,
                    std::move(cb));
}

void ApiClient::removeTrackFromPlaylist(const QString &playlistId, const QString &hash, JsonCallback cb)
{
    const QString encodedId = QString::fromUtf8(QUrl::toPercentEncoding(playlistId));
    const QString encodedHash = QString::fromUtf8(QUrl::toPercentEncoding(hash));
    sendJsonRequest(QStringLiteral("DELETE"),
                    m_config.apiUrl(QStringLiteral("/api/v1/playlists/") + encodedId + QStringLiteral("/tracks/") + encodedHash),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::fetchCdStatus(bool refresh, JsonCallback cb)
{
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/cd"),
                                    refresh ? QStringLiteral("refresh=1") : QString()),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::ejectCd(const QString &device, JsonCallback cb)
{
    QJsonObject body;
    if (!device.trimmed().isEmpty()) {
        body.insert(QStringLiteral("device"), device.trimmed());
    }
    sendJsonRequest(QStringLiteral("POST"),
                    m_config.apiUrl(QStringLiteral("/api/v1/cd/eject")),
                    body,
                    !body.isEmpty(),
                    std::move(cb));
}

void ApiClient::fetchBackgrounds(JsonCallback cb)
{
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/background")),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::fetchHealth(JsonCallback cb)
{
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/health")),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::fetchSysInfo(JsonCallback cb)
{
    sendJsonRequest(QStringLiteral("GET"),
                    m_config.apiUrl(QStringLiteral("/api/v1/sys/info")),
                    {},
                    false,
                    std::move(cb));
}

void ApiClient::fetchLyrics(const QString &fileName, TextCallback cb)
{
    const QString urlStr = m_config.lyricsUrl(fileName);
    if (urlStr.isEmpty()) {
        if (cb) {
            cb(false, QString(), QStringLiteral("歌词文件名为空"));
        }
        return;
    }

    QNetworkRequest req{QUrl(urlStr)};
    req.setRawHeader("Accept", "text/plain, */*");
    QNetworkReply *reply = m_nam.get(req);
    connect(reply, &QNetworkReply::finished, this, [reply, cb = std::move(cb)]() {
        reply->deleteLater();
        const int statusCode = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray raw = reply->isOpen() ? reply->readAll() : QByteArray();
        if (reply->error() != QNetworkReply::NoError || statusCode < 200 || statusCode >= 300) {
            if (cb) {
                cb(false, QString(), extractError(raw, reply->errorString()));
            }
            return;
        }
        if (cb) {
            cb(true, QString::fromUtf8(raw), QString());
        }
    });
}

void ApiClient::sendJsonRequest(const QString &method,
                                const QUrl &url,
                                const QJsonObject &body,
                                bool hasBody,
                                JsonCallback cb)
{
    QNetworkRequest req(url);
    req.setRawHeader("Accept", "application/json");

    QNetworkReply *reply = nullptr;
    if (method == QStringLiteral("GET")) {
        reply = m_nam.get(req);
    } else if (method == QStringLiteral("POST")) {
        req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json; charset=utf-8"));
        const QByteArray payload = hasBody ? QJsonDocument(body).toJson(QJsonDocument::Compact) : QByteArray("{}");
        reply = m_nam.post(req, payload);
    } else if (method == QStringLiteral("DELETE")) {
        reply = m_nam.deleteResource(req);
    } else {
        if (cb) {
            cb(false, QJsonDocument(), QStringLiteral("Unsupported HTTP method: ") + method);
        }
        return;
    }

    connect(reply, &QNetworkReply::finished, this, [reply, cb = std::move(cb)]() {
        reply->deleteLater();
        const int statusCode = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray raw = reply->isOpen() ? reply->readAll() : QByteArray();

        if (reply->error() != QNetworkReply::NoError || statusCode < 200 || statusCode >= 300) {
            if (cb) {
                cb(false, QJsonDocument(), extractError(raw, reply->errorString()));
            }
            return;
        }

        QJsonParseError parseError{};
        const QJsonDocument doc = QJsonDocument::fromJson(raw, &parseError);
        if (parseError.error != QJsonParseError::NoError) {
            if (cb) {
                cb(false, QJsonDocument(), QStringLiteral("响应 JSON 解析失败: ") + parseError.errorString());
            }
            return;
        }
        if (cb) {
            cb(true, doc, QString());
        }
    });
}

QString ApiClient::extractError(const QByteArray &raw, const QString &fallback)
{
    QJsonParseError err{};
    const QJsonDocument doc = QJsonDocument::fromJson(raw, &err);
    if (err.error == QJsonParseError::NoError && doc.isObject()) {
        const QString msg = doc.object().value(QStringLiteral("error")).toString().trimmed();
        if (!msg.isEmpty()) {
            return msg;
        }
    }
    return fallback.isEmpty() ? QStringLiteral("网络请求失败") : fallback;
}
