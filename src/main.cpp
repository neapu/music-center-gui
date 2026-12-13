#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QDebug>
#include <cstdlib>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    qInfo() << "Starting app";

    // const int fontId = QFontDatabase::addApplicationFont(
    //     QStringLiteral(":/fonts/NotoSansSC-VariableFont_wght.ttf"));
    // if (fontId < 0) {
    //     qCritical("Failed to load Noto Sans SC application font");
    //     return EXIT_FAILURE;
    // }

    // const QStringList fontFamilies = QFontDatabase::applicationFontFamilies(fontId);
    // if (fontFamilies.isEmpty()) {
    //     qCritical("Noto Sans SC application font has no font family");
    //     return EXIT_FAILURE;
    // }
    // app.setFont(QFont(fontFamilies.constFirst()));

    QQmlApplicationEngine engine;
    engine.loadFromModule("MusicCenter", "Main");
    return app.exec();
}