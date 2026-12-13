#pragma once

#include "AppConfig.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QObject>
#include <QStringList>
#include <functional>

class ApiClient : public QObject
{
    Q_OBJECT
public:
    using JsonCallback = std::function<void(bool ok, const QJsonDocument &doc, const QString &error)>;
    using TextCallback = std::function<void(bool ok, const QString &text, const QString &error)>;

    explicit ApiClient(const AppConfig &config, QObject *parent = nullptr);

    void fetchMusic(JsonCallback cb);
    void fetchMusicByHash(const QString &hash, JsonCallback cb);
    void fetchPlaylists(JsonCallback cb);
    void fetchPlaylistDetail(const QString &playlistId, JsonCallback cb);
    void addTracksToPlaylist(const QString &playlistId, const QStringList &hashes, JsonCallback cb);
    void removeTrackFromPlaylist(const QString &playlistId, const QString &hash, JsonCallback cb);
    void fetchCdStatus(bool refresh, JsonCallback cb);
    void ejectCd(const QString &device, JsonCallback cb);
    void fetchBackgrounds(JsonCallback cb);
    void fetchHealth(JsonCallback cb);
    void fetchSysInfo(JsonCallback cb);
    void fetchLyrics(const QString &fileName, TextCallback cb);

private:
    void sendJsonRequest(const QString &method,
                         const QUrl &url,
                         const QJsonObject &body,
                         bool hasBody,
                         JsonCallback cb);
    static QString extractError(const QByteArray &raw, const QString &fallback);

    AppConfig m_config;
    QNetworkAccessManager m_nam;
};
