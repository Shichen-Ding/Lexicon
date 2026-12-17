HEADERS += $$PWD/src/notebookbackup.h $$PWD/src/notebookstore.h
SOURCES += $$PWD/src/notebookbackup.cpp $$PWD/src/notebookstore.cpp

win32 {
    INCLUDEPATH += "$$(STORAGE_ROOT)/include"
    LIBS += -L"$$(STORAGE_ROOT)/lib" -lzstd_static
} else {
    LIBS += -lzstd
}
LIBS += -lmsgpack-c -lbrotlienc -lbrotlidec -lbrotlicommon
