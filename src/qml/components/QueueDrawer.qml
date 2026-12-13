import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    property bool opened: false

    visible: opacity > 0.01
    opacity: opened ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 180 } }

    Rectangle {
        anchors.fill: parent
        color: Theme.overlayScrim

        MouseArea {
            anchors.fill: parent
            onClicked: root.opened = false
        }
    }

    GlassCard {
        id: drawer
        width: Math.min(parent.width * 0.62, Theme.dp(460))
        height: parent.height - Theme.dp(24)
        y: Theme.dp(12)
        x: root.opened ? (parent.width - width - Theme.dp(12)) : parent.width
        strong: true
        radius: Theme.dp(20)
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        // Absorb touches inside drawer
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.dp(16)
            spacing: Theme.dp(12)

            RowLayout {
                Layout.fillWidth: true

                Column {
                    Layout.fillWidth: true
                    spacing: Theme.dp(2)
                    Text {
                        text: "当前播放队列"
                        font.pixelSize: Theme.dp(18)
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                    }
                    Text {
                        text: "共 " + Backend.queueItems.length + " 首 · " + Theme.playModeLabel(Backend.playMode)
                        font.pixelSize: Theme.dp(12)
                        color: Theme.textMuted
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
                id: queueList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.dp(6)
                model: Backend.queueItems
                flickDeceleration: 1800 * Theme.uiScale
                maximumFlickVelocity: 2600 * Theme.uiScale

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: index === Backend.currentIndex

                    width: queueList.width
                    height: Theme.dp(58)
                    radius: Theme.dp(12)
                    color: isCurrent ? Theme.accentSoftStrong : (rowTap.pressed ? Theme.accentSoft : Theme.glassBgSubtle)
                    border.width: isCurrent ? Math.max(1, Theme.dp(1)) : 0
                    border.color: Theme.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.dp(12)
                        anchors.rightMargin: Theme.dp(12)
                        spacing: Theme.dp(10)

                        Text {
                            text: (index + 1)
                            font.pixelSize: Theme.dp(13)
                            font.weight: isCurrent ? Font.Bold : Font.Medium
                            color: isCurrent ? Theme.accent : Theme.textMuted
                            Layout.preferredWidth: Theme.dp(24)
                            horizontalAlignment: Text.AlignHCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.dp(2)

                            Text {
                                Layout.fillWidth: true
                                text: modelData.title || ("Track " + (index + 1))
                                font.pixelSize: Theme.dp(14)
                                font.weight: isCurrent ? Font.Bold : Font.Medium
                                color: isCurrent ? Theme.accent : Theme.textPrimary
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

                        Text {
                            text: Theme.formatTime(modelData.duration)
                            font.pixelSize: Theme.dp(12)
                            color: Theme.textMuted
                        }
                    }

                    MouseArea {
                        id: rowTap
                        anchors.fill: parent
                        onClicked: {
                            Backend.jumpToQueueIndex(index)
                            root.opened = false
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: Backend.queueItems.length === 0
                    text: "队列为空"
                    font.pixelSize: Theme.dp(15)
                    color: Theme.textMuted
                }
            }
        }
    }
}
