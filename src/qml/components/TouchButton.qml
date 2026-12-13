import QtQuick
import MusicCenter

Item {
    id: root
    property string iconName: ""
    property string text: ""
    property string variant: "glass" // "primary" | "glass" | "ghost" | "danger" | "soft"
    property bool active: false
    property bool circular: false
    property bool enabled: true
    property real iconSize: Theme.dp(20)
    property real fontSize: Theme.dp(14)

    signal clicked()

    implicitWidth: circular ? Theme.dp(50) : Math.max(Theme.dp(50), contentRow.implicitWidth + Theme.dp(24))
    implicitHeight: Theme.dp(48)

    opacity: enabled ? (mouseArea.pressed ? 0.85 : 1.0) : 0.42
    scale: mouseArea.pressed ? 0.94 : 1.0
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

    Rectangle {
        anchors.fill: parent
        radius: root.circular ? height / 2 : Theme.dp(14)
        color: {
            if (root.variant === "primary") return Theme.accent
            if (root.variant === "danger") return Theme.dangerSoft
            if (root.variant === "soft" || root.active) return Theme.accentSoftStrong
            if (root.variant === "ghost") return mouseArea.pressed ? Theme.accentSoft : "transparent"
            return Theme.glassBgStrong
        }
        border.width: (root.variant === "glass" || root.active) ? Math.max(1, Theme.dp(1)) : 0
        border.color: root.active ? Theme.accent : Theme.glassBorder
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: root.iconName && root.text ? Theme.dp(7) : 0

        SvgIcon {
            visible: root.iconName.length > 0
            name: root.iconName
            size: root.iconSize
            anchors.verticalCenter: parent.verticalCenter
            color: {
                if (root.variant === "primary") return Theme.accentContrast
                if (root.variant === "danger") return Theme.danger
                if (root.variant === "soft" || root.active) return Theme.accent
                return Theme.textPrimary
            }
        }

        Text {
            visible: root.text.length > 0
            text: root.text
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: root.fontSize
            font.weight: (root.variant === "primary" || root.active) ? Font.DemiBold : Font.Medium
            color: {
                if (root.variant === "primary") return Theme.accentContrast
                if (root.variant === "danger") return Theme.danger
                if (root.variant === "soft" || root.active) return Theme.accent
                return Theme.textPrimary
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
