import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    signal openNowPlaying()
    signal openVolume()
    signal openQueue()

    implicitHeight: Theme.dp(74)

    GlassCard {
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(14)
        anchors.rightMargin: Theme.dp(14)
        anchors.bottomMargin: Theme.dp(8)
        strong: true
        radius: Theme.dp(18)
        clip: true

        // Top thin dual-color progress bar inset within the flat top edge of the rounded card
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.dp(18)
            anchors.rightMargin: Theme.dp(18)
            height: Theme.dp(3)
            radius: height / 2
            color: Theme.sliderTrack

            Rectangle {
                width: Backend.duration > 0 ? parent.width * Math.min(1, Backend.position / Backend.duration) : 0
                height: parent.height
                radius: parent.radius
                color: Theme.accent
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(12)
            anchors.rightMargin: Theme.dp(12)
            anchors.topMargin: Theme.dp(3)
            spacing: Theme.dp(12)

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
