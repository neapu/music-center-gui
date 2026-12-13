import QtQuick
import QtQuick.Effects
import MusicCenter

Item {
    id: root
    property string backgroundUrl: ""

    Rectangle {
        anchors.fill: parent
        color: Theme.bgBase
        Behavior on color { ColorAnimation { duration: 240 } }
    }

    // Soft ambient color mesh (matches music-center-web light frosted aesthetic)
    Rectangle {
        width: parent.width * 0.65
        height: width
        radius: width / 2
        x: -width * 0.22
        y: -height * 0.35
        color: Theme.ambientA
        opacity: bgImg.status === Image.Ready ? 0.35 : 0.85
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 64
        }
    }

    Rectangle {
        width: parent.width * 0.55
        height: width
        radius: width / 2
        x: parent.width * 0.62
        y: -height * 0.30
        color: Theme.ambientB
        opacity: bgImg.status === Image.Ready ? 0.35 : 0.85
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 64
        }
    }

    Rectangle {
        width: parent.width * 0.62
        height: width
        radius: width / 2
        x: parent.width * 0.20
        y: parent.height * 0.55
        color: Theme.ambientC
        opacity: bgImg.status === Image.Ready ? 0.30 : 0.80
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 64
        }
    }

    Image {
        id: bgImg
        anchors.fill: parent
        source: root.backgroundUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: bgImg
        visible: bgImg.status === Image.Ready && root.backgroundUrl.length > 0
        blurEnabled: true
        blur: 0.48
        blurMax: 48
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.veilColor
        visible: bgImg.status === Image.Ready && root.backgroundUrl.length > 0
        Behavior on color { ColorAnimation { duration: 240 } }
    }
}
