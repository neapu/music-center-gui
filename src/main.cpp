#include "core/AppConfig.h"
#include "core/MusicCenterController.h"

#include <QCommandLineOption>
#include <QCommandLineParser>
#include <QDebug>
#include <QDir>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

namespace {
void tryLoadBundledFonts(QGuiApplication &app)
{
    const QString appDir = QCoreApplication::applicationDirPath();
    const QStringList searchDirs = {
        QStringLiteral(":/fonts"),
        appDir + QStringLiteral("/assets/fonts"),
        appDir + QStringLiteral("/../assets/fonts"),
        QStringLiteral("/usr/share/fonts/opentype/noto"),
        QStringLiteral("/usr/share/fonts/truetype/wqy"),
    };

    QStringList loadedFamilies;
    const QStringList filters = {
        QStringLiteral("*.ttf"),
        QStringLiteral("*.otf"),
        QStringLiteral("*.ttc"),
    };

    for (const QString &dirPath : searchDirs) {
        QDir dir(dirPath);
        if (!dir.exists()) {
            continue;
        }
        const QStringList files = dir.entryList(filters, QDir::Files, QDir::Name);
        for (const QString &file : files) {
            const QString fullPath = dir.absoluteFilePath(file);
            const int fontId = QFontDatabase::addApplicationFont(fullPath);
            if (fontId >= 0) {
                const QStringList fams = QFontDatabase::applicationFontFamilies(fontId);
                for (const QString &f : fams) {
                    if (!loadedFamilies.contains(f)) {
                        loadedFamilies.append(f);
                    }
                }
                qInfo() << "Loaded font file:" << fullPath << "families:" << fams;
            }
        }
        if (!loadedFamilies.isEmpty()) {
            break;
        }
    }

    if (loadedFamilies.isEmpty()) {
        qWarning() << "No bundled CJK fonts found in assets/fonts; falling back to system font";
        return;
    }

    const QStringList preferred = {
        QStringLiteral("Noto Sans CJK SC"),
        QStringLiteral("Noto Sans SC"),
        QStringLiteral("WenQuanYi Micro Hei"),
    };
    QString chosen = loadedFamilies.constFirst();
    for (const QString &pref : preferred) {
        if (loadedFamilies.contains(pref)) {
            chosen = pref;
            break;
        }
    }
    app.setFont(QFont(chosen));
    qInfo() << "Using application font family:" << chosen;
}
} // namespace

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("MusicCenter"));
    app.setApplicationName(QStringLiteral("MusicCenterGUI"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Music Center 5.5\" Touch GUI"));
    parser.addHelpOption();
    parser.addVersionOption();

    const QCommandLineOption serverOpt(
        {QStringLiteral("s"), QStringLiteral("server")},
        QStringLiteral("Music Center backend base URL (default: $MUSIC_CENTER_URL or http://127.0.0.1:3000)"),
        QStringLiteral("url"));
    const QCommandLineOption widthOpt(
        QStringLiteral("width"),
        QStringLiteral("Initial window width on desktop platforms"),
        QStringLiteral("px"),
        QStringLiteral("1280"));
    const QCommandLineOption heightOpt(
        QStringLiteral("height"),
        QStringLiteral("Initial window height on desktop platforms"),
        QStringLiteral("px"),
        QStringLiteral("720"));
    const QCommandLineOption rotateOpt(
        QStringLiteral("rotate"),
        QStringLiteral("Override screen rotation in degrees (0, 90, 180, 270; default auto: 270 for portrait)"),
        QStringLiteral("deg"),
        QStringLiteral("-1"));
    parser.addOption(serverOpt);
    parser.addOption(widthOpt);
    parser.addOption(heightOpt);
    parser.addOption(rotateOpt);
    parser.process(app);

    tryLoadBundledFonts(app);

    const AppConfig config(parser.value(serverOpt));
    const bool isEglfs = QGuiApplication::platformName().contains(QStringLiteral("eglfs"), Qt::CaseInsensitive);
    const int initialWidth = isEglfs ? 2560 : qMax(640, parser.value(widthOpt).toInt());
    const int initialHeight = isEglfs ? 1440 : qMax(360, parser.value(heightOpt).toInt());
    const int rotationOverride = parser.value(rotateOpt).toInt();

    qInfo() << "Starting Music Center GUI | platform:" << QGuiApplication::platformName()
            << "| backend:" << config.baseUrl();

    MusicCenterController controller(config);

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("Backend"), &controller);
    engine.rootContext()->setContextProperty(QStringLiteral("IsEglfs"), isEglfs);
    engine.rootContext()->setContextProperty(QStringLiteral("InitialWindowWidth"), initialWidth);
    engine.rootContext()->setContextProperty(QStringLiteral("InitialWindowHeight"), initialHeight);
    engine.rootContext()->setContextProperty(QStringLiteral("RotationOverride"), rotationOverride);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(EXIT_FAILURE); },
        Qt::QueuedConnection);

    engine.loadFromModule(QStringLiteral("MusicCenter"), QStringLiteral("Main"));
    controller.start();

    return app.exec();
}
