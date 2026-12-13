import QtQuick
import QtQuick.Layouts
import MusicCenter

Item {
    id: root

    readonly property var themeOptions: [
        { id: "light-indigo", name: "晴空靛蓝", swatch: "#4f46e5", bg: "#f4f6fb" },
        { id: "light-rose", name: "樱花粉玫", swatch: "#e11d48", bg: "#fdf4f6" },
        { id: "light-emerald", name: "青翠森林", swatch: "#059669", bg: "#f2faf7" },
        { id: "dark-indigo", name: "暗夜靛蓝", swatch: "#818cf8", bg: "#0b101d" }
    ]

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.leftMargin: Theme.dp(16)
        anchors.rightMargin: Theme.dp(16)
        anchors.topMargin: Theme.dp(4)
        anchors.bottomMargin: Theme.dp(6)
        clip: true
        contentWidth: width
        contentHeight: mainCol.implicitHeight + Theme.dp(16)
        flickDeceleration: 1800 * Theme.uiScale
        maximumFlickVelocity: 2400 * Theme.uiScale

        ColumnLayout {
            id: mainCol
            width: flick.width
            spacing: Theme.dp(12)

            // 1. Theme Palette Card
            GlassCard {
                Layout.fillWidth: true
                implicitHeight: themeCol.implicitHeight + Theme.dp(28)
                radius: Theme.dp(18)

                ColumnLayout {
                    id: themeCol
                    anchors.fill: parent
                    anchors.margins: Theme.dp(14)
                    spacing: Theme.dp(10)

                    Text {
                        text: "主题配色"
                        font.pixelSize: Theme.dp(16)
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.dp(10)

                        Repeater {
                            model: root.themeOptions
                            Rectangle {
                                id: themeCard
                                required property var modelData
                                readonly property bool selected: Backend.themeId === modelData.id

                                Layout.fillWidth: true
                                Layout.preferredHeight: Theme.dp(56)
                                radius: Theme.dp(14)
                                color: themeCard.selected ? Theme.accentSoftStrong : Theme.glassBgStrong
                                border.width: themeCard.selected ? Theme.dp(2) : Math.max(1, Theme.dp(1))
                                border.color: themeCard.selected ? Theme.accent : Theme.borderSubtle

                                Row {
                                    anchors.centerIn: parent
                                    spacing: Theme.dp(8)

                                    Rectangle {
                                        width: Theme.dp(20)
                                        height: Theme.dp(20)
                                        radius: width / 2
                                        color: modelData.swatch
                                        border.color: modelData.bg
                                        border.width: Theme.dp(2)
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Text {
                                        text: modelData.name
                                        font.pixelSize: Theme.dp(14)
                                        font.weight: themeCard.selected ? Font.Bold : Font.Medium
                                        color: Theme.textPrimary
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: Backend.themeId = modelData.id
                                }
                            }
                        }
                    }
                }
            }

            // 2. Background Image Selection Card
            GlassCard {
                Layout.fillWidth: true
                implicitHeight: bgCol.implicitHeight + Theme.dp(28)
                radius: Theme.dp(18)

                ColumnLayout {
                    id: bgCol
                    anchors.fill: parent
                    anchors.margins: Theme.dp(14)
                    spacing: Theme.dp(10)

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "背景图选择"
                            font.pixelSize: Theme.dp(16)
                            font.weight: Font.Bold
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }

                        TouchButton {
                            iconName: "refresh-cw"
                            text: "刷新"
                            variant: "soft"
                            implicitHeight: Theme.dp(38)
                            iconSize: Theme.dp(15)
                            fontSize: Theme.dp(12)
                            onClicked: Backend.refreshBackgrounds()
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: Theme.dp(10)

                        // None / Pure Gradient option
                        Rectangle {
                            id: defaultBgCard
                            readonly property bool selected: Backend.selectedBackground.length === 0
                            width: Theme.dp(124)
                            height: Theme.dp(74)
                            radius: Theme.dp(14)
                            color: Theme.bgBase
                            border.width: defaultBgCard.selected ? Theme.dp(2.5) : Math.max(1, Theme.dp(1))
                            border.color: defaultBgCard.selected ? Theme.accent : Theme.borderSubtle

                            Column {
                                anchors.centerIn: parent
                                spacing: Theme.dp(4)
                                SvgIcon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    name: "image"
                                    size: Theme.dp(20)
                                    color: defaultBgCard.selected ? Theme.accent : Theme.textMuted
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "默认渐变"
                                    font.pixelSize: Theme.dp(12)
                                    font.weight: defaultBgCard.selected ? Font.Bold : Font.Medium
                                    color: defaultBgCard.selected ? Theme.accent : Theme.textSecondary
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: Backend.selectedBackground = ""
                            }
                        }

                        Repeater {
                            model: Backend.backgrounds
                            Rectangle {
                                id: bgOptionCard
                                required property var modelData
                                readonly property bool selected: Backend.selectedBackground === modelData.fileName

                                width: Theme.dp(124)
                                height: Theme.dp(74)
                                radius: Theme.dp(14)
                                color: Theme.accentSoft

                                RoundedImage {
                                    anchors.fill: parent
                                    anchors.margins: bgOptionCard.selected ? Theme.dp(2.5) : Theme.dp(1)
                                    radius: Math.max(0, bgOptionCard.radius - (bgOptionCard.selected ? Theme.dp(2.5) : Theme.dp(1)))
                                    source: modelData.url || ""
                                }

                                // Outer border rendered cleanly above rounded image
                                Rectangle {
                                    anchors.fill: parent
                                    radius: bgOptionCard.radius
                                    color: "transparent"
                                    border.width: bgOptionCard.selected ? Theme.dp(2.5) : Math.max(1, Theme.dp(1))
                                    border.color: bgOptionCard.selected ? Theme.accent : Theme.borderSubtle
                                }

                                Rectangle {
                                    visible: bgOptionCard.selected
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: Theme.dp(6)
                                    width: Theme.dp(22)
                                    height: Theme.dp(22)
                                    radius: width / 2
                                    color: Theme.accent

                                    SvgIcon {
                                        anchors.centerIn: parent
                                        name: "check"
                                        size: Theme.dp(13)
                                        color: Theme.accentContrast
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: Backend.selectedBackground = modelData.fileName
                                }
                            }
                        }
                    }
                }
            }

            // 3. System & Connection Status Card
            GlassCard {
                Layout.fillWidth: true
                implicitHeight: sysCol.implicitHeight + Theme.dp(28)
                radius: Theme.dp(18)

                ColumnLayout {
                    id: sysCol
                    anchors.fill: parent
                    anchors.margins: Theme.dp(14)
                    spacing: Theme.dp(10)

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "系统与服务状态"
                            font.pixelSize: Theme.dp(16)
                            font.weight: Font.Bold
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }

                        TouchButton {
                            iconName: "refresh-cw"
                            text: "重连并同步"
                            variant: "primary"
                            implicitHeight: Theme.dp(42)
                            iconSize: Theme.dp(16)
                            fontSize: Theme.dp(13)
                            onClicked: Backend.reconnectAndRefresh()
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: Theme.dp(18)
                        rowSpacing: Theme.dp(6)

                        Text {
                            text: "后端地址: " + Backend.serverUrl
                            font.pixelSize: Theme.dp(13)
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "实时通道: " + (Backend.wsConnected ? "WebSocket 已连接" : "正在重连…")
                            font.pixelSize: Theme.dp(13)
                            font.weight: Font.DemiBold
                            color: Backend.wsConnected ? Theme.success : Theme.warning
                        }

                        Text {
                            text: {
                                const pkg = Backend.sysInfo.package
                                const osInfo = Backend.sysInfo.os
                                const ver = pkg ? ("v" + pkg.version) : "-"
                                const plat = osInfo ? (osInfo.platform + " / " + osInfo.arch) : "-"
                                return "服务版本: " + ver + " (" + plat + ")"
                            }
                            font.pixelSize: Theme.dp(13)
                            color: Theme.textSecondary
                        }

                        Text {
                            text: "运行时长: " + Theme.formatUptime(Backend.healthInfo.uptime)
                            font.pixelSize: Theme.dp(13)
                            color: Theme.textSecondary
                        }
                    }

                    // Storage bar
                    ColumnLayout {
                        id: storageBox
                        Layout.fillWidth: true
                        spacing: Theme.dp(4)
                        readonly property real totalBytes: (Backend.sysInfo.storage && Backend.sysInfo.storage.total) ? Backend.sysInfo.storage.total : 0
                        readonly property real freeBytes: (Backend.sysInfo.storage && Backend.sysInfo.storage.free) ? Backend.sysInfo.storage.free : 0
                        readonly property real usedBytes: Math.max(0, totalBytes - freeBytes)
                        readonly property real usedRatio: totalBytes > 0 ? Math.min(1, usedBytes / totalBytes) : 0

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "存储空间"
                                font.pixelSize: Theme.dp(12)
                                font.weight: Font.DemiBold
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                            }
                            Text {
                                text: storageBox.totalBytes > 0
                                      ? ("已用 " + Theme.formatBytes(storageBox.usedBytes) + " / 共 " + Theme.formatBytes(storageBox.totalBytes) + "（剩余 " + Theme.formatBytes(storageBox.freeBytes) + "）")
                                      : "暂无存储信息"
                                font.pixelSize: Theme.dp(12)
                                color: Theme.textMuted
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Theme.dp(8)
                            radius: height / 2
                            color: Theme.sliderTrack

                            Rectangle {
                                width: parent.width * storageBox.usedRatio
                                height: parent.height
                                radius: parent.radius
                                color: storageBox.usedRatio > 0.88 ? Theme.danger : Theme.accent
                            }
                        }
                    }
                }
            }
        }
    }
}
