import QtQuick
import MusicCenter

Item {
    id: root
    property string message: ""
    property string level: "info" // "info" | "success" | "error"
    property bool showing: false

    function show(msg, lvl) {
        message = msg
        level = lvl || "info"
        showing = true
        hideTimer.restart()
    }

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight
    visible: opacity > 0.01
    opacity: showing ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 180 } }

    Timer {
        id: hideTimer
        interval: 2600
        onTriggered: root.showing = false
    }

    Rectangle {
        id: pill
        anchors.centerIn: parent
        implicitWidth: Math.min(Theme.dp(560), msgText.implicitWidth + Theme.dp(36))
        implicitHeight: Theme.dp(42)
        radius: height / 2
        color: Theme.glassBgStrong
        border.width: Math.max(1, Theme.dp(1.5))
        border.color: {
            if (root.level === "error") return Theme.danger
            if (root.level === "success") return Theme.success
            return Theme.accent
        }

        Text {
            id: msgText
            anchors.centerIn: parent
            text: root.message
            font.pixelSize: Theme.dp(14)
            font.weight: Font.Medium
            color: root.level === "error" ? Theme.danger : Theme.textPrimary
            elide: Text.ElideRight
            width: Math.min(implicitWidth, Theme.dp(520))
        }
    }
}
