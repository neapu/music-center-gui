import QtQuick

// 目前版本针对微雪 5.5 寸 LCD 1440X2560 屏幕定制
// https://docs.waveshare.net/5.5inch_1440x2560_LCD/

Window {
    id: window
    visible: true
    width: 2560
    height: 1440

    Item {
        id: rootContainer
        anchors.fill: parent
        rotation: window.height > window.width ? 90 : 0

        Text {
            text: "Hello World"
            anchors.centerIn: parent
        }
    }

    

}