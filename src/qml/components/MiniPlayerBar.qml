import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    signal openNowPlaying()
    signal openVolume()
    signal openQueue()

    readonly property real progressRatio: Backend.duration > 0 ? Math.max(0, Math.min(1, Backend.position / Backend.duration)) : 0

    implicitHeight: Theme.dp(74)

    GlassCard {
        id: barCard
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(14)
        anchors.rightMargin: Theme.dp(14)
        anchors.bottomMargin: Theme.dp(8)
        strong: true
        radius: Theme.dp(18)

        // Full-bar background progress fill masked cleanly to the card's rounded corners
        Item {
            id: progressSource
            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                id: progressFill
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: parent.width * root.progressRatio
                color: Theme.accentSoftStrong
                opacity: 0.72
                Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                // Subtle leading-edge indicator
                Rectangle {
                    visible: root.progressRatio > 0.002 && root.progressRatio < 0.998
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: Math.max(1, Theme.dp(2))
                    color: Theme.accent
                    opacity: 0.4
                }
            }
        }

        Rectangle {
            id: barMask
            anchors.fill: parent
            radius: barCard.radius
            visible: false
            layer.enabled: true
            layer.smooth: true
        }

        MultiEffect {
            anchors.fill: parent
            source: progressSource
            maskEnabled: true
            maskSource: barMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        // Crisp glass border above the progress fill
        Rectangle {
            anchors.fill: parent
            radius: barCard.radius
            color: "transparent"
            border.color: Theme.glassBorder
            border.width: Math.max(1, Theme.dp(1))
            z: 2
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(12)
            anchors.rightMargin: Theme.dp(12)
            spacing: Theme.dp(12)
            z: 1

            // Cover + Title (tap to jump to Now Playing)
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                RowLayout {
                    anchors.fill: parent
                    spacing: Theme.dp(12)

                    Rectangle {
                        Layout.preferredWidth: Theme.dp(46)
                        Layout.preferredHeight: Theme.dp(46)
                        radius: Theme.dp(10)
                        color: Theme.accentSoft
                        clip: true

                        RoundedImage {
                            id: miniCover
                            anchors.fill: parent
                            radius: Theme.dp(10)
                            source: Backend.currentCoverUrl
                        }

                        SvgIcon {
                            anchors.centerIn: parent
                            name: Backend.playerSource === "cd" ? "disc" : "music"
                            size: Theme.dp(22)
                            color: Theme.accent
                            visible: miniCover.status !== Image.Ready
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.dp(2)

                        Text {
                            Layout.fillWidth: true
                            text: {
                                const t = Backend.currentTrack
                                if (!t || Object.keys(t).length === 0) return "暂未播放"
                                return t.title || (t.source === "cd" ? ("Track " + t.track) : "未知曲目")
                            }
                            font.pixelSize: Theme.dp(15)
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: {
                                const t = Backend.currentTrack
                                if (!t || Object.keys(t).length === 0) return "左滑进入曲库或歌单点播"
                                return Theme.formatSubtitle(t.artist, t.album)
                            }
                            font.pixelSize: Theme.dp(12)
                            color: Theme.textMuted
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.openNowPlaying()
                }
            }

            // Transport controls
            Row {
                spacing: Theme.dp(8)
                Layout.alignment: Qt.AlignVCenter

                TouchButton {
                    iconName: "skip-back"
                    circular: true
                    variant: "ghost"
                    implicitWidth: Theme.dp(46)
                    implicitHeight: Theme.dp(46)
                    iconSize: Theme.dp(20)
                    onClicked: Backend.prevTrack()
                }

                TouchButton {
                    iconName: Backend.playerStatus === "playing" ? "pause" : "play"
                    circular: true
                    variant: "primary"
                    implicitWidth: Theme.dp(50)
                    implicitHeight: Theme.dp(50)
                    iconSize: Theme.dp(22)
                    onClicked: Backend.togglePlay()
                }

                TouchButton {
                    iconName: "skip-forward"
                    circular: true
                    variant: "ghost"
                    implicitWidth: Theme.dp(46)
                    implicitHeight: Theme.dp(46)
                    iconSize: Theme.dp(20)
                    onClicked: Backend.nextTrack()
                }
            }

            // Volume percentage pill + Queue button
            Row {
                spacing: Theme.dp(8)
                Layout.alignment: Qt.AlignVCenter

                TouchButton {
                    iconName: (Backend.muted || Backend.volume === 0) ? "volume-x" : "volume-2"
                    text: Backend.muted ? "静音" : (Backend.volume + "%")
                    variant: "soft"
                    implicitHeight: Theme.dp(44)
                    iconSize: Theme.dp(18)
                    fontSize: Theme.dp(13)
                    onClicked: root.openVolume()
                }

                TouchButton {
                    iconName: "list-music"
                    circular: true
                    variant: "glass"
                    implicitWidth: Theme.dp(46)
                    implicitHeight: Theme.dp(46)
                    iconSize: Theme.dp(20)
                    onClicked: root.openQueue()
                }
            }
        }
    }
}
