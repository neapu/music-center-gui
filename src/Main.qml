import QtQuick

// 目前版本针对微雪 5.5 寸 LCD 1440X2560 屏幕定制
// https://docs.waveshare.net/5.5inch_1440x2560_LCD/

Window {
    id: window
    visible: true

    Item {
        id: rootContainer
        width: 2560
        height: 1440
        anchors.fill: parent
        rotation: 90    // 屏幕默认竖屏显示，改为横屏

        Text {
            text: "Hello World"
            anchors.centerIn: parent
        }
    }

    

}