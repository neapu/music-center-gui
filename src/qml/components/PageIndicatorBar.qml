import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root
    property int currentIndex: 0
    property var pageTitles: ["正在播放", "音乐曲库", "我的歌单", "CD 光驱", "外观与系统"]
    property bool wsConnected: false

    signal pageSelected(int index)

    implicitHeight: Theme.dp(28)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(18)
        anchors.rightMargin: Theme.dp(18)
        spacing: Theme.dp(10)

        // Current page label
        Text {
            text: root.pageTitles[root.currentIndex] || ""
            font.pixelSize: Theme.dp(13)
            font.weight: Font.DemiBold
            color: Theme.textSecondary
            Layout.preferredWidth: Theme.dp(110)
            elide: Text.ElideRight
        }

        Item { Layout.fillWidth: true }

        // Interactive page dots capsule
        Rectangle {
            implicitWidth: dotsRow.implicitWidth + Theme.dp(20)
            implicitHeight: Theme.dp(22)
            radius: height / 2
            color: Theme.glassBg
            border.color: Theme.glassBorder
            border.width: Math.max(1, Theme.dp(1))

            Row {
                id: dotsRow
                anchors.centerIn: parent
                spacing: Theme.dp(8)

                Repeater {
                    model: root.pageTitles.length
                    Item {
                        width: index === root.currentIndex ? Theme.dp(24) : Theme.dp(14)
                        height: Theme.dp(22)
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: index === root.currentIndex ? Theme.dp(20) : Theme.dp(7)
                            height: Theme.dp(7)
                            radius: height / 2
                            color: index === root.currentIndex ? Theme.accent : Theme.textMuted
                            opacity: index === root.currentIndex ? 1.0 : 0.45
                            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -Theme.dp(4)
                            onClicked: root.pageSelected(index)
                        }
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        // Connection status pill
        Row {
            Layout.preferredWidth: Theme.dp(110)
            layoutDirection: Qt.RightToLeft
            spacing: Theme.dp(6)

            Text {
                text: root.wsConnected ? "已连接" : "重连中"
                font.pixelSize: Theme.dp(12)
                font.weight: Font.Medium
                color: root.wsConnected ? Theme.textMuted : Theme.warning
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                width: Theme.dp(8)
                height: Theme.dp(8)
                radius: width / 2
                color: root.wsConnected ? Theme.success : Theme.warning
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
