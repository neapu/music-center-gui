import QtQuick
import MusicCenter

Rectangle {
    id: root
    property bool strong: false
    property bool subtle: false

    color: strong ? Theme.glassBgStrong : (subtle ? Theme.glassBgSubtle : Theme.glassBg)
    border.color: Theme.glassBorder
    border.width: Math.max(1, Theme.dp(1))
    radius: Theme.dp(16)
}
