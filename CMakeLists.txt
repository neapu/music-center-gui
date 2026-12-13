cmake_minimum_required(VERSION 3.31)
project(media-center-gui VERSION 1.0.0)
set(CMAKE_CXX_STANDARD 23)

find_package(Qt6 REQUIRED COMPONENTS Core)

qt_standard_project_setup(REQUIRES 6.12)

# add_subdirectory(assets)
add_subdirectory(src)