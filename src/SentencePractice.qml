import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: practice
    required property ModelSettings modelSettings
    signal lookupRequested(string term)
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
    readonly property bool canRecheck: reviewed && !!latest.clarification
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

    function choose(target, focusEditor = false) {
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
        if (focusEditor)
            draft.forceActiveFocus()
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

    function escaped(value) {
        return value.replace(/&/g, "&amp;").replace(/</g, "&lt;")
            .replace(/>/g, "&gt;").replace(/\n/g, "<br>")
    }

    function comparison(edit) {
        // Align words and punctuation so shared context stays neutral.
        const tokens = /[\w’']+|\s+|[^\w\s]/g
        const before = edit.original.match(tokens) ?? []
        const after = edit.replacement.match(tokens) ?? []
        const removed = token => edit.kind === "optional" ? escaped(token)
            : '<font color="#ff939b"><s>' + escaped(token) + '</s></font>'
        const added = token => '<font color="#91d9a4">' + escaped(token) + '</font>'
        if (before.length * after.length > 10000)
            return removed(edit.original) + "  →  " + added(edit.replacement)

        // Longest common subsequence, bounded for unusually long model replies.
        const lengths = Array.from({ length: before.length + 1 }, () => new Array(after.length + 1).fill(0))
        for (let i = before.length - 1; i >= 0; --i) {
            for (let j = after.length - 1; j >= 0; --j) {
                lengths[i][j] = before[i] === after[j] ? 1 + lengths[i+1][j+1]
                    : Math.max(lengths[i+1][j], lengths[i][j+1])
            }
        }
        let left = "", right = ""
        let i = 0, j = 0
        while (i < before.length || j < after.length) {
            if (before[i] === after[j]) {
                left += escaped(before[i++])
                right += escaped(after[j++])
            } else if (j === after.length || (i < before.length && lengths[i+1][j] >= lengths[i][j+1])) {
                left += removed(before[i++])
            } else {
                right += added(after[j++])
            }
        }
        return left + "  →  " + right
    }

    component Note: Label {
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: practice.muted
        font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
    }

    component Feedback: Column {
        id: feedback
        required property var attempt
        property bool interactive: false
        readonly property var edits: attempt?.edits ?? []

        // At most three edits. Match the entire draft to a known combination, even
        // after restarting. Never search a manually edited sentence for a match.
        function edited(mask) {
            let result = attempt.sentence
            const selected = edits.filter((edit, index) => mask & (1 << index))
            selected.sort((a, b) => b.start - a.start)
            for (const edit of selected)
                result = result.slice(0, edit.start) + edit.replacement
                    + result.slice(edit.start + edit.original.length)
            return result
        }

        readonly property int applied: {
            if (interactive && edits.length) {
                for (let mask = 0; mask < (1 << edits.length); ++mask)
                    if (edited(mask) === draft.text)
                        return mask
            }
            return -1
        }

        spacing: 8
        Column {
            width: parent.width
            visible: feedback.interactive && !!feedback.attempt?.usage
            spacing: 3
            Note { text: qsTr("Word use"); color: theme.accent }
            RowLayout {
                width: parent.width
                spacing: 6
                FontMetrics { id: usageMetrics; font: usage.font }
                Image {
                    // The verdict covers the target word, edits cover the whole sentence.
                    readonly property bool natural: feedback.attempt?.verdict === "natural"
                        && !feedback.edits.length && !feedback.attempt.suggestion && !feedback.attempt.clarification
                        && !feedback.attempt.correction && !feedback.attempt.optional && !feedback.attempt.revision
                    source: natural ? "qrc:/icons/natural.svg" : "qrc:/icons/attention.svg"
                    sourceSize: Qt.size(usage.font.pixelSize, usage.font.pixelSize)
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: Math.max(0, Math.round((usageMetrics.height - height) / 2))
                    Accessible.role: Accessible.Graphic
                    Accessible.name: natural ? qsTr("Natural") : qsTr("Needs review")
                }
                Note {
                    id: usage
                    Layout.fillWidth: true
                    text: feedback.attempt?.usage ?? ""
                    color: Window.window.textPrimary
                }
            }
        }
        Repeater {
            model: [
                { title: qsTr("Suggestion"), body: feedback.interactive ? attempt?.suggestion : "" },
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
        Repeater {
            model: feedback.interactive ? feedback.edits : []
            delegate: Column {
                id: change
                required property var modelData
                required property int index
                readonly property int bit: 1 << index
                readonly property bool used: feedback.applied >= 0 && (feedback.applied & bit) !== 0
                width: parent.width
                RowLayout {
                    width: parent.width
                    spacing: 4
                    Note {
                        Layout.fillWidth: true
                        textFormat: Text.StyledText
                        text: (change.modelData.kind === "optional" ? qsTr("Optional") + " · " : "")
                            + practice.comparison(change.modelData)
                        color: change.used ? theme.accent : Window.window.textPrimary
                    }
                    Button {
                        id: reason
                        flat: true
                        checkable: true
                        text: qsTr("Why?")
                        ClickCursor {}
                    }
                    Button {
                        visible: feedback.interactive && feedback.applied >= 0
                        enabled: !practice.pending
                        flat: true
                        text: change.used ? qsTr("Undo") : qsTr("Apply")
                        Accessible.name: text + " " + change.modelData.replacement
                        onClicked: {
                            if (feedback.applied >= 0)
                                draft.text = feedback.edited(feedback.applied ^ change.bit)
                        }
                        ClickCursor {}
                    }
                }
                Note { visible: reason.checked; text: change.modelData.why }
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
        columns: width >= hints.implicitWidth + 220 + choices.implicitWidth ? 2 : 1
        rowSpacing: 0
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Label {
                Layout.maximumWidth: Math.max(1, parent.width - lookup.width - choices.width - 2 * parent.spacing)
                text: practice.word
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: Typography.scaled(24, backend.fontSizePercent, Window.window)
            }
            ActionIcon {
                id: lookup
                glyph: "search"
                text: qsTr("Look up in Dictionary")
                onClicked: {
                    picker.checked = false
                    practice.hinted = true
                    practice.save()
                    practice.lookupRequested(practice.word)
                }
            }
            Row {
                id: choices
                spacing: 4
                ActionIcon {
                    glyph: "shuffle"
                    text: qsTr("Random word")
                    tooltipOnFocus: false
                    visible: backend.notebook.length > 1
                    enabled: !practice.pending
                    onClicked: practice.next()
                }
                ActionIcon {
                    id: picker
                    tooltipOnFocus: false
                    glyph: "list"
                    text: qsTr("Choose word")
                    enabled: !practice.pending
                    checkable: true
                    onClicked: {
                        query.clear()
                        if (checked)
                            query.forceActiveFocus()
                    }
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
                text: checked ? qsTr("Hide sentences") : qsTr("Show sentences")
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
                onClicked: practice.choose(modelData.word, true)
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

    component PracticeAction: Button {
        icon.width: 17
        icon.height: 17
        horizontalPadding: 12
        spacing: 6
        ClickCursor {}
    }

    Flow {
        width: parent.width
        visible: practice.available
        spacing: 8
        PracticeAction {
            id: submit
            icon.source: "qrc:/icons/spell-check.svg"
            highlighted: enabled
            text: practice.pending ? qsTr("Checking…") : practice.error ? qsTr("Retry") : qsTr("Check")
            enabled: !practice.pending && !practice.modelSettings.busy
                && (!practice.reviewed || practice.canRecheck)
                && draft.text.trim().length > 0 && draft.text.trim().length <= 3000
            onClicked: practice.check()
        }
        PracticeAction {
            visible: practice.reviewed
            enabled: !practice.pending
            icon.source: "qrc:/icons/edit.svg"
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
        }
        PracticeAction {
            id: past
            visible: practice.history.length > 0
            flat: true
            checkable: true
            icon.source: "qrc:/icons/history.svg"
            text: qsTr("History (%1)").arg(practice.history.length)
        }
    }

    Note {
        visible: practice.available && (!practice.reviewed || practice.canRecheck)
            && !practice.pending && text.length > 0
        text: draft.text.trim().length > 3000 ? qsTr("Use at most 3,000 characters.")
            : practice.error
        color: practice.error ? "#ff9ba0" : practice.muted
    }
    Note {
        visible: !!practice.latest && !practice.reviewed && !practice.challenge && !past.checked && currentFeedback.applied < 0
        text: qsTr("Previous attempt · %1").arg(practice.latest?.sentence ?? "")
    }
    Feedback {
        id: currentFeedback
        width: parent.width
        visible: !!practice.latest && !practice.challenge && !past.checked
        interactive: true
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
            Note {
                id: sentence
                property int expanded: -1
                color: Window.window.textPrimary
                linkColor: "#91d9a4"
                textFormat: Text.StyledText

                text: {
                    const source = modelData.sentence
                    const edits = modelData.edits ?? []
                    // Keep the original edit indices for the explanation links.
                    let html = ""
                    let cursor = 0
                    const indices = edits.map((_, i) => i).sort((a, b) => edits[a].start - edits[b].start)
                    for (const index of indices) {
                        const edit = edits[index]
                        html += practice.escaped(source.slice(cursor, edit.start))
                        if (edit.kind === "optional") {
                            html += '<a href="' + index + '">' + practice.escaped(edit.original) + '</a>'
                        } else {
                            html += '<font color="#ff939b"><s>' + practice.escaped(edit.original) + '</s></font> '
                                + '<a href="' + index + '">' + practice.escaped(edit.replacement) + '</a>'
                        }
                        cursor = edit.start + edit.original.length
                    }
                    return html + practice.escaped(source.slice(cursor))
                }
                onLinkActivated: link => expanded = expanded === Number(link) ? -1 : Number(link)
                HoverHandler { cursorShape: sentence.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
            }
            Note {
                visible: sentence.expanded >= 0
                readonly property var edit: modelData.edits?.[sentence.expanded]
                text: edit?.kind === "optional" ? qsTr("Optional · %1 — %2").arg(edit.replacement).arg(edit.why)
                    : edit?.why ?? ""
            }
            Feedback { width: parent.width; attempt: modelData }
        }
    }
}
