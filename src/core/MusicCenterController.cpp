#include "MusicCenterController.h"

#include <QCollator>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonValue>
#include <algorithm>

MusicCenterController::MusicCenterController(const AppConfig &config, QObject *parent)
    : QObject(parent)
    , m_config(config)
    , m_api(config, this)
    , m_ws(this)
    , m_settings(QStringLiteral("MusicCenter"), QStringLiteral("MusicCenterGUI"))
{
    m_themeId = m_settings.value(QStringLiteral("appearance/themeId"), QStringLiteral("light-indigo")).toString();
    m_selectedBackground = m_settings.value(QStringLiteral("appearance/background"), QString()).toString();
    m_librarySortMode = m_settings.value(QStringLiteral("library/sortMode"), QStringLiteral("recent")).toString();

    connect(&m_ws, &PlayerWsClient::connectedChanged, this, &MusicCenterController::onWsConnectedChanged);
    connect(&m_ws, &PlayerWsClient::messageReceived, this, &MusicCenterController::onWsMessageReceived);
    connect(&m_ws, &PlayerWsClient::errorOccurred, this, [this](const QString &err) {
        emit toastRequested(err, QStringLiteral("error"));
    });

    m_sysRefreshTimer.setInterval(30000);
    connect(&m_sysRefreshTimer, &QTimer::timeout, this, &MusicCenterController::refreshSystemInfo);
}

void MusicCenterController::start()
{
    m_ws.connectToServer(m_config.wsUrl());
    refreshAll();
    m_sysRefreshTimer.start();
}

void MusicCenterController::setLibrarySortMode(const QString &mode)
{
    if (mode != QStringLiteral("recent") && mode != QStringLiteral("title") && mode != QStringLiteral("artist")) {
        return;
    }
    if (m_librarySortMode == mode) {
        return;
    }
    m_librarySortMode = mode;
    m_settings.setValue(QStringLiteral("library/sortMode"), m_librarySortMode);
    rebuildSortedLibrary();
    emit librarySortModeChanged();
    emit libraryChanged();
}

void MusicCenterController::setSelectedBackground(const QString &fileName)
{
    if (m_selectedBackground == fileName) {
        return;
    }
    m_selectedBackground = fileName;
    m_settings.setValue(QStringLiteral("appearance/background"), m_selectedBackground);
    emit selectedBackgroundChanged();
}

QString MusicCenterController::selectedBackgroundUrl() const
{
    return m_config.backgroundUrl(m_selectedBackground);
}

void MusicCenterController::setThemeId(const QString &themeId)
{
    if (m_themeId == themeId || themeId.trimmed().isEmpty()) {
        return;
    }
    m_themeId = themeId;
    m_settings.setValue(QStringLiteral("appearance/themeId"), m_themeId);
    emit themeIdChanged();
}

void MusicCenterController::playLibraryAt(int index)
{
    if (m_sortedLibraryTracks.isEmpty()) {
        return;
    }
    QJsonArray hashes;
    for (const QVariant &v : m_sortedLibraryTracks) {
        const QString h = v.toMap().value(QStringLiteral("hash")).toString();
        if (!h.isEmpty()) {
            hashes.append(h);
        }
    }
    if (hashes.isEmpty()) {
        return;
    }
    const int safeIndex = std::clamp(index, 0, static_cast<int>(hashes.size()) - 1);
    QJsonObject payload;
    payload.insert(QStringLiteral("action"), QStringLiteral("play"));
    payload.insert(QStringLiteral("source"), QStringLiteral("library"));
    payload.insert(QStringLiteral("playlist"), hashes);
    payload.insert(QStringLiteral("index"), safeIndex);
    m_ws.sendAction(payload);
}

void MusicCenterController::playAllLibrary()
{
    playLibraryAt(0);
}

void MusicCenterController::playPlaylistById(const QString &playlistId, int startIndex)
{
    for (const QVariant &v : m_playlists) {
        const QVariantMap pl = v.toMap();
        if (pl.value(QStringLiteral("id")).toString() == playlistId) {
            const QVariantList hashesList = pl.value(QStringLiteral("trackHashes")).toList();
            if (hashesList.isEmpty()) {
                emit toastRequested(QStringLiteral("该歌单暂无歌曲"), QStringLiteral("info"));
                return;
            }
            QJsonArray hashes;
            for (const QVariant &h : hashesList) {
                hashes.append(h.toString());
            }
            const int safeIndex = std::clamp(startIndex, 0, static_cast<int>(hashes.size()) - 1);
            QJsonObject payload;
            payload.insert(QStringLiteral("action"), QStringLiteral("play"));
            payload.insert(QStringLiteral("source"), QStringLiteral("library"));
            payload.insert(QStringLiteral("playlist"), hashes);
            payload.insert(QStringLiteral("index"), safeIndex);
            m_ws.sendAction(payload);
            return;
        }
    }
}

void MusicCenterController::playActivePlaylistAt(int index)
{
    if (m_activePlaylistTracks.isEmpty()) {
        return;
    }
    QJsonArray hashes;
    for (const QVariant &v : m_activePlaylistTracks) {
        const QString h = v.toMap().value(QStringLiteral("hash")).toString();
        if (!h.isEmpty()) {
            hashes.append(h);
        }
    }
    if (hashes.isEmpty()) {
        return;
    }
    const int safeIndex = std::clamp(index, 0, static_cast<int>(hashes.size()) - 1);
    QJsonObject payload;
    payload.insert(QStringLiteral("action"), QStringLiteral("play"));
    payload.insert(QStringLiteral("source"), QStringLiteral("library"));
    payload.insert(QStringLiteral("playlist"), hashes);
    payload.insert(QStringLiteral("index"), safeIndex);
    m_ws.sendAction(payload);
}

void MusicCenterController::playCdTrackAt(int index)
{
    if (m_cdTracks.isEmpty()) {
        emit toastRequested(QStringLiteral("未检测到可播放的 CD 音轨"), QStringLiteral("info"));
        return;
    }
    QJsonArray trackNums;
    for (const QVariant &v : m_cdTracks) {
        const int num = v.toMap().value(QStringLiteral("track")).toInt();
        if (num > 0) {
            trackNums.append(num);
        }
    }
    if (trackNums.isEmpty()) {
        return;
    }
    const int safeIndex = std::clamp(index, 0, static_cast<int>(trackNums.size()) - 1);
    QJsonObject payload;
    payload.insert(QStringLiteral("action"), QStringLiteral("play"));
    payload.insert(QStringLiteral("source"), QStringLiteral("cd"));
    payload.insert(QStringLiteral("playlist"), trackNums);
    payload.insert(QStringLiteral("index"), safeIndex);
    const QString activeDevice = m_cdStatus.value(QStringLiteral("activeDevice")).toString();
    if (!activeDevice.isEmpty()) {
        payload.insert(QStringLiteral("device"), activeDevice);
    }
    m_ws.sendAction(payload);
}

void MusicCenterController::playAllCd()
{
    playCdTrackAt(0);
}

void MusicCenterController::togglePlay()
{
    if (m_playerStatus == QStringLiteral("idle") && !m_sortedLibraryTracks.isEmpty()) {
        playAllLibrary();
        return;
    }
    m_ws.sendAction({{QStringLiteral("action"), QStringLiteral("toggle")}});
}

void MusicCenterController::nextTrack()
{
    m_ws.sendAction({{QStringLiteral("action"), QStringLiteral("next")}});
}

void MusicCenterController::prevTrack()
{
    m_ws.sendAction({{QStringLiteral("action"), QStringLiteral("prev")}});
}

void MusicCenterController::stopPlay()
{
    m_ws.sendAction({{QStringLiteral("action"), QStringLiteral("stop")}});
}

void MusicCenterController::jumpToQueueIndex(int index)
{
    if (index < 0 || index >= m_queueItems.size()) {
        return;
    }
    m_ws.sendAction({
        {QStringLiteral("action"), QStringLiteral("jump")},
        {QStringLiteral("index"), index},
    });
}

void MusicCenterController::seekTo(double seconds)
{
    const double clamped = std::max(0.0, seconds);
    m_position = clamped;
    emit progressChanged();
    updateActiveLyricIndex();
    m_ws.sendAction({
        {QStringLiteral("action"), QStringLiteral("seek")},
        {QStringLiteral("position"), clamped},
    });
}

void MusicCenterController::cyclePlayMode()
{
    static const QStringList modes = {
        QStringLiteral("sequence"),
        QStringLiteral("list_loop"),
        QStringLiteral("single_loop"),
        QStringLiteral("shuffle"),
        QStringLiteral("single_once"),
    };
    const int idx = modes.indexOf(m_playMode);
    const QString nextMode = modes.at((idx + 1) % modes.size());
    setPlayMode(nextMode);
}

void MusicCenterController::setPlayMode(const QString &mode)
{
    m_ws.sendAction({
        {QStringLiteral("action"), QStringLiteral("setMode")},
        {QStringLiteral("mode"), mode},
    });
}

void MusicCenterController::setVolume(int vol)
{
    const int clamped = std::clamp(vol, 0, 100);
    m_volume = clamped;
    if (clamped > 0 && m_muted) {
        m_muted = false;
    }
    emit playerStateChanged();
    m_ws.sendAction({
        {QStringLiteral("action"), QStringLiteral("setVolume")},
        {QStringLiteral("volume"), clamped},
    });
}

void MusicCenterController::stepVolume(int delta)
{
    setVolume(m_volume + delta);
}

void MusicCenterController::toggleMute()
{
    const bool nextMuted = !m_muted;
    m_muted = nextMuted;
    emit playerStateChanged();
    m_ws.sendAction({
        {QStringLiteral("action"), QStringLiteral("setMute")},
        {QStringLiteral("muted"), nextMuted},
    });
}

void MusicCenterController::refreshCurrentTrack()
{
    if (m_currentTrack.isEmpty()) {
        refreshLibrary();
        return;
    }

    if (m_playerSource == QStringLiteral("cd")) {
        refreshCd(true);
        emit toastRequested(QStringLiteral("已刷新 CD 信息"), QStringLiteral("info"));
        return;
    }

    const QString hash = m_currentTrack.value(QStringLiteral("hash")).toString();
    if (hash.isEmpty()) {
        refreshLibrary();
        return;
    }

    m_api.fetchMusicByHash(hash, [this, hash](bool ok, const QJsonDocument &doc, const QString &error) {
        if (!ok || !doc.isObject()) {
            emit toastRequested(QStringLiteral("刷新曲目信息失败: ") + error, QStringLiteral("error"));
            return;
        }
        const QVariantMap updated = enrichTrackMap(doc.object());
        m_libraryByHash.insert(hash, updated);

        // Update matching entry in raw library cache as well
        for (int i = 0; i < m_rawLibraryTracks.size(); ++i) {
            if (m_rawLibraryTracks.at(i).toMap().value(QStringLiteral("hash")).toString() == hash) {
                m_rawLibraryTracks[i] = updated;
                break;
            }
        }
        rebuildSortedLibrary();
        emit libraryChanged();

        if (m_currentTrack.value(QStringLiteral("hash")).toString() == hash) {
            QVariantMap merged = m_currentTrack;
            for (auto it = updated.constBegin(); it != updated.constEnd(); ++it) {
                merged.insert(it.key(), it.value());
            }
            if (!updated.contains(QStringLiteral("lrc"))) {
                merged.remove(QStringLiteral("lrc"));
            }
            if (!updated.contains(QStringLiteral("cover"))) {
                merged.remove(QStringLiteral("cover"));
            }
            m_currentTrack = merged;
            syncCurrentCoverAndLyrics(true);
            emit playerStateChanged();
            const bool hasLrc = !updated.value(QStringLiteral("lrc")).toString().isEmpty();
            emit toastRequested(hasLrc ? QStringLiteral("已刷新歌词与封面") : QStringLiteral("已刷新（该曲目暂无歌词）"),
                                hasLrc ? QStringLiteral("success") : QStringLiteral("info"));
        }
    });
}

void MusicCenterController::refreshLibrary()
{
    m_libraryLoading = true;
    emit libraryLoadingChanged();

    m_api.fetchMusic([this](bool ok, const QJsonDocument &doc, const QString &error) {
        m_libraryLoading = false;
        emit libraryLoadingChanged();

        if (!ok || !doc.isArray()) {
            emit toastRequested(QStringLiteral("加载曲库失败: ") + error, QStringLiteral("error"));
            return;
        }

        m_rawLibraryTracks.clear();
        m_libraryByHash.clear();
        const QJsonArray arr = doc.array();
        m_rawLibraryTracks.reserve(arr.size());
        for (const QJsonValue &val : arr) {
            if (!val.isObject()) {
                continue;
            }
            const QVariantMap item = enrichTrackMap(val.toObject());
            const QString hash = item.value(QStringLiteral("hash")).toString();
            if (!hash.isEmpty()) {
                m_libraryByHash.insert(hash, item);
            }
            m_rawLibraryTracks.append(item);
        }

        rebuildSortedLibrary();
        rebuildQueueItems();
        syncCurrentCoverAndLyrics(false);
        emit libraryChanged();
    });
}

void MusicCenterController::refreshPlaylists()
{
    m_playlistsLoading = true;
    emit playlistsLoadingChanged();

    m_api.fetchPlaylists([this](bool ok, const QJsonDocument &doc, const QString &error) {
        m_playlistsLoading = false;
        emit playlistsLoadingChanged();

        if (!ok || !doc.isArray()) {
            emit toastRequested(QStringLiteral("加载歌单失败: ") + error, QStringLiteral("error"));
            return;
        }

        m_playlists.clear();
        const QJsonArray arr = doc.array();
        for (const QJsonValue &val : arr) {
            if (!val.isObject()) {
                continue;
            }
            QVariantMap pl = val.toObject().toVariantMap();
            const QString coverFile = pl.value(QStringLiteral("cover")).toString();
            pl.insert(QStringLiteral("coverUrl"), m_config.coverUrl(coverFile));
            m_playlists.append(pl);
        }
        emit playlistsChanged();
    });
}

void MusicCenterController::openPlaylist(const QString &playlistId)
{
    if (playlistId.isEmpty()) {
        return;
    }
    m_playlistsLoading = true;
    emit playlistsLoadingChanged();

    m_api.fetchPlaylistDetail(playlistId, [this](bool ok, const QJsonDocument &doc, const QString &error) {
        m_playlistsLoading = false;
        emit playlistsLoadingChanged();

        if (!ok || !doc.isObject()) {
            emit toastRequested(QStringLiteral("加载歌单详情失败: ") + error, QStringLiteral("error"));
            return;
        }

        const QJsonObject obj = doc.object();
        QVariantMap detail = obj.toVariantMap();
        detail.insert(QStringLiteral("coverUrl"), m_config.coverUrl(obj.value(QStringLiteral("cover")).toString()));

        QVariantList tracks;
        const QJsonArray arr = obj.value(QStringLiteral("tracks")).toArray();
        tracks.reserve(arr.size());
        for (const QJsonValue &v : arr) {
            if (v.isObject()) {
                tracks.append(enrichTrackMap(v.toObject()));
            }
        }
        m_activePlaylist = detail;
        m_activePlaylistTracks = tracks;
        emit activePlaylistChanged();
    });
}

void MusicCenterController::closePlaylist()
{
    if (m_activePlaylist.isEmpty()) {
        return;
    }
    m_activePlaylist.clear();
    m_activePlaylistTracks.clear();
    emit activePlaylistChanged();
}

void MusicCenterController::addTrackToPlaylist(const QString &playlistId, const QString &hash)
{
    if (playlistId.isEmpty() || hash.isEmpty()) {
        return;
    }
    m_api.addTracksToPlaylist(playlistId, {hash}, [this, playlistId](bool ok, const QJsonDocument &, const QString &error) {
        if (!ok) {
            emit toastRequested(QStringLiteral("加入歌单失败: ") + error, QStringLiteral("error"));
            return;
        }
        emit toastRequested(QStringLiteral("已加入歌单"), QStringLiteral("success"));
        refreshPlaylists();
        if (m_activePlaylist.value(QStringLiteral("id")).toString() == playlistId) {
            openPlaylist(playlistId);
        }
    });
}

void MusicCenterController::removeTrackFromActivePlaylist(const QString &hash)
{
    const QString playlistId = m_activePlaylist.value(QStringLiteral("id")).toString();
    if (playlistId.isEmpty() || hash.isEmpty()) {
        return;
    }
    m_api.removeTrackFromPlaylist(playlistId, hash, [this](bool ok, const QJsonDocument &doc, const QString &error) {
        if (!ok || !doc.isObject()) {
            emit toastRequested(QStringLiteral("移出歌单失败: ") + error, QStringLiteral("error"));
            return;
        }
        const QJsonObject obj = doc.object();
        QVariantMap detail = obj.toVariantMap();
        detail.insert(QStringLiteral("coverUrl"), m_config.coverUrl(obj.value(QStringLiteral("cover")).toString()));

        QVariantList tracks;
        const QJsonArray arr = obj.value(QStringLiteral("tracks")).toArray();
        for (const QJsonValue &v : arr) {
            if (v.isObject()) {
                tracks.append(enrichTrackMap(v.toObject()));
            }
        }
        m_activePlaylist = detail;
        m_activePlaylistTracks = tracks;
        emit activePlaylistChanged();
        emit toastRequested(QStringLiteral("已从歌单移出"), QStringLiteral("info"));
        refreshPlaylists();
    });
}

void MusicCenterController::refreshCd(bool forceRefresh)
{
    m_cdBusy = true;
    emit cdBusyChanged();

    m_api.fetchCdStatus(forceRefresh, [this](bool ok, const QJsonDocument &doc, const QString &error) {
        m_cdBusy = false;
        emit cdBusyChanged();

        if (!ok || !doc.isObject()) {
            emit toastRequested(QStringLiteral("获取光驱状态失败: ") + error, QStringLiteral("error"));
            return;
        }
        applyCdStatus(doc.object());
    });
}

void MusicCenterController::ejectCd()
{
    m_cdBusy = true;
    emit cdBusyChanged();

    const QString device = m_cdStatus.value(QStringLiteral("activeDevice")).toString();
    m_api.ejectCd(device, [this](bool ok, const QJsonDocument &, const QString &error) {
        m_cdBusy = false;
        emit cdBusyChanged();

        if (!ok) {
            emit toastRequested(QStringLiteral("弹出光盘失败: ") + error, QStringLiteral("error"));
            return;
        }
        emit toastRequested(QStringLiteral("光盘已弹出"), QStringLiteral("success"));
        refreshCd(false);
    });
}

void MusicCenterController::refreshBackgrounds()
{
    m_api.fetchBackgrounds([this](bool ok, const QJsonDocument &doc, const QString &) {
        if (!ok || !doc.isArray()) {
            return;
        }
        m_backgrounds.clear();
        const QJsonArray arr = doc.array();
        bool foundSelected = m_selectedBackground.isEmpty();
        for (const QJsonValue &v : arr) {
            if (!v.isObject()) {
                continue;
            }
            QVariantMap item = v.toObject().toVariantMap();
            const QString fileName = item.value(QStringLiteral("fileName")).toString();
            item.insert(QStringLiteral("url"), m_config.backgroundUrl(fileName));
            if (fileName == m_selectedBackground) {
                foundSelected = true;
            }
            m_backgrounds.append(item);
        }
        emit backgroundsChanged();
        if (!foundSelected) {
            setSelectedBackground(QString());
        }
    });
}

void MusicCenterController::refreshSystemInfo()
{
    m_api.fetchSysInfo([this](bool ok, const QJsonDocument &doc, const QString &) {
        if (ok && doc.isObject()) {
            m_sysInfo = doc.object().toVariantMap();
            emit sysInfoChanged();
        }
    });
    m_api.fetchHealth([this](bool ok, const QJsonDocument &doc, const QString &) {
        if (ok && doc.isObject()) {
            m_healthInfo = doc.object().toVariantMap();
            emit healthInfoChanged();
        }
    });
}

void MusicCenterController::refreshAll()
{
    refreshLibrary();
    refreshPlaylists();
    refreshCd(false);
    refreshBackgrounds();
    refreshSystemInfo();
}

void MusicCenterController::reconnectAndRefresh()
{
    m_ws.reconnectNow();
    refreshAll();
    emit toastRequested(QStringLiteral("正在重新连接并同步数据…"), QStringLiteral("info"));
}

void MusicCenterController::onWsConnectedChanged(bool connected)
{
    if (m_wsConnected == connected) {
        return;
    }
    m_wsConnected = connected;
    emit wsConnectedChanged();
    if (connected) {
        if (m_hasConnectedOnce && m_lastSyncRevision < 0) {
            refreshAll();
        }
        m_hasConnectedOnce = true;
    }
}

void MusicCenterController::onWsMessageReceived(const QJsonObject &msg)
{
    const QString type = msg.value(QStringLiteral("type")).toString();
    if (type == QStringLiteral("state")) {
        applyPlayerState(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("sync_meta")) {
        applySyncMeta(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("progress")) {
        applyProgress(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("cd_status")) {
        applyCdStatus(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("music_created") || type == QStringLiteral("music_updated")) {
        recordSyncRevision(msg);
        applyMusicUpsert(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("music_deleted")) {
        recordSyncRevision(msg);
        applyMusicDeleted(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("playlist_created") || type == QStringLiteral("playlist_updated")) {
        recordSyncRevision(msg);
        applyPlaylistUpsert(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("playlist_deleted")) {
        recordSyncRevision(msg);
        applyPlaylistDeleted(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("background_created")) {
        recordSyncRevision(msg);
        applyBackgroundCreated(msg.value(QStringLiteral("data")).toObject());
    } else if (type == QStringLiteral("error")) {
        const QString errMsg = msg.value(QStringLiteral("message")).toString();
        if (!errMsg.isEmpty()) {
            emit toastRequested(errMsg, QStringLiteral("error"));
        }
    }
}

void MusicCenterController::applyPlayerState(const QJsonObject &data)
{
    m_playerStatus = data.value(QStringLiteral("status")).toString(QStringLiteral("idle"));
    m_playerSource = data.value(QStringLiteral("source")).toString();
    m_playMode = data.value(QStringLiteral("mode")).toString(QStringLiteral("sequence"));
    m_rawPlaylist = data.value(QStringLiteral("playlist")).toArray();
    m_currentIndex = data.value(QStringLiteral("currentIndex")).toInt(-1);
    m_volume = data.value(QStringLiteral("volume")).toInt(50);
    m_muted = data.value(QStringLiteral("muted")).toBool(false);
    m_position = data.value(QStringLiteral("position")).toDouble(0.0);
    m_duration = data.value(QStringLiteral("duration")).toDouble(0.0);

    const QJsonValue trackVal = data.value(QStringLiteral("currentTrack"));
    if (trackVal.isObject()) {
        m_currentTrack = enrichTrackMap(trackVal.toObject());
    } else {
        m_currentTrack.clear();
    }

    rebuildQueueItems();
    syncCurrentCoverAndLyrics(false);
    emit playerStateChanged();
    emit progressChanged();
    updateActiveLyricIndex();
}

void MusicCenterController::recordSyncRevision(const QJsonObject &msg)
{
    const QJsonValue revVal = msg.value(QStringLiteral("revision"));
    if (revVal.isDouble()) {
        m_lastSyncRevision = static_cast<qint64>(revVal.toDouble());
    }
}

void MusicCenterController::applySyncMeta(const QJsonObject &data)
{
    const QJsonValue revVal = data.value(QStringLiteral("revision"));
    if (!revVal.isDouble()) {
        return;
    }
    const qint64 revision = static_cast<qint64>(revVal.toDouble());
    const qint64 prev = m_lastSyncRevision;
    m_lastSyncRevision = revision;
    if (prev >= 0 && prev != revision) {
        refreshAll();
    }
}

void MusicCenterController::applyMusicUpsert(const QJsonObject &data)
{
    const QString hash = data.value(QStringLiteral("hash")).toString();
    if (hash.isEmpty()) {
        return;
    }

    const QVariantMap item = enrichTrackMap(data);
    m_libraryByHash.insert(hash, item);

    bool found = false;
    for (int i = 0; i < m_rawLibraryTracks.size(); ++i) {
        if (m_rawLibraryTracks.at(i).toMap().value(QStringLiteral("hash")).toString() == hash) {
            m_rawLibraryTracks[i] = item;
            found = true;
            break;
        }
    }
    if (!found) {
        m_rawLibraryTracks.prepend(item);
    }

    rebuildSortedLibrary();
    rebuildQueueItems();
    emit libraryChanged();

    if (m_playerSource == QStringLiteral("library") &&
        m_currentTrack.value(QStringLiteral("hash")).toString() == hash) {
        QVariantMap merged = m_currentTrack;
        for (auto it = item.constBegin(); it != item.constEnd(); ++it) {
            merged.insert(it.key(), it.value());
        }
        if (!item.contains(QStringLiteral("lrc"))) {
            merged.remove(QStringLiteral("lrc"));
        }
        if (!item.contains(QStringLiteral("cover"))) {
            merged.remove(QStringLiteral("cover"));
        }
        m_currentTrack = merged;
        syncCurrentCoverAndLyrics(false);
        emit playerStateChanged();
    }

    bool activeChanged = false;
    for (int i = 0; i < m_activePlaylistTracks.size(); ++i) {
        if (m_activePlaylistTracks.at(i).toMap().value(QStringLiteral("hash")).toString() == hash) {
            m_activePlaylistTracks[i] = item;
            activeChanged = true;
        }
    }
    if (activeChanged) {
        emit activePlaylistChanged();
    }
}

void MusicCenterController::applyMusicDeleted(const QJsonObject &data)
{
    const QString hash = data.value(QStringLiteral("hash")).toString();
    if (hash.isEmpty()) {
        return;
    }

    m_libraryByHash.remove(hash);
    bool removed = false;
    for (int i = m_rawLibraryTracks.size() - 1; i >= 0; --i) {
        if (m_rawLibraryTracks.at(i).toMap().value(QStringLiteral("hash")).toString() == hash) {
            m_rawLibraryTracks.removeAt(i);
            removed = true;
        }
    }

    if (removed) {
        rebuildSortedLibrary();
        rebuildQueueItems();
        emit libraryChanged();
    }
}

void MusicCenterController::applyPlaylistUpsert(const QJsonObject &data)
{
    const QString id = data.value(QStringLiteral("id")).toString();
    if (id.isEmpty()) {
        return;
    }

    QVariantMap summary = data.toVariantMap();
    summary.remove(QStringLiteral("tracks"));
    const QString coverFile = data.value(QStringLiteral("cover")).toString();
    summary.insert(QStringLiteral("coverUrl"), m_config.coverUrl(coverFile));

    bool found = false;
    for (int i = 0; i < m_playlists.size(); ++i) {
        if (m_playlists.at(i).toMap().value(QStringLiteral("id")).toString() == id) {
            m_playlists[i] = summary;
            found = true;
            break;
        }
    }
    if (!found) {
        m_playlists.prepend(summary);
    }
    emit playlistsChanged();

    if (m_activePlaylist.value(QStringLiteral("id")).toString() == id) {
        QVariantMap detail = data.toVariantMap();
        detail.insert(QStringLiteral("coverUrl"), m_config.coverUrl(coverFile));

        QVariantList tracks;
        const QJsonArray arr = data.value(QStringLiteral("tracks")).toArray();
        tracks.reserve(arr.size());
        for (const QJsonValue &v : arr) {
            if (v.isObject()) {
                tracks.append(enrichTrackMap(v.toObject()));
            }
        }
        m_activePlaylist = detail;
        m_activePlaylistTracks = tracks;
        emit activePlaylistChanged();
    }
}

void MusicCenterController::applyPlaylistDeleted(const QJsonObject &data)
{
    const QString id = data.value(QStringLiteral("id")).toString();
    if (id.isEmpty()) {
        return;
    }

    bool removed = false;
    for (int i = m_playlists.size() - 1; i >= 0; --i) {
        if (m_playlists.at(i).toMap().value(QStringLiteral("id")).toString() == id) {
            m_playlists.removeAt(i);
            removed = true;
        }
    }
    if (removed) {
        emit playlistsChanged();
    }

    if (m_activePlaylist.value(QStringLiteral("id")).toString() == id) {
        m_activePlaylist.clear();
        m_activePlaylistTracks.clear();
        emit activePlaylistChanged();
    }
}

void MusicCenterController::applyBackgroundCreated(const QJsonObject &data)
{
    const QString fileName = data.value(QStringLiteral("fileName")).toString();
    if (fileName.isEmpty()) {
        return;
    }

    QVariantMap item = data.toVariantMap();
    item.insert(QStringLiteral("url"), m_config.backgroundUrl(fileName));

    bool found = false;
    for (int i = 0; i < m_backgrounds.size(); ++i) {
        if (m_backgrounds.at(i).toMap().value(QStringLiteral("fileName")).toString() == fileName) {
            m_backgrounds[i] = item;
            found = true;
            break;
        }
    }
    if (!found) {
        m_backgrounds.prepend(item);
    }
    emit backgroundsChanged();
}

void MusicCenterController::applyProgress(const QJsonObject &data)
{
    m_position = data.value(QStringLiteral("position")).toDouble(m_position);
    if (data.contains(QStringLiteral("duration"))) {
        m_duration = data.value(QStringLiteral("duration")).toDouble(m_duration);
    }
    emit progressChanged();
    updateActiveLyricIndex();
}

void MusicCenterController::applyCdStatus(const QJsonObject &data)
{
    m_cdStatus = data.toVariantMap();
    m_cdCoverUrl = m_config.coverUrl(data.value(QStringLiteral("cover")).toString());

    m_cdTracks.clear();
    m_cdTracksByNum.clear();
    const QJsonArray arr = data.value(QStringLiteral("tracks")).toArray();
    m_cdTracks.reserve(arr.size());
    for (const QJsonValue &v : arr) {
        if (!v.isObject()) {
            continue;
        }
        QVariantMap item = v.toObject().toVariantMap();
        item.insert(QStringLiteral("coverUrl"), m_cdCoverUrl);
        const int trackNum = item.value(QStringLiteral("track")).toInt();
        if (trackNum > 0) {
            m_cdTracksByNum.insert(trackNum, item);
        }
        m_cdTracks.append(item);
    }

    emit cdStatusChanged();
    if (m_playerSource == QStringLiteral("cd")) {
        rebuildQueueItems();
        syncCurrentCoverAndLyrics(false);
        emit playerStateChanged();
    }
}

void MusicCenterController::rebuildSortedLibrary()
{
    m_sortedLibraryTracks = m_rawLibraryTracks;
    if (m_librarySortMode == QStringLiteral("recent")) {
        return;
    }

    QCollator collator;
    collator.setNumericMode(true);
    collator.setCaseSensitivity(Qt::CaseInsensitive);

    if (m_librarySortMode == QStringLiteral("title")) {
        std::stable_sort(m_sortedLibraryTracks.begin(), m_sortedLibraryTracks.end(),
                         [&collator](const QVariant &a, const QVariant &b) {
                             return collator.compare(a.toMap().value(QStringLiteral("title")).toString(),
                                                     b.toMap().value(QStringLiteral("title")).toString()) < 0;
                         });
    } else if (m_librarySortMode == QStringLiteral("artist")) {
        std::stable_sort(m_sortedLibraryTracks.begin(), m_sortedLibraryTracks.end(),
                         [&collator](const QVariant &a, const QVariant &b) {
                             const QVariantMap ma = a.toMap();
                             const QVariantMap mb = b.toMap();
                             const QString aa = ma.value(QStringLiteral("artist")).toString();
                             const QString ab = mb.value(QStringLiteral("artist")).toString();
                             if (aa.isEmpty() != ab.isEmpty()) {
                                 return !aa.isEmpty();
                             }
                             const int cmp = collator.compare(aa, ab);
                             if (cmp != 0) {
                                 return cmp < 0;
                             }
                             return collator.compare(ma.value(QStringLiteral("title")).toString(),
                                                     mb.value(QStringLiteral("title")).toString()) < 0;
                         });
    }
}

void MusicCenterController::rebuildQueueItems()
{
    m_queueItems.clear();
    m_queueItems.reserve(m_rawPlaylist.size());

    for (int i = 0; i < m_rawPlaylist.size(); ++i) {
        const QJsonValue val = m_rawPlaylist.at(i);
        QVariantMap entry;
        entry.insert(QStringLiteral("queueIndex"), i);

        if (m_playerSource == QStringLiteral("cd")) {
            const int trackNum = val.toInt();
            if (m_cdTracksByNum.contains(trackNum)) {
                entry = m_cdTracksByNum.value(trackNum);
                entry.insert(QStringLiteral("queueIndex"), i);
            } else {
                entry.insert(QStringLiteral("title"), QStringLiteral("Track %1").arg(trackNum));
                entry.insert(QStringLiteral("artist"), m_cdStatus.value(QStringLiteral("artist")).toString());
                entry.insert(QStringLiteral("album"), m_cdStatus.value(QStringLiteral("album")).toString());
                entry.insert(QStringLiteral("duration"), 0.0);
                entry.insert(QStringLiteral("coverUrl"), m_cdCoverUrl);
            }
            entry.insert(QStringLiteral("source"), QStringLiteral("cd"));
        } else {
            const QString hash = val.toString();
            if (m_libraryByHash.contains(hash)) {
                entry = m_libraryByHash.value(hash);
                entry.insert(QStringLiteral("queueIndex"), i);
            } else {
                entry.insert(QStringLiteral("hash"), hash);
                entry.insert(QStringLiteral("title"), hash.left(12));
                entry.insert(QStringLiteral("duration"), 0.0);
            }
            entry.insert(QStringLiteral("source"), QStringLiteral("library"));
        }
        m_queueItems.append(entry);
    }
    emit queueChanged();
}

void MusicCenterController::syncCurrentCoverAndLyrics(bool forceLyricsReload)
{
    QString coverFile;
    QString lrcFile;

    if (!m_currentTrack.isEmpty()) {
        if (m_playerSource == QStringLiteral("cd")) {
            coverFile = m_currentTrack.value(QStringLiteral("cover")).toString();
            if (coverFile.isEmpty()) {
                coverFile = m_cdStatus.value(QStringLiteral("cover")).toString();
            }
        } else {
            const QString hash = m_currentTrack.value(QStringLiteral("hash")).toString();
            coverFile = m_currentTrack.value(QStringLiteral("cover")).toString();
            lrcFile = m_currentTrack.value(QStringLiteral("lrc")).toString();
            if (m_libraryByHash.contains(hash)) {
                const QVariantMap libItem = m_libraryByHash.value(hash);
                if (coverFile.isEmpty()) {
                    coverFile = libItem.value(QStringLiteral("cover")).toString();
                }
                if (lrcFile.isEmpty()) {
                    lrcFile = libItem.value(QStringLiteral("lrc")).toString();
                }
            }
        }
    }

    const QString nextCoverUrl = m_config.coverUrl(coverFile);
    if (m_currentCoverUrl != nextCoverUrl) {
        m_currentCoverUrl = nextCoverUrl;
    }

    if (!forceLyricsReload && lrcFile == m_loadedLyricsFile) {
        return;
    }

    m_loadedLyricsFile = lrcFile;
    if (lrcFile.isEmpty()) {
        m_parsedLyrics = {};
        m_lyricsLinesVariant.clear();
        m_activeLyricIndex = -1;
        emit lyricsChanged();
        emit activeLyricIndexChanged();
        return;
    }

    const QString targetFile = lrcFile;
    m_api.fetchLyrics(targetFile, [this, targetFile](bool ok, const QString &text, const QString &) {
        if (m_loadedLyricsFile != targetFile) {
            return;
        }
        if (!ok) {
            m_parsedLyrics = {};
            m_lyricsLinesVariant.clear();
            m_activeLyricIndex = -1;
            emit lyricsChanged();
            emit activeLyricIndexChanged();
            return;
        }
        m_parsedLyrics = LrcParser::parse(text);
        m_lyricsLinesVariant = LrcParser::toVariantList(m_parsedLyrics.lines);
        emit lyricsChanged();
        updateActiveLyricIndex();
    });
}

void MusicCenterController::updateActiveLyricIndex()
{
    int nextIdx = -1;
    if (m_parsedLyrics.synced && !m_parsedLyrics.lines.isEmpty()) {
        nextIdx = LrcParser::findActiveLineIndex(m_parsedLyrics.lines, m_position);
    }
    if (m_activeLyricIndex != nextIdx) {
        m_activeLyricIndex = nextIdx;
        emit activeLyricIndexChanged();
    }
}

QVariantMap MusicCenterController::enrichTrackMap(const QJsonObject &obj) const
{
    QVariantMap item = obj.toVariantMap();
    const QString coverFile = obj.value(QStringLiteral("cover")).toString();
    item.insert(QStringLiteral("coverUrl"), m_config.coverUrl(coverFile));
    return item;
}
