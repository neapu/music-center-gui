cmake_minimum_required(VERSION 3.31)
project(media-center-gui VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    Gui
    Network
    WebSockets
    Svg
    Quick
    QuickControls2
    QuickLayouts
    QuickEffects
)

qt_standard_project_setup(REQUIRES 6.12)

add_subdirectory(src)
