import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    signal addToPlaylistRequested(string hash, string title)

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(16)
        anchors.topMargin: Theme.dp(4)
        anchors.bottomMargin: Theme.dp(6)
        spacing: Theme.dp(10)

        // Header toolbar
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.dp(8)

            Text {
                text: "共 " + Backend.libraryCount + " 首"
                font.pixelSize: Theme.dp(14)
                font.weight: Font.DemiBold
                color: Theme.textSecondary
            }

            // Sort pills (zero text input)
            Row {
                spacing: Theme.dp(6)

                TouchButton {
                    text: "最近添加"
                    variant: Backend.librarySortMode === "recent" ? "soft" : "glass"
                    active: Backend.librarySortMode === "recent"
                    implicitHeight: Theme.dp(42)
                    fontSize: Theme.dp(13)
                    onClicked: Backend.librarySortMode = "recent"
                }

                TouchButton {
                    text: "标题"
                    variant: Backend.librarySortMode === "title" ? "soft" : "glass"
                    active: Backend.librarySortMode === "title"
                    implicitHeight: Theme.dp(42)
                    fontSize: Theme.dp(13)
                    onClicked: Backend.librarySortMode = "title"
                }

                TouchButton {
                    text: "歌手"
                    variant: Backend.librarySortMode === "artist" ? "soft" : "glass"
                    active: Backend.librarySortMode === "artist"
                    implicitHeight: Theme.dp(42)
                    fontSize: Theme.dp(13)
                    onClicked: Backend.librarySortMode = "artist"
                }
            }

            Item { Layout.fillWidth: true }

            TouchButton {
                iconName: "play"
                text: "播放全部"
                variant: "primary"
                implicitHeight: Theme.dp(44)
                iconSize: Theme.dp(16)
                fontSize: Theme.dp(13)
                enabled: Backend.libraryCount > 0
                onClicked: Backend.playAllLibrary()
            }

            TouchButton {
                iconName: "refresh-cw"
                circular: true
                variant: "glass"
                implicitWidth: Theme.dp(44)
                implicitHeight: Theme.dp(44)
                iconSize: Theme.dp(18)
                onClicked: Backend.refreshLibrary()
            }
        }

        // Track list
        GlassCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.dp(18)
            clip: true

            ListView {
                id: trackList
                anchors.fill: parent
                anchors.margins: Theme.dp(8)
                clip: true
                spacing: Theme.dp(6)
                model: Backend.libraryTracks
                flickDeceleration: 1800 * Theme.uiScale
                maximumFlickVelocity: 2600 * Theme.uiScale

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool isPlayingTrack: Backend.playerSource === "library" && Backend.currentTrack.hash === modelData.hash

                    width: trackList.width
                    height: Theme.dp(64)
                    radius: Theme.dp(14)
                    color: isPlayingTrack ? Theme.accentSoftStrong : (rowArea.pressed ? Theme.accentSoft : Theme.glassBgSubtle)
                    border.width: isPlayingTrack ? Math.max(1, Theme.dp(1.2)) : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.dp(10)
                        anchors.rightMargin: Theme.dp(10)
                        spacing: Theme.dp(12)

                        // Cover thumbnail
                        Rectangle {
                            Layout.preferredWidth: Theme.dp(46)
                            Layout.preferredHeight: Theme.dp(46)
                            radius: Theme.dp(10)
                            color: Theme.accentSoft
                            clip: true

                            RoundedImage {
                                id: thumb
                                anchors.fill: parent
                                radius: Theme.dp(10)
                                source: modelData.coverUrl || ""
                            }

                            SvgIcon {
                                anchors.centerIn: parent
                                name: "music"
                                size: Theme.dp(20)
                                color: Theme.accent
                                visible: thumb.status !== Image.Ready
                            }
                        }

                        // Title + Artist · Album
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

                        // Quality badge (format + bitrate)
                        Rectangle {
                            implicitWidth: qualText.implicitWidth + Theme.dp(14)
                            implicitHeight: Theme.dp(24)
                            radius: height / 2
                            color: Theme.glassBgStrong
                            border.color: Theme.borderSubtle
                            border.width: Math.max(1, Theme.dp(1))

                            Text {
                                id: qualText
                                anchors.centerIn: parent
                                text: Theme.formatQuality(modelData.ext, modelData.bitrate)
                                font.pixelSize: Theme.dp(11)
                                font.weight: Font.Medium
                                color: Theme.textSecondary
                            }
                        }

                        // Duration
                        Text {
                            text: Theme.formatTime(modelData.duration)
                            font.pixelSize: Theme.dp(12)
                            color: Theme.textMuted
                            Layout.preferredWidth: Theme.dp(42)
                            horizontalAlignment: Text.AlignRight
                        }

                        // Add to playlist button
                        TouchButton {
                            iconName: "plus"
                            circular: true
                            variant: "soft"
                            implicitWidth: Theme.dp(42)
                            implicitHeight: Theme.dp(42)
                            iconSize: Theme.dp(18)
                            z: 2
                            onClicked: root.addToPlaylistRequested(modelData.hash, modelData.title || "未知曲目")
                        }
                    }

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        anchors.rightMargin: Theme.dp(56)
                        onClicked: Backend.playLibraryAt(index)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: Backend.libraryCount === 0 && !Backend.libraryLoading
                    text: "曲库为空，请在 Web 端上传音乐"
                    font.pixelSize: Theme.dp(15)
                    color: Theme.textMuted
                }
            }
        }
    }
}
