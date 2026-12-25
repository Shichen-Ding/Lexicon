import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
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
    property string assistance: "hint"
    property bool hinted: false
    property bool challenge: false
    property bool loading: false
    property bool pending: false
    property string error: ""
    readonly property var latest: history[0] ?? null
    readonly property bool reviewed: !!latest && latest.sentence.trim() === draft.text.trim()
    readonly property bool canRecheck: reviewed && !!latest.clarification
    readonly property var entry: {
        const wordIndex = backend.notebookHeadwords.indexOf(word)
        return wordIndex < 0 ? null : backend.notebookEntry(wordIndex)
    }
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
        assistance = "hint"
        assistanceScroll.contentItem.contentY = 0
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
    onVisibleChanged: {
        if (visible) {
            assistance = "hint"
            Qt.callLater(resume)
        }
    }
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

    Item {
        width: parent.width
        visible: practice.available
        height: Math.max(52, Typography.scaled(58, backend.fontSizePercent, Window.window))

        FontMetrics {
            id: wordMetrics
            font.family: target.font.family
            font.pixelSize: Typography.scaled(32, backend.fontSizePercent, Window.window)
        }

        // Reserve the same space on both sides so the word stays on the editor axis.
        Label {
            id: target
            anchors.centerIn: parent
            width: Math.max(1, parent.width - 2 * (choices.width + 4))
            height: parent.height
            text: practice.word
            textFormat: Text.PlainText
            color: theme.accent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            // Shrink long phrases to fit two lines before resorting to elision.
            readonly property real naturalWidth: wordMetrics.advanceWidth(text)
            font.pixelSize: {
                const lines = naturalWidth > width && /\s/.test(text) ? 2 : 1
                const scale = Math.min(1, (lines === 2 ? 1.8 : 1) * width / Math.max(1, naturalWidth),
                                       height / (lines * wordMetrics.height))
                return Math.max(Typography.scaled(15, backend.fontSizePercent, Window.window),
                                Math.floor(wordMetrics.font.pixelSize * scale))
            }
            font.weight: Font.Normal
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            HoverHandler { id: wordHover }
            TapHandler { onTapped: if (target.truncated) fullWord.show(practice.word, 4000) }
            HoverTip {
                id: fullWord
                visible: target.truncated && wordHover.hovered
                text: practice.word
                width: Math.min(implicitWidth, practice.width)
            }
        }

        Row {
            id: choices
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            readonly property int size: practice.width < 340 ? 26 : 36
            ActionIcon {
                width: choices.size
                padding: 4
                glyph: "search"
                text: qsTr("Look up in Dictionary")
                onClicked: {
                    picker.checked = false
                    practice.hinted = true
                    practice.save()
                    practice.lookupRequested(practice.word)
                }
            }
            ActionIcon {
                width: choices.size
                padding: 4
                glyph: "shuffle"
                text: qsTr("Random word")
                tooltipOnFocus: false
                enabled: !practice.pending && backend.notebookSize > 1
                onClicked: practice.next()
            }
            ActionIcon {
                id: picker
                width: choices.size
                padding: 4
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
            model: visible ? backend.notebookHeadwords.filter(item =>
                item.toLowerCase().includes(query.text.trim().toLowerCase())) : []
            delegate: ItemDelegate {
                required property var modelData
                width: matches.width
                text: modelData
                highlighted: ListView.isCurrentItem
                onClicked: practice.choose(modelData, true)
                ClickCursor {}
            }
            ScrollBar.vertical: ScrollBar {}
        }
        Note { visible: !matches.count; text: qsTr("No matching words.") }
    }

    // Keep the slot in the column even when the panel is dismissed.
    Item {
        width: parent.width
        visible: practice.available
        height: Math.max(48, assistanceText.font.pixelSize * 3 + 6)

        Rectangle {
            anchors.fill: parent
            visible: !!practice.assistance
            color: Window.window.surfaceColor
            radius: Window.window.searchRadius

            ScrollView {
                id: assistanceScroll
                anchors.fill: parent
                anchors.margins: 6
                anchors.leftMargin: 14
                anchors.rightMargin: dismiss.width
                clip: true
                contentWidth: availableWidth
                contentHeight: Math.max(availableHeight, assistanceText.implicitHeight)
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                Note {
                    id: assistanceText
                    width: Math.max(1, assistanceScroll.availableWidth - 10)
                    y: Math.max(0, (assistanceScroll.availableHeight - implicitHeight) / 2)
                    font.italic: practice.assistance === "examples"
                    text: {
                        switch (practice.assistance) {
                        case "meaning":
                            return (practice.entry?.senses ?? []).map(s =>
                                [s.partOfSpeech, s.definition].filter(Boolean).join(" · ")).join("\n")
                        case "examples":
                            return practice.examples.map(s => qsTr("“%1”").arg(s)).join("\n")
                        case "hint":
                            return (practice.challenge && practice.latest?.challenge)
                                || qsTr("Write a sentence using “%1”…").arg(practice.word)
                        default:
                            return ""
                        }
                    }
                    onTextChanged: assistanceScroll.contentItem.contentY = 0
                }
            }

            ActionIcon {
                id: dismiss
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                glyph: "clear"
                text: qsTr("Hide assistance")
                ink: practice.muted
                focusPolicy: Qt.TabFocus
                onClicked: practice.assistance = ""
            }
        }
    }

    component AssistanceButton: Button {
        required property string category
        flat: true
        focusPolicy: Qt.TabFocus
        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
        font.weight: Font.Normal
        leftPadding: practice.width < 330 ? 4 : 9
        rightPadding: leftPadding
        verticalPadding: 4
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        implicitHeight: Math.max(34, implicitContentHeight + 10)
        topInset: 0
        bottomInset: 0
        Material.foreground: practice.assistance === category ? theme.accent : practice.muted
        Accessible.checkable: true
        Accessible.checked: practice.assistance === category
        onClicked: {
            practice.assistance = practice.assistance === category ? "" : category
            if (practice.assistance && category !== "hint" && !practice.hinted) {
                practice.hinted = true
                practice.save()
            }
        }
        ClickCursor {}
    }

    Rectangle {
        id: writingBox
        width: parent.width
        visible: practice.available
        height: draft.height + toolbar.height + 6
        color: Window.window.surfaceColor
        radius: Window.window.searchRadius + 2
        border.color: draft.activeFocus ? Qt.alpha(Window.window.textSecondary, 0.48) : Window.window.lineColor

        WritingEditor {
            id: draft
            width: parent.width
            minimumHeight: Math.max(88, font.pixelSize * 6)
            prompt: qsTr("Write your sentence…")
            embedded: true
            placeholderTextColor: practice.muted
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
            id: toolbar
            x: 8
            y: draft.height
            width: parent.width - 16
            AssistanceButton {
                category: "hint"
                text: qsTr("Hint")
                icon.source: "qrc:/icons/lightbulb.svg"
                icon.width: 16
                icon.height: 16
                spacing: 4
            }
            AssistanceButton {
                category: "meaning"
                text: qsTr("Meaning")
            }
            AssistanceButton {
                category: "examples"
                text: qsTr("Examples")
                enabled: practice.examples.length > 0
            }
        }
    }

    component PracticeAction: Button {
        icon.width: 17
        icon.height: 17
        leftPadding: practice.width < 330 ? 6 : 12
        rightPadding: leftPadding
        spacing: 6
        ClickCursor {}
    }

    RowLayout {
        width: parent.width
        visible: practice.available
        spacing: 4
        PracticeAction {
            id: past
            enabled: practice.history.length > 0
            flat: true
            checkable: true
            Material.foreground: checked ? theme.accent : practice.muted
            icon.source: "qrc:/icons/history.svg"
            text: qsTr("History (%1)").arg(practice.history.length)
        }
        Item { Layout.fillWidth: true }
        PracticeAction {
            id: submit
            icon.source: "qrc:/icons/spell-check.svg"
            Material.foreground: theme.accentForeground
            background: Rectangle {
                implicitHeight: 38
                radius: height / 2
                color: !submit.enabled ? Qt.alpha(Window.window.textPrimary, 0.12)
                     : submit.down ? Qt.darker(theme.accent, 1.1)
                     : submit.hovered || submit.visualFocus ? Qt.lighter(theme.accent, 1.1) : theme.accent
            }
            text: practice.pending ? qsTr("Checking…") : practice.error ? qsTr("Retry") : qsTr("Check")
            enabled: !practice.pending && !practice.modelSettings.busy
                && (!practice.reviewed || practice.canRecheck)
                && draft.text.trim().length > 0 && draft.text.trim().length <= 3000
            onClicked: practice.check()
        }
    }

    PracticeAction {
        anchors.right: parent.right
        visible: practice.available && practice.reviewed
        enabled: !practice.pending
        icon.source: "qrc:/icons/edit.svg"
        text: qsTr("Try another context")
        onClicked: {
            practice.assistance = "hint"
            past.checked = false
            practice.hinted = false
            practice.challenge = true
            draft.clear()
            draft.forceActiveFocus()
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
