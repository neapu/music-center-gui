set(EXE_NAME ${PROJECT_NAME})

qt_add_executable(${EXE_NAME}
    main.cpp
    core/AppConfig.h
    core/AppConfig.cpp
    core/LrcParser.h
    core/LrcParser.cpp
    core/PlayerWsClient.h
    core/PlayerWsClient.cpp
    core/ApiClient.h
    core/ApiClient.cpp
    core/MusicCenterController.h
    core/MusicCenterController.cpp
)

set_source_files_properties(qml/theme/Theme.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(${EXE_NAME}
    URI MusicCenter
    VERSION 1.0
    QML_FILES
        Main.qml
        qml/theme/Theme.qml
        qml/components/SvgIcon.qml
        qml/components/RoundedImage.qml
        qml/components/Backdrop.qml
        qml/components/GlassCard.qml
        qml/components/TouchButton.qml
        qml/components/TouchSlider.qml
        qml/components/PageIndicatorBar.qml
        qml/components/MiniPlayerBar.qml
        qml/components/QueueDrawer.qml
        qml/components/VolumePopover.qml
        qml/components/AddToPlaylistSheet.qml
        qml/components/ConfirmDialog.qml
        qml/components/ToastBanner.qml
        qml/views/NowPlayingView.qml
        qml/views/LibraryView.qml
        qml/views/PlaylistsView.qml
        qml/views/CdView.qml
        qml/views/SettingsView.qml
    RESOURCES
        assets/icons/play.svg
        assets/icons/pause.svg
        assets/icons/skip-back.svg
        assets/icons/skip-forward.svg
        assets/icons/repeat.svg
        assets/icons/repeat-1.svg
        assets/icons/shuffle.svg
        assets/icons/arrow-right.svg
        assets/icons/stop-circle.svg
        assets/icons/volume-2.svg
        assets/icons/volume-x.svg
        assets/icons/list-music.svg
        assets/icons/music.svg
        assets/icons/disc.svg
        assets/icons/eject.svg
        assets/icons/refresh-cw.svg
        assets/icons/settings.svg
        assets/icons/plus.svg
        assets/icons/trash-2.svg
        assets/icons/chevron-left.svg
        assets/icons/check.svg
        assets/icons/image.svg
        assets/icons/wifi.svg
        assets/icons/wifi-off.svg
        assets/icons/x.svg
        assets/icons/minus.svg
)

qt_add_resources(${EXE_NAME} "app_fonts"
    BIG_RESOURCES
    PREFIX "/fonts"
    BASE "${CMAKE_SOURCE_DIR}/assets/fonts"
    FILES
        "${CMAKE_SOURCE_DIR}/assets/fonts/NotoSansCJK-Regular.ttc"
        "${CMAKE_SOURCE_DIR}/assets/fonts/NotoSansCJK-Bold.ttc"
)

set_target_properties(${EXE_NAME} PROPERTIES
    BUILD_RPATH "$ORIGIN/qt/lib"
    INSTALL_RPATH "$ORIGIN/qt/lib"
)

target_link_libraries(${EXE_NAME} PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Network
    Qt6::WebSockets
    Qt6::Svg
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::QuickLayouts
    Qt6::QuickEffects
)
