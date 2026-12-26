// Lexicat — a small English dictionary that looks up one word at a time.

#include <QGuiApplication>
#include <QFont>
#include <QFontDatabase>
#include <QIcon>
#include <QMouseEvent>
#include <QKeyEvent>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>
#include <QTimer>
#ifdef __GLIBC__
#include <malloc.h>
#endif
#ifdef Q_OS_WIN
#include <windows.h>
#endif

#include "backend.h"
#include "theme.h"
#include "translator.h"

#ifndef LEXICON_VERSION
#define LEXICON_VERSION "0.2.5"
#endif

namespace {
class WindowInputObserver final : public QObject {
#ifdef Q_OS_WIN
    using BoostClock = HRESULT (WINAPI *)(BOOL);
    BoostClock boost = nullptr;
    QTimer interaction;

public:
    WindowInputObserver()
    {
        if (const auto dcomp = LoadLibraryExW(L"dcomp.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32))
            boost = reinterpret_cast<BoostClock>(GetProcAddress(dcomp, "DCompositionBoostCompositorClock"));
        interaction.setSingleShot(true);
        // Keep a single balanced request through a burst of scroll events.
        connect(&interaction, &QTimer::timeout, this, [this] { boost(FALSE); });
    }

    ~WindowInputObserver() override
    {
        if (interaction.isActive())
            boost(FALSE);
    }
#endif

protected:
    bool eventFilter(QObject *window, QEvent *event) override
    {
#ifdef Q_OS_WIN
        if (boost && (event->type() == QEvent::Wheel || event->type() == QEvent::TouchUpdate
                      || event->type() == QEvent::Scroll || event->type() == QEvent::NativeGesture)) {
            if (interaction.isActive() || SUCCEEDED(boost(TRUE)))
                interaction.start(350);
        }
#endif
        if (event->type() == QEvent::MouseButtonPress) {
            const auto *press = static_cast<QMouseEvent *>(event);
            if (press->button() == Qt::LeftButton)
                QMetaObject::invokeMethod(window, "dismissToolbarFocus",
                                          Q_ARG(QVariant, QVariant(press->position())));
        } else if (event->type() == QEvent::KeyRelease) {
            // Shortcut handles presses. Ignore synthetic releases between key repeats.
            if (!static_cast<QKeyEvent *>(event)->isAutoRepeat()
                && window->metaObject()->indexOfMethod("finishWordNavigation()") >= 0)
                QMetaObject::invokeMethod(window, "finishWordNavigation");
        } else if (event->type() == QEvent::KeyPress || event->type() == QEvent::ShortcutOverride) {
            if (window->metaObject()->indexOfMethod("dismissNavigationTooltip()") >= 0)
                QMetaObject::invokeMethod(window, "dismissNavigationTooltip");
        }
        return false;
    }
};
}

int main(int argc, char *argv[])
{
#ifdef Q_OS_WIN
    // Before Qt creates a swap chain, let Windows report the actual DRR
    // cadence to this process. Older systems lack this optional DXGI API.
    if (const auto dxgi = LoadLibraryExW(L"dxgi.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32)) {
        using DisableVirtualization = HRESULT (WINAPI *)();
        const auto disable = reinterpret_cast<DisableVirtualization>(
            GetProcAddress(dxgi, "DXGIDisableVBlankVirtualization"));
        if (disable && FAILED(disable()))
            qWarning("DXGI could not disable virtual refresh timing");
    }
#endif
    QGuiApplication app(argc, argv);
    app.setApplicationName("lexicon");
    if (app.arguments().value(1) == "--export-legacy-wordbook")
        return Backend::exportLegacyWordbook(app.arguments().value(2)) ? 0 : 1;
    if (app.arguments().value(1) == "--migrate-storage")
        return Backend::prepareStorage() ? 0 : 1;
    // Qt on Windows appends an explicit display name to the workspace title
    // already branded by Main.qml. Keep the application ID and data path intact.
#ifndef Q_OS_WIN
    app.setApplicationDisplayName("Lexicat");
#endif
    app.setApplicationVersion(LEXICON_VERSION);

    // Matches the window to lexicon.desktop, so the compositor (Wayland app_id)
    // and the launcher pick up the installed icon.
    app.setDesktopFileName("lexicon");
#ifdef Q_OS_WIN
    app.setWindowIcon(QIcon(":/icons/lexicon.svg"));
#else
    app.setWindowIcon(QIcon::fromTheme("lexicon", QIcon(":/icons/lexicon.svg")));
#endif

    const QString textFamily = app.font().family();
    QString countDigitFamily = textFamily;
#ifndef Q_OS_ANDROID
    const int counts = QFontDatabase::addApplicationFont(":/fonts/LexiconMonoDigits.ttf");
    const auto countFamilies = QFontDatabase::applicationFontFamilies(counts);
    if (!countFamilies.isEmpty())
        countDigitFamily = countFamilies.first();

    const int digits = QFontDatabase::addApplicationFont(":/fonts/LexiconMonoStandardDigits.ttf");
    const auto digitFamilies = QFontDatabase::applicationFontFamilies(digits);
    if (!digitFamilies.isEmpty()) {
        QFont font = app.font();
        font.setFamilies(digitFamilies + font.families());
        app.setFont(font);
    }
#endif

    QQuickStyle::setStyle("Material");

    // Installed before anything is translated, and every qsTr() binding is
    // re-evaluated when the app or desktop language changes.
    Translator translator;
    app.installTranslator(&translator);

    Theme theme;
    Backend backend;

    const auto applyLanguage = [&] { translator.setOverride(backend.interfaceLanguage()); };
    QObject::connect(&backend, &Backend::interfaceLanguageChanged, &translator, applyLanguage);
    applyLanguage();

    QQmlApplicationEngine engine;
    QObject::connect(&translator, &Translator::changed, &engine, &QQmlEngine::retranslate);
    engine.rootContext()->setContextProperty("translator", &translator);
    engine.rootContext()->setContextProperty("theme", &theme);
    engine.rootContext()->setContextProperty("lexiconTextFamily", textFamily);
    engine.rootContext()->setContextProperty("lexiconCountDigitFamily", countDigitFamily);
    engine.rootContext()->setContextProperty("backend", &backend);
#if defined(Q_OS_ANDROID) || defined(LEXICON_MOBILE)
    engine.load(QUrl("qrc:/Mobile.qml"));
#else
    engine.load(QUrl("qrc:/Main.qml"));
#endif
    if (engine.rootObjects().isEmpty())
        return 1;

#ifdef __GLIBC__
    // Rebuilding a large Wordbook leaves free pages in the allocator. Return
    // them once a burst of edits settles, outside the save and navigation paths.
    QTimer reclaimPages;
    reclaimPages.setSingleShot(true);
    reclaimPages.setInterval(5000);
    QObject::connect(&backend, &Backend::notebookChanged, &reclaimPages, [&] { reclaimPages.start(); });
    QObject::connect(&reclaimPages, &QTimer::timeout, [] { malloc_trim(0); });
#endif

    WindowInputObserver inputObserver;
    engine.rootObjects().constFirst()->installEventFilter(&inputObserver);
    return app.exec();
}
