import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    readonly property bool inDetail: Backend.activePlaylist && Object.keys(Backend.activePlaylist).length > 0

    // Overview: Playlists Grid
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(16)
        anchors.topMargin: Theme.dp(4)
        anchors.bottomMargin: Theme.dp(6)
        spacing: Theme.dp(10)
        visible: !root.inDetail

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "共 " + Backend.playlists.length + " 个歌单"
                font.pixelSize: Theme.dp(14)
                font.weight: Font.DemiBold
                color: Theme.textSecondary
            }

            Item { Layout.fillWidth: true }

            TouchButton {
                iconName: "refresh-cw"
                text: "刷新"
                variant: "glass"
                implicitHeight: Theme.dp(42)
                iconSize: Theme.dp(16)
                fontSize: Theme.dp(13)
                onClicked: Backend.refreshPlaylists()
            }
        }

        GridView {
            id: plGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: Math.floor(width / 2)
            cellHeight: Theme.dp(116)
            model: Backend.playlists
            flickDeceleration: 1800 * Theme.uiScale
            maximumFlickVelocity: 2400 * Theme.uiScale

            delegate: Item {
                required property var modelData
                width: plGrid.cellWidth
                height: plGrid.cellHeight

                GlassCard {
                    anchors.fill: parent
                    anchors.margins: Theme.dp(6)
                    radius: Theme.dp(18)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.dp(12)
                        spacing: Theme.dp(12)

                        Rectangle {
                            Layout.preferredWidth: Theme.dp(76)
                            Layout.preferredHeight: Theme.dp(76)
                            radius: Theme.dp(14)
                            color: Theme.accentSoft
                            clip: true

                            RoundedImage {
                                id: plCover
                                anchors.fill: parent
                                radius: Theme.dp(14)
                                source: modelData.coverUrl || ""
                            }

                            SvgIcon {
                                anchors.centerIn: parent
                                name: "list-music"
                                size: Theme.dp(30)
                                color: Theme.accent
                                visible: plCover.status !== Image.Ready
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.dp(4)

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name || "未命名歌单"
                                font.pixelSize: Theme.dp(16)
                                font.weight: Font.Bold
                                color: Theme.textPrimary
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: (modelData.trackCount || 0) + " 首歌曲"
                                font.pixelSize: Theme.dp(13)
                                color: Theme.textSecondary
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: (modelData.description || "").length > 0
                                text: modelData.description || ""
                                font.pixelSize: Theme.dp(11)
                                color: Theme.textMuted
                                elide: Text.ElideRight
                            }
                        }

                        TouchButton {
                            iconName: "play"
                            circular: true
                            variant: "primary"
                            implicitWidth: Theme.dp(48)
                            implicitHeight: Theme.dp(48)
                            iconSize: Theme.dp(20)
                            z: 2
                            onClicked: Backend.playPlaylistById(modelData.id, 0)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.rightMargin: Theme.dp(68)
                        onClicked: Backend.openPlaylist(modelData.id)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: Backend.playlists.length === 0 && !Backend.playlistsLoading
                text: "暂无歌单，可在 Web 端创建歌单后在此点播"
                font.pixelSize: Theme.dp(15)
                color: Theme.textMuted
            }
        }
    }

    // Detail: Active Playlist Tracks
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(16)
        anchors.topMargin: Theme.dp(4)
        anchors.bottomMargin: Theme.dp(6)
        spacing: Theme.dp(10)
        visible: root.inDetail

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.dp(10)

            TouchButton {
                iconName: "chevron-left"
                text: "返回歌单"
                variant: "glass"
                implicitHeight: Theme.dp(44)
                iconSize: Theme.dp(18)
                fontSize: Theme.dp(13)
                onClicked: Backend.closePlaylist()
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.dp(1)

                Text {
                    Layout.fillWidth: true
                    text: Backend.activePlaylist.name || ""
                    font.pixelSize: Theme.dp(17)
                    font.weight: Font.Bold
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                }

                Text {
                    text: Backend.activePlaylistTracks.length + " 首歌曲"
                    font.pixelSize: Theme.dp(12)
                    color: Theme.textMuted
                }
            }

            TouchButton {
                iconName: "play"
                text: "播放全部"
                variant: "primary"
                implicitHeight: Theme.dp(44)
                iconSize: Theme.dp(16)
                fontSize: Theme.dp(13)
                enabled: Backend.activePlaylistTracks.length > 0
                onClicked: Backend.playActivePlaylistAt(0)
            }
        }

        GlassCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.dp(18)
            clip: true

            ListView {
                id: detailList
                anchors.fill: parent
                anchors.margins: Theme.dp(8)
                clip: true
                spacing: Theme.dp(6)
                model: Backend.activePlaylistTracks
                flickDeceleration: 1800 * Theme.uiScale
                maximumFlickVelocity: 2600 * Theme.uiScale

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool isPlayingTrack: Backend.playerSource === "library" && Backend.currentTrack.hash === modelData.hash

                    width: detailList.width
                    height: Theme.dp(64)
                    radius: Theme.dp(14)
                    color: isPlayingTrack ? Theme.accentSoftStrong : (detailRowTap.pressed ? Theme.accentSoft : Theme.glassBgSubtle)
                    border.width: isPlayingTrack ? Math.max(1, Theme.dp(1.2)) : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.dp(10)
                        anchors.rightMargin: Theme.dp(10)
                        spacing: Theme.dp(12)

                        Rectangle {
                            Layout.preferredWidth: Theme.dp(46)
                            Layout.preferredHeight: Theme.dp(46)
                            radius: Theme.dp(10)
                            color: Theme.accentSoft
                            clip: true

                            RoundedImage {
                                id: plThumb
                                anchors.fill: parent
                                radius: Theme.dp(10)
                                source: modelData.coverUrl || ""
                            }

                            SvgIcon {
                                anchors.centerIn: parent
                                name: "music"
                                size: Theme.dp(20)
                                color: Theme.accent
                                visible: plThumb.status !== Image.Ready
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.dp(3)

                            Text {
                                Layout.fillWidth: true
                                text: modelData.title || "未知曲目"
                                font.pixelSize: Theme.dp(15)
                                font.weight: isPlayingTrack ? Font.Bold : Font.DemiBold
                                color: isPlayingTrack ? Theme.accent : Theme.textPrimary
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: Theme.formatSubtitle(modelData.artist, modelData.album)
                                font.pixelSize: Theme.dp(12)
                                color: Theme.textMuted
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: detailQualText.implicitWidth + Theme.dp(14)
                            implicitHeight: Theme.dp(24)
                            radius: height / 2
                            color: Theme.glassBgStrong
                            border.color: Theme.borderSubtle
                            border.width: Math.max(1, Theme.dp(1))

                            Text {
                                id: detailQualText
                                anchors.centerIn: parent
                                text: Theme.formatQuality(modelData.ext, modelData.bitrate)
                                font.pixelSize: Theme.dp(11)
                                font.weight: Font.Medium
                                color: Theme.textSecondary
                            }
                        }

                        Text {
                            text: Theme.formatTime(modelData.duration)
                            font.pixelSize: Theme.dp(12)
                            color: Theme.textMuted
                            Layout.preferredWidth: Theme.dp(42)
                            horizontalAlignment: Text.AlignRight
                        }

                        // Remove from playlist (safe: does not delete audio file)
                        TouchButton {
                            iconName: "trash-2"
                            circular: true
                            variant: "danger"
                            implicitWidth: Theme.dp(42)
                            implicitHeight: Theme.dp(42)
                            iconSize: Theme.dp(17)
                            z: 2
                            onClicked: Backend.removeTrackFromActivePlaylist(modelData.hash)
                        }
                    }

                    MouseArea {
                        id: detailRowTap
                        anchors.fill: parent
                        anchors.rightMargin: Theme.dp(56)
                        onClicked: Backend.playActivePlaylistAt(index)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: Backend.activePlaylistTracks.length === 0
                    text: "该歌单暂无歌曲，可在曲库页点击 + 添加"
                    font.pixelSize: Theme.dp(14)
                    color: Theme.textMuted
                }
            }
        }
    }
}
