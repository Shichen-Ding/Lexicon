import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: practice
    required property ModelSettings modelSettings
    spacing: 12

    property string word: ""
    property var visited: []
    property var history: []
    property bool hinted: false
    property bool challenge: false
    property bool loading: false
    property bool pending: false
    property string error: ""
    readonly property var latest: history[0] ?? null
    readonly property bool reviewed: !!latest && latest.sentence.trim() === draft.text.trim()
    readonly property var entry: backend.notebook.find(item => item.word === word)
    readonly property var examples: {
        const saved = new Set()
        for (const sense of entry?.senses ?? [])
            for (const sentence of sense.sentences ?? [])
                saved.add(sentence)
        return Array.from(saved)
    }
    readonly property bool available: !!entry
    readonly property color muted: Window.window.textSecondary

    function save() {
        if (!loading && word)
            backend.savePracticeDraft(word, draft.text, hinted, challenge)
    }

    function choose(target) {
        loading = true
        word = target
        const saved = target ? backend.sentencePractice(target) : {}
        history = saved.history ?? []
        hinted = !!saved.hinted
        challenge = !!saved.challenge
        draft.text = saved.draft ?? ""
        // An overdue review should start without revealing the previous answer.
        if (reviewed && saved.due > 0 && saved.due <= Date.now()) {
            challenge = true
            hinted = false
            draft.clear()
        }
        meaning.checked = false
        sentences.checked = false
        past.checked = false
        picker.checked = false
        error = ""
        loading = false
        save()
    }

    function next() {
        visited = visited.concat([word])
        let target = backend.nextPracticeWord(visited)
        if (!target) {
            visited = [word]
            target = backend.nextPracticeWord(visited)
        }
        choose(target)
        draft.forceActiveFocus()
    }

    function resume() {
        if (visible && !pending && !available)
            choose(backend.nextPracticeWord([]))
    }

    function check() {
        if (!submit.enabled || !modelSettings.modelReady())
            return
        error = ""
        picker.checked = false
        pending = true
        backend.checkPracticeSentence(word, modelSettings.provider.endpoint,
                                      modelSettings.provider.model, modelSettings.apiKey)
    }

    Component.onCompleted: resume()
    onVisibleChanged: Qt.callLater(resume)
    Connections {
        target: backend
        function onNotebookChanged() { Qt.callLater(practice.resume) }
        function onPracticeChecked(target, message) {
            if (target !== practice.word)
                return
            practice.pending = false
            practice.error = message
            if (!message) {
                practice.history = backend.sentencePractice(target).history
                practice.challenge = false
            }
            practice.resume()
        }
    }

    component Note: Label {
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: practice.muted
        font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
    }

    component Feedback: Column {
        required property var attempt
        spacing: 8
        Repeater {
            model: [
                { title: qsTr("Word use"), body: attempt?.usage },
                { title: qsTr("Correction"), body: attempt?.correction },
                { title: qsTr("Optional"), body: attempt?.optional },
                { title: qsTr("Suggested revision"), body: attempt?.revision }
            ]
            delegate: Column {
                required property var modelData
                width: parent.width
                visible: !!modelData.body
                spacing: 3
                Note { text: modelData.title; color: theme.accent }
                Note { text: modelData.body ?? ""; color: Window.window.textPrimary }
            }
        }
    }

    Note {
        visible: !practice.available
        text: qsTr("Save a word in Wordbook to start practising here.")
    }

    component HintButton: Button {
        flat: true
        checkable: true
        onClicked: {
            if (checked) {
                practice.hinted = true
                practice.save()
            }
        }
        ClickCursor {}
    }

    GridLayout {
        width: parent.width
        visible: practice.available
        columns: width >= hints.implicitWidth + 220 ? 2 : 1
        rowSpacing: 0
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Label {
                Layout.maximumWidth: Math.max(1, parent.width - picker.width - 4)
                text: practice.word
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: Typography.scaled(24, backend.fontSizePercent, Window.window)
            }
            ActionIcon {
                id: picker
                glyph: "search"
                text: qsTr("Choose a Wordbook word")
                enabled: !practice.pending
                checkable: true
                onClicked: {
                    query.clear()
                    if (checked)
                        query.forceActiveFocus()
                }
            }
            Item { Layout.fillWidth: true }
        }
        RowLayout {
            id: hints
            spacing: 4
            HintButton {
                id: meaning
                text: checked ? qsTr("Hide meaning") : qsTr("Show meaning")
            }
            HintButton {
                id: sentences
                visible: practice.examples.length > 0
                text: checked ? qsTr("Hide sentences") : qsTr("My sentences")
            }
        }
    }

    Column {
        visible: picker.checked && practice.available
        width: parent.width
        spacing: 4
        WordSearchField {
            id: query
            width: parent.width
            neutralBorder: true
            prompt: qsTr("Find a Wordbook word")
            onAccepted: if (matches.currentItem) matches.currentItem.click()
            Keys.onDownPressed: matches.incrementCurrentIndex()
            Keys.onUpPressed: matches.decrementCurrentIndex()
            Keys.onEscapePressed: picker.checked = false
        }
        ListView {
            id: matches
            width: parent.width
            height: Math.min(180, contentHeight)
            clip: true
            model: visible ? backend.notebook.filter(item =>
                item.word.toLowerCase().includes(query.text.trim().toLowerCase())) : []
            delegate: ItemDelegate {
                required property var modelData
                width: matches.width
                text: modelData.word
                highlighted: ListView.isCurrentItem
                onClicked: {
                    practice.choose(modelData.word)
                    draft.forceActiveFocus()
                }
                ClickCursor {}
            }
            ScrollBar.vertical: ScrollBar {}
        }
        Note { visible: !matches.count; text: qsTr("No matching words.") }
    }

    Note {
        visible: meaning.checked
        text: practice.entry?.senses.map(s => [s.partOfSpeech, s.definition].filter(Boolean).join(" · ")).join("\n") ?? ""
    }
    Repeater {
        model: sentences.checked ? practice.examples : []
        delegate: Note {
            required property string modelData
            text: qsTr("“%1”").arg(modelData)
            font.italic: true
        }
    }
    Note {
        visible: practice.challenge && !!practice.latest
        text: practice.latest?.challenge ?? ""
    }

    WritingEditor {
        id: draft
        width: parent.width
        visible: practice.available
        minimumHeight: 104
        prompt: qsTr("Write a sentence using “%1”…").arg(practice.word)
        Accessible.name: prompt
        readOnly: practice.pending
        onTextChanged: {
            practice.error = ""
            practice.save()
        }
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return && event.modifiers & Qt.ControlModifier) {
                practice.check()
                event.accepted = true
            }
        }
    }

    Flow {
        width: parent.width
        visible: practice.available
        spacing: 8
        Button {
            id: submit
            visible: !practice.reviewed
            highlighted: enabled
            text: practice.pending ? qsTr("Checking…") : practice.error ? qsTr("Retry") : qsTr("Check sentence")
            enabled: !practice.pending && !practice.modelSettings.busy && !practice.reviewed
                && draft.text.trim().length > 0 && draft.text.trim().length <= 3000
            onClicked: practice.check()
            ClickCursor {}
        }
        Button {
            visible: practice.reviewed
            text: qsTr("Try another context")
            onClicked: {
                meaning.checked = false
                sentences.checked = false
                past.checked = false
                practice.hinted = false
                practice.challenge = true
                draft.clear()
                draft.forceActiveFocus()
            }
            ClickCursor {}
        }
        Button {
            text: qsTr("Random word")
            flat: true
            visible: backend.notebook.length > 1
            enabled: !practice.pending
            onClicked: practice.next()
            ClickCursor {}
        }
        Button {
            id: past
            visible: practice.history.length > 0
            flat: true
            checkable: true
            text: qsTr("History (%1)").arg(practice.history.length)
            ClickCursor {}
        }
    }

    Note {
        visible: practice.available && !practice.reviewed && !practice.pending
        text: draft.text.trim().length > 3000 ? qsTr("Use at most 3,000 characters.")
            : practice.error || qsTr("Check sends the word, sentence and any active prompt to your AI provider.")
        color: practice.error ? "#ff9ba0" : practice.muted
    }
    Note {
        visible: !!practice.latest && !practice.reviewed && !practice.challenge && !past.checked
        text: qsTr("Previous attempt · %1").arg(practice.latest?.sentence ?? "")
    }
    Feedback {
        width: parent.width
        visible: !!practice.latest && !practice.challenge && !past.checked
        attempt: practice.latest
    }

    Repeater {
        model: past.checked ? practice.history : []
        delegate: Column {
            required property var modelData
            width: parent.width
            spacing: 6
            Rectangle { width: parent.width; height: 1; color: Window.window.lineColor }
            Note {
                text: [new Date(modelData.time).toLocaleString(Qt.locale(), Locale.ShortFormat),
                       modelData.revised ? qsTr("Revision") : "", modelData.hinted ? qsTr("With hint") : ""]
                      .filter(Boolean).join(" · ")
            }
            Note { visible: !!modelData.prompt; text: modelData.prompt ?? "" }
            Note { text: modelData.sentence; color: Window.window.textPrimary }
            Feedback { width: parent.width; attempt: modelData }
        }
    }
}
