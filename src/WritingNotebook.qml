import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

Column {
    id: notebook
    spacing: 16

    required property ModelSettings modelSettings
    signal scrollRequested(real position)
    property bool refiningDraft: false
    property string status: ""
    property string original: ""
    property string refinement: ""
    property string editorNotes: ""
    property bool refinementApplied: false
    signal lookupRequested(string term)
    readonly property bool writingBusy: modelSettings.busy

    function requestRefinement() {
        if (!modelSettings.modelReady())
            return

        status = ""
        refinement = ""
        editorNotes = ""
        refinementApplied = false
        refiningDraft = true
        backend.refineWriting(freeDraft.text, modelSettings.provider.endpoint, modelSettings.provider.model, modelSettings.apiKey)
    }

    Connections {
        target: backend

        function onWritingRefined(input, output, notes, error) {
            notebook.refiningDraft = false
            notebook.status = error
            if (!error) {
                notebook.original = input
                notebook.refinement = output
                notebook.editorNotes = notes
            }
        }
    }

    PageHeading {
        width: parent.width
        page: "notepad"
        title: qsTr("Notepad")
    }

    TabBar {
        id: notebookPage
        width: parent.width
        background: Rectangle {
            color: "transparent"
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Qt.alpha(theme.accent, 0.2)
            }
        }

        TabButton {
            ClickCursor {}
            width: implicitWidth
            text: qsTr("Sentences")
            font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
        }

        TabButton {
            ClickCursor {}
            width: implicitWidth
            text: qsTr("My usage")
            font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
        }

        TabButton {
            ClickCursor {}
            width: implicitWidth
            text: qsTr("Free writing")
            font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
        }

        TabButton {
            ClickCursor {}
            width: implicitWidth
            text: qsTr("Guided writing")
            font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
        }
    }

    Label {
        width: parent.width
        visible: notebookPage.currentIndex === 2 && notebook.status.length > 0
        text: notebook.status
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: "#ff9ba0"
    }

    Column {
        id: freeWriting
        width: parent.width
        visible: notebookPage.currentIndex === 2
        spacing: 12

        WritingEditor {
            id: freeDraft
            width: parent.width
            minimumHeight: 320
            prompt: qsTr("Start writing…")
            Accessible.name: qsTr("Notepad draft")

            property bool loaded: false
            Component.onCompleted: {
                text = backend.writingDraft()
                loaded = true
            }
            onTextChanged: {
                if (loaded)
                    backend.saveWritingDraft(text)
            }
        }

        Flow {
            width: parent.width
            spacing: 8

            Button {
                ClickCursor {}
                icon.source: "qrc:/icons/wand.svg"
                icon.width: 18
                icon.height: 18
                highlighted: enabled
                text: notebook.refiningDraft
                    ? qsTr("Refining…") : qsTr("Refine draft")
                enabled: freeDraft.text.trim().length > 0 && !notebook.writingBusy
                onClicked: notebook.requestRefinement()
            }

            Button {
                ClickCursor {}
                text: qsTr("View revision")
                visible: notebook.refinement.length > 0
                onClicked: notebook.scrollRequested(freeWriting.y + refinementSection.y)
            }
        }

        Label {
            width: parent.width
            text: qsTr("Refine draft sends your draft and Wordbook headwords to the configured model.")
            wrapMode: Text.Wrap
            opacity: 0.78
            font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
        }

        WritingFeedback {
            id: refinementSection
            width: parent.width
            revision: notebook.refinement
            notes: notebook.editorNotes
            original: notebook.original
            draft: freeDraft.text
            applied: notebook.refinementApplied
            onApplyRequested: {
                freeDraft.text = notebook.refinement
                notebook.refinementApplied = true
            }
        }
    }

    StructuredExercise {
        id: practice
        width: parent.width
        visible: notebookPage.currentIndex === 3
        modelSettings: notebook.modelSettings
        onScrollRequested: (position) => notebook.scrollRequested(practice.y + position)
        onLookupRequested: (term) => notebook.lookupRequested(term)
    }

    SentencePractice {
        width: parent.width
        visible: notebookPage.currentIndex === 0
        modelSettings: notebook.modelSettings
        onLookupRequested: (term) => notebook.lookupRequested(term)
    }

    SentenceUsage {
        width: parent.width
        visible: notebookPage.currentIndex === 1
    }
}
