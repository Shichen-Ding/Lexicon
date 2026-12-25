HEADERS += $$PWD/src/notebookrow.h $$PWD/src/notebookbackup.h $$PWD/src/notebookstore.h
SOURCES += $$PWD/src/sentencetimeline.cpp $$PWD/src/notebookbackup.cpp $$PWD/src/notebookstore.cpp

LEXICON_STORAGE = $$(STORAGE_ROOT)
!isEmpty(LEXICON_STORAGE) {
    INCLUDEPATH += "$$(STORAGE_ROOT)/include"
    LIBS += -L"$$(STORAGE_ROOT)/lib"
}
win32 {
    LIBS += -lzstd_static
} else {
    LIBS += -lzstd
}
LIBS += -lmsgpack-c -lbrotlienc -lbrotlidec -lbrotlicommon
