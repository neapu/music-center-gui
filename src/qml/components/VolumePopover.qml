import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    property bool opened: false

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
        implicitHeight: col.implicitHeight + Theme.dp(36)
        strong: true
        radius: Theme.dp(22)

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: Theme.dp(20)
            spacing: Theme.dp(16)

            RowLayout {
                Layout.fillWidth: true

                Row {
                    spacing: Theme.dp(10)
                    Layout.fillWidth: true
                    SvgIcon {
                        name: (Backend.muted || Backend.volume === 0) ? "volume-x" : "volume-2"
                        size: Theme.dp(24)
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: Backend.muted ? "已静音" : ("音量 " + Backend.volume + "%")
                        font.pixelSize: Theme.dp(20)
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                        anchors.verticalCenter: parent.verticalCenter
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

            TouchSlider {
                Layout.fillWidth: true
                from: 0
                to: 100
                value: Backend.muted ? 0 : Backend.volume
                liveCommit: true
                trackHeight: Theme.dp(12)
                thumbSize: Theme.dp(28)
                onCommitted: function(v) {
                    Backend.setVolume(Math.round(v))
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.dp(12)

                TouchButton {
                    Layout.fillWidth: true
                    iconName: "minus"
                    text: "-5%"
                    variant: "glass"
                    implicitHeight: Theme.dp(50)
                    onClicked: Backend.stepVolume(-5)
                }

                TouchButton {
                    Layout.fillWidth: true
                    iconName: Backend.muted ? "volume-2" : "volume-x"
                    text: Backend.muted ? "取消静音" : "静音"
                    variant: Backend.muted ? "primary" : "soft"
                    implicitHeight: Theme.dp(50)
                    onClicked: Backend.toggleMute()
                }

                TouchButton {
                    Layout.fillWidth: true
                    iconName: "plus"
                    text: "+5%"
                    variant: "glass"
                    implicitHeight: Theme.dp(50)
                    onClicked: Backend.stepVolume(5)
                }
            }
        }
    }
}
