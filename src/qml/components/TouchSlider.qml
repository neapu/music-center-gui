import QtQuick
import MusicCenter

Item {
    id: root
    property real from: 0
    property real to: 100
    property real value: 0
    property bool liveCommit: false
    property bool enabled: true
    property real trackHeight: Theme.dp(8)
    property real thumbSize: Theme.dp(22)

    readonly property bool dragging: dragArea.pressed
    property real previewValue: value

    signal moved(real newValue)
    signal committed(real newValue)

    implicitHeight: Theme.dp(44)
    implicitWidth: Theme.dp(200)

    readonly property real effectiveValue: dragging ? previewValue : value
    readonly property real ratio: (to > from) ? Math.max(0, Math.min(1, (effectiveValue - from) / (to - from))) : 0

    function valueFromX(mouseX) {
        const pad = thumbSize / 2
        const usable = Math.max(1, width - thumbSize)
        const r = Math.max(0, Math.min(1, (mouseX - pad) / usable))
        return from + r * (to - from)
    }

    // Unplayed / background track
    Rectangle {
        id: trackBg
        anchors.verticalCenter: parent.verticalCenter
        x: root.thumbSize / 2
        width: Math.max(1, root.width - root.thumbSize)
        height: root.trackHeight
        radius: height / 2
        color: Theme.sliderTrack

        // Played / filled portion (distinct color)
        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }

    // Thumb
    Rectangle {
        id: thumb
        width: root.dragging ? root.thumbSize * 1.18 : root.thumbSize
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: (root.thumbSize / 2) + (trackBg.width * root.ratio) - width / 2
        color: Theme.accent
        border.color: Theme.sliderThumbBorder
        border.width: Theme.dp(3)
        Behavior on width { NumberAnimation { duration: 90 } }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        enabled: root.enabled
        preventStealing: true

        onPressed: function(mouse) {
            root.previewValue = root.valueFromX(mouse.x)
            root.moved(root.previewValue)
            if (root.liveCommit) {
                root.committed(root.previewValue)
            }
        }
        onPositionChanged: function(mouse) {
            if (!pressed) return
            root.previewValue = root.valueFromX(mouse.x)
            root.moved(root.previewValue)
            if (root.liveCommit) {
                root.committed(root.previewValue)
            }
        }
        onReleased: {
            root.committed(root.previewValue)
        }
        onCanceled: {
            root.previewValue = root.value
        }
    }
}
