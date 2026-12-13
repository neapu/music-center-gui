import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    property bool opened: false
    property string targetHash: ""
    property string targetTitle: ""

    function openForTrack(hash, title) {
        targetHash = hash
        targetTitle = title
        opened = true
    }

    visible: opacity > 0.01
    opacity: opened ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 150 } }

    Rectangle {
        anchors.fill: parent
        color: Theme.overlayScrim
        MouseArea {
            anchors.fill: parent
            onClicked: root.opened = false
        }
    }

    GlassCard {
        anchors.centerIn: parent
        width: Theme.dp(460)
        height: Math.min(parent.height - Theme.dp(48), Theme.dp(340))
        strong: true
        radius: Theme.dp(22)

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.dp(18)
            spacing: Theme.dp(12)

            RowLayout {
                Layout.fillWidth: true
                Column {
                    Layout.fillWidth: true
                    spacing: Theme.dp(2)
                    Text {
                        text: "添加到已有歌单"
                        font.pixelSize: Theme.dp(18)
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                    }
                    Text {
                        text: root.targetTitle
                        font.pixelSize: Theme.dp(13)
                        color: Theme.textMuted
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                TouchButton {
                    iconName: "x"
                    circular: true
                    variant: "soft"
                    implicitWidth: Theme.dp(44)
                    implicitHeight: Theme.dp(44)
                    iconSize: Theme.dp(18)
                    onClicked: root.opened = false
                }
            }

            ListView {
                id: plList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.dp(8)
                model: Backend.playlists

                delegate: Rectangle {
                    required property var modelData
                    width: plList.width
                    height: Theme.dp(56)
                    radius: Theme.dp(14)
                    color: itemTap.pressed ? Theme.accentSoftStrong : Theme.glassBgSubtle
                    border.color: Theme.borderSubtle
                    border.width: Math.max(1, Theme.dp(1))

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.dp(14)
                        anchors.rightMargin: Theme.dp(14)
                        spacing: Theme.dp(10)

                        SvgIcon {
                            name: "list-music"
                            size: Theme.dp(20)
                            color: Theme.accent
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name || "未命名歌单"
                            font.pixelSize: Theme.dp(15)
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }

                        Text {
                            text: (modelData.trackCount || 0) + " 首"
                            font.pixelSize: Theme.dp(13)
                            color: Theme.textMuted
                        }
                    }

                    MouseArea {
                        id: itemTap
                        anchors.fill: parent
                        onClicked: {
                            Backend.addTrackToPlaylist(modelData.id, root.targetHash)
                            root.opened = false
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: Backend.playlists.length === 0
                    text: "暂无歌单，请先在 Web 端创建歌单"
                    font.pixelSize: Theme.dp(14)
                    color: Theme.textMuted
                }
            }
        }
    }
}
