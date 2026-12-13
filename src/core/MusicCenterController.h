#pragma once

#include "ApiClient.h"
#include "AppConfig.h"
#include "LrcParser.h"
#include "PlayerWsClient.h"

#include <QHash>
#include <QJsonArray>
#include <QJsonObject>
#include <QObject>
#include <QSettings>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>

class MusicCenterController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString serverUrl READ serverUrl CONSTANT)
    Q_PROPERTY(bool wsConnected READ wsConnected NOTIFY wsConnectedChanged)

    // Player state
    Q_PROPERTY(QString playerStatus READ playerStatus NOTIFY playerStateChanged)
    Q_PROPERTY(QString playerSource READ playerSource NOTIFY playerStateChanged)
    Q_PROPERTY(QString playMode READ playMode NOTIFY playerStateChanged)
    Q_PROPERTY(double position READ position NOTIFY progressChanged)
    Q_PROPERTY(double duration READ duration NOTIFY progressChanged)
    Q_PROPERTY(int volume READ volume NOTIFY playerStateChanged)
    Q_PROPERTY(bool muted READ muted NOTIFY playerStateChanged)
    Q_PROPERTY(int currentIndex READ currentIndex NOTIFY playerStateChanged)
    Q_PROPERTY(QVariantMap currentTrack READ currentTrack NOTIFY playerStateChanged)
    Q_PROPERTY(QString currentCoverUrl READ currentCoverUrl NOTIFY playerStateChanged)
    Q_PROPERTY(QVariantList queueItems READ queueItems NOTIFY queueChanged)

    // Lyrics
    Q_PROPERTY(bool hasLyrics READ hasLyrics NOTIFY lyricsChanged)
    Q_PROPERTY(bool lyricsSynced READ lyricsSynced NOTIFY lyricsChanged)
    Q_PROPERTY(QVariantList lyricsLines READ lyricsLines NOTIFY lyricsChanged)
    Q_PROPERTY(int activeLyricIndex READ activeLyricIndex NOTIFY activeLyricIndexChanged)

    // Library
    Q_PROPERTY(QVariantList libraryTracks READ libraryTracks NOTIFY libraryChanged)
    Q_PROPERTY(int libraryCount READ libraryCount NOTIFY libraryChanged)
    Q_PROPERTY(QString librarySortMode READ librarySortMode WRITE setLibrarySortMode NOTIFY librarySortModeChanged)
    Q_PROPERTY(bool libraryLoading READ libraryLoading NOTIFY libraryLoadingChanged)

    // Playlists
    Q_PROPERTY(QVariantList playlists READ playlists NOTIFY playlistsChanged)
    Q_PROPERTY(QVariantMap activePlaylist READ activePlaylist NOTIFY activePlaylistChanged)
    Q_PROPERTY(QVariantList activePlaylistTracks READ activePlaylistTracks NOTIFY activePlaylistChanged)
    Q_PROPERTY(bool playlistsLoading READ playlistsLoading NOTIFY playlistsLoadingChanged)

    // CD
    Q_PROPERTY(QVariantMap cdStatus READ cdStatus NOTIFY cdStatusChanged)
    Q_PROPERTY(QVariantList cdTracks READ cdTracks NOTIFY cdStatusChanged)
    Q_PROPERTY(QString cdCoverUrl READ cdCoverUrl NOTIFY cdStatusChanged)
    Q_PROPERTY(bool cdBusy READ cdBusy NOTIFY cdBusyChanged)

    // Appearance & Settings
    Q_PROPERTY(QVariantList backgrounds READ backgrounds NOTIFY backgroundsChanged)
    Q_PROPERTY(QString selectedBackground READ selectedBackground WRITE setSelectedBackground NOTIFY selectedBackgroundChanged)
    Q_PROPERTY(QString selectedBackgroundUrl READ selectedBackgroundUrl NOTIFY selectedBackgroundChanged)
    Q_PROPERTY(QString themeId READ themeId WRITE setThemeId NOTIFY themeIdChanged)

    // System
    Q_PROPERTY(QVariantMap sysInfo READ sysInfo NOTIFY sysInfoChanged)
    Q_PROPERTY(QVariantMap healthInfo READ healthInfo NOTIFY healthInfoChanged)

public:
    explicit MusicCenterController(const AppConfig &config, QObject *parent = nullptr);

    void start();

    QString serverUrl() const { return m_config.baseUrl(); }
    bool wsConnected() const { return m_wsConnected; }

    QString playerStatus() const { return m_playerStatus; }
    QString playerSource() const { return m_playerSource; }
    QString playMode() const { return m_playMode; }
    double position() const { return m_position; }
    double duration() const { return m_duration; }
    int volume() const { return m_volume; }
    bool muted() const { return m_muted; }
    int currentIndex() const { return m_currentIndex; }
    QVariantMap currentTrack() const { return m_currentTrack; }
    QString currentCoverUrl() const { return m_currentCoverUrl; }
    QVariantList queueItems() const { return m_queueItems; }

    bool hasLyrics() const { return !m_parsedLyrics.lines.isEmpty(); }
    bool lyricsSynced() const { return m_parsedLyrics.synced; }
    QVariantList lyricsLines() const { return m_lyricsLinesVariant; }
    int activeLyricIndex() const { return m_activeLyricIndex; }

    QVariantList libraryTracks() const { return m_sortedLibraryTracks; }
    int libraryCount() const { return static_cast<int>(m_rawLibraryTracks.size()); }
    QString librarySortMode() const { return m_librarySortMode; }
    void setLibrarySortMode(const QString &mode);
    bool libraryLoading() const { return m_libraryLoading; }

    QVariantList playlists() const { return m_playlists; }
    QVariantMap activePlaylist() const { return m_activePlaylist; }
    QVariantList activePlaylistTracks() const { return m_activePlaylistTracks; }
    bool playlistsLoading() const { return m_playlistsLoading; }

    QVariantMap cdStatus() const { return m_cdStatus; }
    QVariantList cdTracks() const { return m_cdTracks; }
    QString cdCoverUrl() const { return m_cdCoverUrl; }
    bool cdBusy() const { return m_cdBusy; }

    QVariantList backgrounds() const { return m_backgrounds; }
    QString selectedBackground() const { return m_selectedBackground; }
    void setSelectedBackground(const QString &fileName);
    QString selectedBackgroundUrl() const;
    QString themeId() const { return m_themeId; }
    void setThemeId(const QString &themeId);

    QVariantMap sysInfo() const { return m_sysInfo; }
    QVariantMap healthInfo() const { return m_healthInfo; }

    // Playback actions
    Q_INVOKABLE void playLibraryAt(int index);
    Q_INVOKABLE void playAllLibrary();
    Q_INVOKABLE void playPlaylistById(const QString &playlistId, int startIndex = 0);
    Q_INVOKABLE void playActivePlaylistAt(int index);
    Q_INVOKABLE void playCdTrackAt(int index);
    Q_INVOKABLE void playAllCd();
    Q_INVOKABLE void togglePlay();
    Q_INVOKABLE void nextTrack();
    Q_INVOKABLE void prevTrack();
    Q_INVOKABLE void stopPlay();
    Q_INVOKABLE void jumpToQueueIndex(int index);
    Q_INVOKABLE void seekTo(double seconds);
    Q_INVOKABLE void cyclePlayMode();
    Q_INVOKABLE void setPlayMode(const QString &mode);
    Q_INVOKABLE void setVolume(int vol);
    Q_INVOKABLE void stepVolume(int delta);
    Q_INVOKABLE void toggleMute();

    // Library & Playlist actions
    Q_INVOKABLE void refreshCurrentTrack();
    Q_INVOKABLE void refreshLibrary();
    Q_INVOKABLE void refreshPlaylists();
    Q_INVOKABLE void openPlaylist(const QString &playlistId);
    Q_INVOKABLE void closePlaylist();
    Q_INVOKABLE void addTrackToPlaylist(const QString &playlistId, const QString &hash);
    Q_INVOKABLE void removeTrackFromActivePlaylist(const QString &hash);

    // CD actions
    Q_INVOKABLE void refreshCd(bool forceRefresh = false);
    Q_INVOKABLE void ejectCd();

    // Background & System actions
    Q_INVOKABLE void refreshBackgrounds();
    Q_INVOKABLE void refreshSystemInfo();
    Q_INVOKABLE void refreshAll();
    Q_INVOKABLE void reconnectAndRefresh();

signals:
    void wsConnectedChanged();
    void playerStateChanged();
    void progressChanged();
    void queueChanged();
    void lyricsChanged();
    void activeLyricIndexChanged();
    void libraryChanged();
    void librarySortModeChanged();
    void libraryLoadingChanged();
    void playlistsChanged();
    void activePlaylistChanged();
    void playlistsLoadingChanged();
    void cdStatusChanged();
    void cdBusyChanged();
    void backgroundsChanged();
    void selectedBackgroundChanged();
    void themeIdChanged();
    void sysInfoChanged();
    void healthInfoChanged();
    void toastRequested(const QString &message, const QString &level);

private slots:
    void onWsConnectedChanged(bool connected);
    void onWsMessageReceived(const QJsonObject &msg);

private:
    void applyPlayerState(const QJsonObject &data);
    void applySyncMeta(const QJsonObject &data);
    void applyProgress(const QJsonObject &data);
    void applyCdStatus(const QJsonObject &data);
    void applyMusicUpsert(const QJsonObject &data);
    void applyMusicDeleted(const QJsonObject &data);
    void applyPlaylistUpsert(const QJsonObject &data);
    void applyPlaylistDeleted(const QJsonObject &data);
    void applyBackgroundCreated(const QJsonObject &data);
    void recordSyncRevision(const QJsonObject &msg);
    void rebuildSortedLibrary();
    void rebuildQueueItems();
    void syncCurrentCoverAndLyrics(bool forceLyricsReload = false);
    void updateActiveLyricIndex();
    QVariantMap enrichTrackMap(const QJsonObject &obj) const;

    AppConfig m_config;
    ApiClient m_api;
    PlayerWsClient m_ws;
    QSettings m_settings;
    QTimer m_sysRefreshTimer;

    bool m_wsConnected = false;
    bool m_hasConnectedOnce = false;
    qint64 m_lastSyncRevision = -1;

    // Player
    QString m_playerStatus = QStringLiteral("idle");
    QString m_playerSource;
    QString m_playMode = QStringLiteral("sequence");
    QJsonArray m_rawPlaylist;
    int m_currentIndex = -1;
    QVariantMap m_currentTrack;
    QString m_currentCoverUrl;
    double m_position = 0.0;
    double m_duration = 0.0;
    int m_volume = 50;
    bool m_muted = false;
    QVariantList m_queueItems;

    // Lyrics
    QString m_loadedLyricsFile;
    ParsedLyrics m_parsedLyrics;
    QVariantList m_lyricsLinesVariant;
    int m_activeLyricIndex = -1;

    // Library
    QVariantList m_rawLibraryTracks;
    QVariantList m_sortedLibraryTracks;
    QHash<QString, QVariantMap> m_libraryByHash;
    QString m_librarySortMode = QStringLiteral("recent");
    bool m_libraryLoading = false;

    // Playlists
    QVariantList m_playlists;
    QVariantMap m_activePlaylist;
    QVariantList m_activePlaylistTracks;
    bool m_playlistsLoading = false;

    // CD
    QVariantMap m_cdStatus;
    QVariantList m_cdTracks;
    QHash<int, QVariantMap> m_cdTracksByNum;
    QString m_cdCoverUrl;
    bool m_cdBusy = false;

    // Appearance
    QVariantList m_backgrounds;
    QString m_selectedBackground;
    QString m_themeId = QStringLiteral("light-indigo");

    // System
    QVariantMap m_sysInfo;
    QVariantMap m_healthInfo;
};
