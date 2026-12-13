import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MusicCenter

// 针对微雪 5.5 寸 LCD 1440×2560 (横屏 2560×1440) 高分触屏定制
Window {
    id: window
    visible: true
    width: InitialWindowWidth
    height: InitialWindowHeight
    title: "Music Center"
    color: Theme.bgBase

    Binding {
        target: Theme
        property: "themeId"
        value: Backend.themeId
    }

    // 自适应横屏容器：树莓派 eglfs 竖屏 (1440×2560) 默认旋转 270° 为正向横屏，Qt Quick 自动映射触摸坐标
    Item {
        id: rootContainer
        readonly property int effectiveRotation: {
            if (RotationOverride >= 0) return ((RotationOverride % 360) + 360) % 360
            return (window.height > window.width) ? 270 : 0
        }
        readonly property bool swapAxes: effectiveRotation === 90 || effectiveRotation === 270
        width: swapAxes ? window.height : window.width
        height: swapAxes ? window.width : window.height
        anchors.centerIn: parent
        rotation: effectiveRotation

        Binding {
            target: Theme
            property: "uiScale"
            value: Math.max(0.8, rootContainer.width / 800.0)
        }

        // Frosted Glass Backdrop
        Backdrop {
            anchors.fill: parent
            backgroundUrl: Backend.selectedBackgroundUrl
        }

        readonly property bool anyOverlayOpen:
            queueDrawer.opened || volumePopover.opened || addToPlaylistSheet.opened || confirmDialog.opened

        readonly property bool swipeLocked:
            anyOverlayOpen || nowPlayingView.sliderDragging || (pager.currentIndex === 2 && playlistsView.inDetail)

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top ultra-slim page indicator bar (no bulky nav rail!)
            PageIndicatorBar {
                Layout.fillWidth: true
                Layout.topMargin: Theme.dp(4)
                currentIndex: pager.currentIndex
                wsConnected: Backend.wsConnected
                onPageSelected: function(idx) {
                    pager.setCurrentIndex(idx)
                }
            }

            // Full-screen SwipeView for 5 functional pages
            SwipeView {
                id: pager
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                interactive: !rootContainer.swipeLocked

                NowPlayingView {
                    id: nowPlayingView
                    onOpenVolume: volumePopover.opened = true
                    onOpenQueue: queueDrawer.opened = true
                }

                LibraryView {
                    id: libraryView
                    onAddToPlaylistRequested: function(hash, title) {
                        addToPlaylistSheet.openForTrack(hash, title)
                    }
                }

                PlaylistsView {
                    id: playlistsView
                }

                CdView {
                    id: cdView
                    onConfirmEjectRequested: {
                        confirmDialog.ask(
                            "弹出光盘",
                            "确认弹出当前光驱中的光盘吗？若正在播放 CD 将先停止播放。",
                            "确认弹出",
                            true,
                            function() { Backend.ejectCd() }
                        )
                    }
                }

                SettingsView {
                    id: settingsView
                }
            }

            // Persistent MiniPlayerBar on pages 1..4 (hidden on NowPlaying page 0)
            MiniPlayerBar {
                Layout.fillWidth: true
                visible: pager.currentIndex !== 0
                onOpenNowPlaying: pager.setCurrentIndex(0)
                onOpenVolume: volumePopover.opened = true
                onOpenQueue: queueDrawer.opened = true
            }
        }

        // Global Overlays
        QueueDrawer {
            id: queueDrawer
            anchors.fill: parent
            z: 20
        }

        VolumePopover {
            id: volumePopover
            anchors.fill: parent
            z: 25
        }

        AddToPlaylistSheet {
            id: addToPlaylistSheet
            anchors.fill: parent
            z: 30
        }

        ConfirmDialog {
            id: confirmDialog
            anchors.fill: parent
            z: 35
        }

        ToastBanner {
            id: toastBanner
            anchors.top: parent.top
            anchors.topMargin: Theme.dp(34)
            anchors.horizontalCenter: parent.horizontalCenter
            z: 40
        }

        Connections {
            target: Backend
            function onToastRequested(message, level) {
                toastBanner.show(message, level)
            }
        }
    }
}
