import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    property bool opened: false
    property string title: ""
    property string message: ""
    property string confirmText: "确认"
    property bool danger: true
    property var onConfirmCallback: null

    function ask(t, msg, confirmLabel, isDanger, callback) {
        title = t
        message = msg
        confirmText = confirmLabel || "确认"
        danger = isDanger !== undefined ? isDanger : true
        onConfirmCallback = callback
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
        width: Theme.dp(400)
        implicitHeight: bodyCol.implicitHeight + Theme.dp(40)
        strong: true
        radius: Theme.dp(22)

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: bodyCol
            anchors.fill: parent
            anchors.margins: Theme.dp(20)
            spacing: Theme.dp(14)

            Text {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Theme.dp(19)
                font.weight: Font.Bold
                color: Theme.textPrimary
            }

            Text {
                Layout.fillWidth: true
                text: root.message
                font.pixelSize: Theme.dp(14)
                color: Theme.textSecondary
                wrapMode: Text.WordWrap
                lineHeight: 1.35
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.dp(6)
                spacing: Theme.dp(12)

                TouchButton {
                    Layout.fillWidth: true
                    text: "取消"
                    variant: "glass"
                    implicitHeight: Theme.dp(50)
                    onClicked: root.opened = false
                }

                TouchButton {
                    Layout.fillWidth: true
                    text: root.confirmText
                    variant: root.danger ? "danger" : "primary"
                    implicitHeight: Theme.dp(50)
                    onClicked: {
                        root.opened = false
                        if (root.onConfirmCallback) {
                            root.onConfirmCallback()
                        }
                    }
                }
            }
        }
    }
}
