HEADERS += $$PWD/src/notebookbackup.h
SOURCES += $$PWD/src/notebookbackup.cpp
win32 {
    INCLUDEPATH += "$$(BROTLI_ROOT)/include"
    LIBS += -L"$$(BROTLI_ROOT)/lib"
}
LIBS += -lbrotlienc -lbrotlidec -lbrotlicommon
