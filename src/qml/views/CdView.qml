import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    signal confirmEjectRequested()

    readonly property bool connected: Boolean(Backend.cdStatus.connected)
    readonly property bool hasAudio: Boolean(Backend.cdStatus.hasAudio)

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(16)
        anchors.topMargin: Theme.dp(4)
        anchors.bottomMargin: Theme.dp(6)
        spacing: Theme.dp(10)

        // Empty / No audio CD state
        GlassCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.dp(20)
            visible: !root.connected || !root.hasAudio

            Column {
                anchors.centerIn: parent
                spacing: Theme.dp(14)

                SvgIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "disc"
                    size: Theme.dp(58)
                    color: root.connected ? Theme.accent : Theme.textMuted
                    opacity: root.connected ? 0.85 : 0.45
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: !root.connected ? "未检测到 USB 光驱" : "请放入音频 CD 光盘"
                    font.pixelSize: Theme.dp(20)
                    font.weight: Font.Bold
                    color: Theme.textPrimary
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: !root.connected
                          ? "接入 USB 光驱后将自动识别"
                          : ("当前光驱: " + (Backend.cdStatus.activeDevice || "已连接") + " · 支持热插拔自动刷新")
                    font.pixelSize: Theme.dp(13)
                    color: Theme.textMuted
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.dp(12)

                    TouchButton {
                        iconName: "refresh-cw"
                        text: Backend.cdBusy ? "检测中…" : "重新检测"
                        variant: "primary"
                        implicitHeight: Theme.dp(48)
                        enabled: !Backend.cdBusy
                        onClicked: Backend.refreshCd(true)
                    }

                    TouchButton {
                        visible: root.connected
                        iconName: "eject"
                        text: "弹出光驱"
                        variant: "danger"
                        implicitHeight: Theme.dp(48)
                        enabled: !Backend.cdBusy
                        onClicked: root.confirmEjectRequested()
                    }
                }
            }
        }

        // Audio CD header
        GlassCard {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.dp(92)
            radius: Theme.dp(18)
            visible: root.connected && root.hasAudio

            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.dp(12)
                spacing: Theme.dp(14)

                Rectangle {
                    Layout.preferredWidth: Theme.dp(68)
                    Layout.preferredHeight: Theme.dp(68)
                    radius: Theme.dp(12)
                    color: Theme.accentSoft
                    clip: true

                    RoundedImage {
                        id: cdCover
                        anchors.fill: parent
                        radius: Theme.dp(12)
                        source: Backend.cdCoverUrl
                    }

                    SvgIcon {
                        anchors.centerIn: parent
                        name: "disc"
                        size: Theme.dp(32)
                        color: Theme.accent
                        visible: cdCover.status !== Image.Ready
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.dp(3)

                    Text {
                        Layout.fillWidth: true
                        text: Backend.cdStatus.album || "音频 CD 光盘"
                        font.pixelSize: Theme.dp(18)
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: (Backend.cdStatus.artist || "未知艺术家")
                              + " · " + Backend.cdTracks.length + " 首音轨"
                              + (Backend.cdStatus.activeDevice ? (" · " + Backend.cdStatus.activeDevice) : "")
                        font.pixelSize: Theme.dp(13)
                        color: Theme.textSecondary
                        elide: Text.ElideRight
                    }
                }

                TouchButton {
                    iconName: "play"
                    text: "播放整盘"
                    variant: "primary"
                    implicitHeight: Theme.dp(46)
                    iconSize: Theme.dp(17)
                    fontSize: Theme.dp(13)
                    onClicked: Backend.playAllCd()
                }

                TouchButton {
                    iconName: "refresh-cw"
                    circular: true
                    variant: "glass"
                    implicitWidth: Theme.dp(46)
                    implicitHeight: Theme.dp(46)
                    iconSize: Theme.dp(18)
                    enabled: !Backend.cdBusy
                    onClicked: Backend.refreshCd(true)
                }

                TouchButton {
                    iconName: "eject"
                    text: "弹出"
                    variant: "danger"
                    implicitHeight: Theme.dp(46)
                    iconSize: Theme.dp(17)
                    fontSize: Theme.dp(13)
                    enabled: !Backend.cdBusy
                    onClicked: root.confirmEjectRequested()
                }
            }
        }

        // Audio CD Track List
        GlassCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.dp(18)
            clip: true
            visible: root.connected && root.hasAudio

            ListView {
                id: cdTrackList
                anchors.fill: parent
                anchors.margins: Theme.dp(8)
                clip: true
                spacing: Theme.dp(6)
                model: Backend.cdTracks
                flickDeceleration: 1800 * Theme.uiScale
                maximumFlickVelocity: 2400 * Theme.uiScale

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: Backend.playerSource === "cd" && Backend.currentTrack.track === modelData.track

                    width: cdTrackList.width
                    height: Theme.dp(60)
                    radius: Theme.dp(14)
                    color: isCurrent ? Theme.accentSoftStrong : (cdRowTap.pressed ? Theme.accentSoft : Theme.glassBgSubtle)
                    border.width: isCurrent ? Math.max(1, Theme.dp(1.2)) : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.dp(14)
                        anchors.rightMargin: Theme.dp(14)
                        spacing: Theme.dp(12)

                        Text {
                            text: modelData.track < 10 ? ("0" + modelData.track) : String(modelData.track)
                            font.pixelSize: Theme.dp(15)
                            font.weight: Font.Bold
                            color: isCurrent ? Theme.accent : Theme.textMuted
                            Layout.preferredWidth: Theme.dp(28)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.dp(2)

                            Text {
                                Layout.fillWidth: true
                                text: modelData.title || ("Track " + modelData.track)
                                font.pixelSize: Theme.dp(15)
                                font.weight: isCurrent ? Font.Bold : Font.DemiBold
                                color: isCurrent ? Theme.accent : Theme.textPrimary
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.artist || Backend.cdStatus.artist || "CDDA"
                                font.pixelSize: Theme.dp(12)
                                color: Theme.textMuted
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            text: Theme.formatTime(modelData.duration)
                            font.pixelSize: Theme.dp(13)
                            color: Theme.textMuted
                        }
                    }

                    MouseArea {
                        id: cdRowTap
                        anchors.fill: parent
                        onClicked: Backend.playCdTrackAt(index)
                    }
                }
            }
        }
    }
}
