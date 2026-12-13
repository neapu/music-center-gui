import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    signal openVolume()
    signal openQueue()

    readonly property bool sliderDragging: progressSlider.dragging
    readonly property var track: Backend.currentTrack
    readonly property bool hasTrack: track && Object.keys(track).length > 0
    readonly property real effectiveDuration: Backend.duration > 0 ? Backend.duration : (hasTrack ? (track.duration || 0) : 0)

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(18)
        anchors.rightMargin: Theme.dp(18)
        anchors.topMargin: Theme.dp(6)
        anchors.bottomMargin: Theme.dp(14)
        spacing: Theme.dp(12)

        // Upper split: Left Cover+Info | Right Synced Lyrics
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.dp(16)

            // Left column: Album Art & Track Meta
            GlassCard {
                id: leftCard
                Layout.preferredWidth: Theme.dp(292)
                Layout.fillHeight: true
                radius: Theme.dp(20)
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.dp(12)
                    spacing: Theme.dp(6)

                    Item { Layout.fillHeight: true }

                    // Album Art (scales dynamically to fit card height without overflow)
                    Rectangle {
                        readonly property real artSize: Math.min(Theme.dp(136), Math.max(Theme.dp(96), leftCard.height - Theme.dp(126)))
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: artSize
                        Layout.preferredHeight: artSize
                        radius: Theme.dp(16)
                        color: Theme.accentSoft
                        border.color: Theme.glassBorder
                        border.width: Math.max(1, Theme.dp(1.5))
                        clip: true

                        RoundedImage {
                            id: coverImg
                            anchors.fill: parent
                            anchors.margins: Math.max(1, Theme.dp(1.5))
                            radius: Math.max(0, Theme.dp(16) - Math.max(1, Theme.dp(1.5)))
                            source: Backend.currentCoverUrl
                        }

                        SvgIcon {
                            anchors.centerIn: parent
                            name: Backend.playerSource === "cd" ? "disc" : "music"
                            size: Math.round(parent.width * 0.38)
                            color: Theme.accent
                            visible: coverImg.status !== Image.Ready
                        }
                    }

                    // Title
                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.dp(2)
                        horizontalAlignment: Text.AlignHCenter
                        text: {
                            if (!root.hasTrack) return "暂未播放曲目"
                            return root.track.title || (root.track.source === "cd" ? ("Track " + root.track.track) : "未知曲目")
                        }
                        font.pixelSize: Theme.dp(18)
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                    }

                    // Artist · Album
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.hasTrack ? Theme.formatSubtitle(root.track.artist, root.track.album) : "向左滑动浏览曲库、歌单或 CD"
                        font.pixelSize: Theme.dp(12)
                        color: Theme.textSecondary
                        elide: Text.ElideRight
                    }

                    // Quality Badge
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: Theme.dp(2)
                        visible: root.hasTrack
                        implicitWidth: badgeText.implicitWidth + Theme.dp(16)
                        implicitHeight: Theme.dp(22)
                        radius: height / 2
                        color: Theme.accentSoft

                        Text {
                            id: badgeText
                            anchors.centerIn: parent
                            text: {
                                if (!root.hasTrack) return ""
                                if (root.track.source === "cd") return "CDDA · Track " + root.track.track
                                return Theme.formatQuality(root.track.ext, root.track.bitrate) || "AUDIO"
                            }
                            font.pixelSize: Theme.dp(11)
                            font.weight: Font.DemiBold
                            color: Theme.accent
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            // Right column: Synced Lyrics
            GlassCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.dp(20)
                clip: true

                ListView {
                    id: lyricsList
                    anchors.fill: parent
                    anchors.margins: Theme.dp(14)
                    clip: true
                    spacing: Theme.dp(10)
                    model: Backend.lyricsLines
                    visible: Backend.hasLyrics
                    flickDeceleration: 1800 * Theme.uiScale
                    maximumFlickVelocity: 2400 * Theme.uiScale

                    header: Item { width: 1; height: lyricsList.height * 0.36 }
                    footer: Item { width: 1; height: lyricsList.height * 0.36 }

                    Connections {
                        target: Backend
                        function onActiveLyricIndexChanged() {
                            if (Backend.activeLyricIndex >= 0 && !lyricsList.dragging && !lyricsList.flicking) {
                                lyricsList.positionViewAtIndex(Backend.activeLyricIndex, ListView.Center)
                            }
                        }
                    }

                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property bool isActive: Backend.lyricsSynced && index === Backend.activeLyricIndex

                        width: lyricsList.width
                        implicitHeight: lyricText.implicitHeight + Theme.dp(12)

                        Text {
                            id: lyricText
                            anchors.centerIn: parent
                            width: parent.width - Theme.dp(16)
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: modelData.text || ""
                            font.pixelSize: isActive ? Theme.dp(20) : Theme.dp(15)
                            font.weight: isActive ? Font.Bold : Font.Medium
                            color: isActive ? Theme.accent : Theme.lyricIdle
                            Behavior on font.pixelSize { NumberAnimation { duration: 150 } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: Backend.lyricsSynced && modelData.time >= 0
                            onClicked: Backend.seekTo(modelData.time)
                        }
                    }
                }

                // Empty lyrics state
                Column {
                    anchors.centerIn: parent
                    spacing: Theme.dp(10)
                    visible: !Backend.hasLyrics

                    SvgIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: "music"
                        size: Theme.dp(40)
                        color: Theme.textMuted
                        opacity: 0.45
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.hasTrack ? "当前曲目暂无歌词" : "选择一首歌曲开始聆听"
                        font.pixelSize: Theme.dp(15)
                        font.weight: Font.Medium
                        color: Theme.textMuted
                    }

                    TouchButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: root.hasTrack
                        iconName: "refresh-cw"
                        text: "刷新歌词"
                        variant: "soft"
                        implicitHeight: Theme.dp(42)
                        iconSize: Theme.dp(16)
                        fontSize: Theme.dp(13)
                        onClicked: Backend.refreshCurrentTrack()
                    }
                }

                // Subtle floating refresh button when lyrics are already shown
                TouchButton {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: Theme.dp(10)
                    visible: root.hasTrack && Backend.hasLyrics
                    iconName: "refresh-cw"
                    circular: true
                    variant: "glass"
                    implicitWidth: Theme.dp(40)
                    implicitHeight: Theme.dp(40)
                    iconSize: Theme.dp(16)
                    opacity: 0.78
                    onClicked: Backend.refreshCurrentTrack()
                }
            }
        }

        // Bottom Transport Dock
        GlassCard {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.dp(122)
            strong: true
            radius: Theme.dp(20)

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.dp(18)
                anchors.rightMargin: Theme.dp(18)
                anchors.topMargin: Theme.dp(8)
                anchors.bottomMargin: Theme.dp(10)
                spacing: Theme.dp(4)

                // Progress row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.dp(10)

                    Text {
                        text: Theme.formatTime(progressSlider.dragging ? progressSlider.previewValue : Backend.position)
                        font.pixelSize: Theme.dp(12)
                        font.weight: Font.DemiBold
                        color: Theme.textSecondary
                        Layout.preferredWidth: Theme.dp(44)
                    }

                    TouchSlider {
                        id: progressSlider
                        Layout.fillWidth: true
                        from: 0
                        to: Math.max(1, root.effectiveDuration)
                        value: Math.min(root.effectiveDuration, Backend.position)
                        enabled: root.hasTrack && root.effectiveDuration > 0
                        trackHeight: Theme.dp(8)
                        thumbSize: Theme.dp(22)
                        implicitHeight: Theme.dp(36)
                        onCommitted: function(sec) {
                            Backend.seekTo(sec)
                        }
                    }

                    Text {
                        text: Theme.formatTime(root.effectiveDuration)
                        font.pixelSize: Theme.dp(12)
                        font.weight: Font.DemiBold
                        color: Theme.textMuted
                        Layout.preferredWidth: Theme.dp(44)
                        horizontalAlignment: Text.AlignRight
                    }
                }

                // Controls row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.dp(10)

                    TouchButton {
                        iconName: Theme.playModeIcon(Backend.playMode)
                        text: Theme.playModeLabel(Backend.playMode)
                        variant: "soft"
                        implicitHeight: Theme.dp(48)
                        iconSize: Theme.dp(18)
                        fontSize: Theme.dp(13)
                        onClicked: Backend.cyclePlayMode()
                    }

                    Item { Layout.fillWidth: true }

                    TouchButton {
                        iconName: "skip-back"
                        circular: true
                        variant: "glass"
                        implicitWidth: Theme.dp(54)
                        implicitHeight: Theme.dp(54)
                        iconSize: Theme.dp(24)
                        onClicked: Backend.prevTrack()
                    }

                    TouchButton {
                        iconName: Backend.playerStatus === "playing" ? "pause" : "play"
                        circular: true
                        variant: "primary"
                        implicitWidth: Theme.dp(64)
                        implicitHeight: Theme.dp(64)
                        iconSize: Theme.dp(28)
                        onClicked: Backend.togglePlay()
                    }

                    TouchButton {
                        iconName: "skip-forward"
                        circular: true
                        variant: "glass"
                        implicitWidth: Theme.dp(54)
                        implicitHeight: Theme.dp(54)
                        iconSize: Theme.dp(24)
                        onClicked: Backend.nextTrack()
                    }

                    Item { Layout.fillWidth: true }

                    TouchButton {
                        iconName: (Backend.muted || Backend.volume === 0) ? "volume-x" : "volume-2"
                        text: Backend.muted ? "静音" : (Backend.volume + "%")
                        variant: "soft"
                        implicitHeight: Theme.dp(48)
                        iconSize: Theme.dp(18)
                        fontSize: Theme.dp(13)
                        onClicked: root.openVolume()
                    }

                    TouchButton {
                        iconName: "list-music"
                        text: Backend.queueItems.length > 0 ? String(Backend.queueItems.length) : ""
                        variant: "glass"
                        implicitHeight: Theme.dp(48)
                        iconSize: Theme.dp(19)
                        fontSize: Theme.dp(13)
                        onClicked: root.openQueue()
                    }
                }
            }
        }
    }
}
