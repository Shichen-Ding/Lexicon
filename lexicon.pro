QT += core gui qml quick quickcontrols2 network

CONFIG += c++17 release
TARGET = lexicon
VERSION = 0.2.4
macx {
    TARGET = Lexicon
    QMAKE_TARGET_BUNDLE_PREFIX = io.github.shichen-ding
    QMAKE_MACOSX_DEPLOYMENT_TARGET = 14.0
    ICON = $$PWD/src/icons/lexicon.icns
    LIBS += -framework Security
}
TEMPLATE = app

HEADERS += \
    src/backend.h \
    src/dictionary.h \
    src/pronunciation.h \
    src/theme.h \
    src/translator.h

SOURCES += \
    src/main.cpp \
    src/backend.cpp \
    src/githubsync.cpp \
    src/dictionary.cpp \
    src/pronunciation.cpp \
    src/theme.cpp \
    src/translator.cpp

RESOURCES += src/resources.qrc src/cmudict.qrc

win32 {
    RC_ICONS = $$PWD/src/icons/lexicon.ico
    LIBS += -ladvapi32
    msvc: QMAKE_CXXFLAGS += /utf-8
}

include(storage.pri)
