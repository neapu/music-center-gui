import QtQuick
import QtQuick.Effects

Item {
    id: root
    property string name: "music"
    property color color: "#111827"
    property real size: 24

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Image {
        id: img
        anchors.fill: parent
        source: root.name ? ("qrc:/qt/qml/MusicCenter/assets/icons/" + root.name + ".svg") : ""
        sourceSize.width: Math.max(16, Math.ceil(root.width))
        sourceSize.height: Math.max(16, Math.ceil(root.height))
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        visible: false
    }

    MultiEffect {
        anchors.fill: img
        source: img
        colorization: 1.0
        colorizationColor: root.color
    }
}
