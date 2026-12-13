set(EXE_NAME ${PROJECT_NAME})

find_package(Qt6 REQUIRED COMPONENTS Quick)

qt_add_executable(${EXE_NAME} main.cpp)

qt_add_qml_module(${EXE_NAME} URI MusicCenter
    QML_FILES
        Main.qml
)

target_link_libraries(${EXE_NAME} PRIVATE Qt6::Quick)