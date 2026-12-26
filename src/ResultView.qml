import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl
import "Typography.js" as Typography

// The definition card: the word, its pronunciation, then one block per part
// of speech with numbered senses, examples, and clickable synonyms.
Column {
    id: root
    required property ModelSettings modelSettings
    required property QtObject sentenceEditors
    property int nextRefinementId: 0
    property string word: ""
    property var entries: []
    property color foreground: "#e9e9ec"
    property color hint: "#9898a2"
    property color surface: "#17171b"
    property color line: "#2a2a33"
    property color accent: theme.accent

    property int linkRevision: -1
    signal lookupRequested(string word)
    signal wordLinkActivated(string word)

    property string contextMeaning: ""
    property string contextSentence: ""
    property bool showAllDefinitions: false
    readonly property var savedSenses: backend.dictionarySenses
    readonly property int definitionCount: entries.reduce((count, entry) => count + entry.senses.length, 0)
    readonly property bool canFocusDefinition: !!bestEntry?.senses
    readonly property var bestEntry: contextMeaning.length > 0 && definitionCount > 1
        ? backend.closestContextEntry(word, entries, contextMeaning, contextSentence) : null
    readonly property var displayedEntries: {
        if (canFocusDefinition && !showAllDefinitions)
            return [bestEntry]

        // Some dictionaries return separate entries for the same part of speech.
        // Preserve their order and keep the original senses for saving and editing.
        const groups = new Map()
        for (const entry of entries) {
            const part = entry.partOfSpeech || ""
            if (!groups.has(part))
                groups.set(part, { partOfSpeech: part, senses: [], synonyms: [], antonyms: [] })
            const group = groups.get(part)
            group.senses.push(...entry.senses)
            for (const field of ["synonyms", "antonyms"]) {
                for (const term of entry[field] || []) {
                    if (!group[field].includes(term))
                        group[field].push(term)
                }
            }
        }
        return Array.from(groups.values())
    }

    onEntriesChanged: showAllDefinitions = false
    onWordChanged: showAllDefinitions = false
    onContextMeaningChanged: showAllDefinitions = false

    readonly property var pronunciations: {
        const out = []
        for (let i = 0; i < root.entries.length; ++i) {
            const list = root.entries[i].pronunciations || []
            for (let j = 0; j < list.length; ++j)
                if (out.indexOf(list[j]) < 0)
                    out.push(list[j])
        }
        return out
    }

    readonly property var forms: {
        const out = []
        for (let i = 0; i < root.entries.length; ++i) {
            const list = root.entries[i].forms || []
            for (let j = 0; j < list.length; ++j) {
                const form = list[j]
                if (out.indexOf(form) < 0 && form.toLowerCase() !== root.word.toLowerCase())
                    out.push(form)
            }
        }
        return out
    }

    readonly property string formsText: {
        if (forms.length === 0)
            return ""
        const shown = forms.slice(0, 5).join(", ")
        return qsTr("Forms") + ": " + shown + (forms.length > 5 ? " …" : "")
    }

    property bool compact: false
    property real viewportTop: 0
    property real viewportHeight: 0
    readonly property real viewportBottom: viewportTop + viewportHeight
    // Leave room for definitions and the pinned disclosure in short windows.
    readonly property real pinnedHeight: heading.height + 16 <= viewportHeight * 0.45
        ? heading.height + 16 : 0
    signal additionReady(Item editor, real header, real footer)
    signal sectionFolded(real top)

    spacing: compact ? 18 : 30

    // Reserve the original space so scrolling the heading never moves the results.
    Item {
        width: parent.width
        height: heading.height + (formsLabel.visible ? 8 + formsLabel.height : 0)
        z: 2

        Rectangle {
            width: parent.width
            height: heading.height + 16
            y: heading.y - 8
            visible: heading.y > 0
            color: Window.window?.color ?? root.surface
            MouseArea { anchors.fill: parent }
        }

        Column {
            id: heading
            width: parent.width
            y: root.pinnedHeight ? Math.max(0, root.viewportTop + 8) : 0
            spacing: 8
            z: 1

            FrequencyBadge {
                word: root.visible ? root.word : ""
            }

            Text {
                width: parent.width
                text: root.word
                color: root.foreground
                font.pixelSize: Typography.scaled(Typography.headwordSize, backend.fontSizePercent, Window.window)
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            PronunciationText {
                width: parent.width
                word: root.entries.length ? root.word : ""
                preferred: root.pronunciations
                ink: root.hint
                modelSettings: root.modelSettings
            }
        }

        Text {
            id: formsLabel
            y: heading.height + 8
            z: -1
            width: parent.width
            visible: text.length > 0
            text: root.formsText
            color: root.hint
            font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
            wrapMode: Text.Wrap
        }
    }

    Repeater {
        model: root.displayedEntries

        delegate: Column {
            id: part
            property bool expanded: false
            readonly property int extraCount: modelData.senses.length - senseOrder.visibleCount
            onVisibleChanged: if (visible) senseOrder.prioritizeSaved()
            readonly property string partOfSpeech: modelData.partOfSpeech || ""
            width: parent.width
            spacing: 12

            // Preserve the heading's space while its label follows the viewport.
            Item {
                width: part.width
                height: partLabel.implicitHeight
                visible: part.partOfSpeech.length > 0
                z: 2

                Rectangle {
                    readonly property real topInset: root.viewportTop + root.pinnedHeight - part.y
                    // Let the heading scroll away with the last line of content.
                    // Never pin it over that line or into the gap before the next part.
                    readonly property real pinLimit: part.height - 2 * height
                    width: parent.width
                    height: parent.height + part.spacing
                    y: Math.max(-part.spacing / 2, Math.min(topInset, pinLimit))
                    color: Window.window?.color ?? root.surface
                    MouseArea { anchors.fill: parent }

                    Text {
                        id: partLabel
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        text: part.partOfSpeech.toUpperCase()
                        color: root.accent
                        font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                        font.weight: Font.Medium
                        font.letterSpacing: 1.4
                    }
                }
            }

            Repeater {
                model: DictionarySenseOrder {
                    id: senseOrder
                    senses: modelData.senses
                    savedSenses: root.savedSenses
                    partOfSpeech: part.partOfSpeech
                }

                delegate: Row {
                    id: senseRow
                    required property int index
                    required property int sourceIndex
                    readonly property var sense: senseOrder.senses[sourceIndex]
                    // Folding must not destroy an unfinished sentence or clarification.
                    visible: index < senseOrder.visibleCount || part.expanded || root.showAllDefinitions
                    width: parent.width
                    spacing: definitionNumber.visible ? 12 : 0

                    Text {
                        id: definitionNumber
                        anchors.baseline: dictionarySenseNotes.baseline
                        visible: !root.canFocusDefinition || root.showAllDefinitions
                        width: 24
                        text: (senseRow.index + 1) + "."
                        color: root.hint
                        font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                        horizontalAlignment: Text.AlignRight
                    }

                    SentenceNotes {
                        id: dictionarySenseNotes
                        onAdditionReady: editor => root.additionReady(editor,
                            root.pinnedHeight + (part.partOfSpeech ? partLabel.height + part.spacing : 0),
                            part.expanded && disclosureSlot.visible ? disclosureSlot.height : 0)
                        sentenceEditors: root.sentenceEditors
                        property int refinementId: 0
                        property string refinementError: ""
                        readonly property string displayedDefinition: savedSense?.originalDefinition ? savedSense.definition : definition
                            .replace(/\s+(?:\\r\\n|[\\/]n)\s+|\s*[\r\n]+\s*/g, " ")
                            .replace(/(\bpast )particle(?= of\b)/gi, "$1participle")

                        linkRevision: root.linkRevision
                        width: parent.width - (definitionNumber.visible ? 36 : 0)
                        word: root.word
                        addBesideDefinition: true
                        source: backend.source
                        definition: senseRow.sense.definition
                        partOfSpeech: part.partOfSpeech
                        readonly property var savedSense: senseOrder.matches[senseRow.sourceIndex]
                        sentences: savedSense?.sentences ?? []
                        sentenceSources: savedSense?.sentenceSources ?? ({})

                        definitionActionAlwaysVisible: !!savedSense?.originalDefinition
                        definitionAction: ToolButton {
                            id: clarifyButton
                            hoverEnabled: true
                            flat: true
                            padding: 6
                            icon.source: dictionarySenseNotes.definitionActionAlwaysVisible
                                ? "qrc:/icons/undo.svg" : "qrc:/icons/wand.svg"
                            icon.width: 20
                            icon.height: 20
                            icon.color: hovered ? root.foreground : root.hint
                            Accessible.name: dictionarySenseNotes.definitionActionAlwaysVisible
                                ? qsTr("Restore original definition") : qsTr("Clarify with AI")
                            enabled: dictionarySenseNotes.definitionActionAlwaysVisible || !root.modelSettings.busy
                            ClickCursor {}
                            HoverTip {
                                text: clarifyButton.Accessible.name
                                visible: clarifyButton.hovered || clarifyButton.visualFocus
                            }

                            onClicked: {
                                if (dictionarySenseNotes.definitionActionAlwaysVisible) {
                                    dictionarySenseNotes.refinementError = backend.restoreDefinition(
                                        dictionarySenseNotes.word, dictionarySenseNotes.partOfSpeech,
                                        dictionarySenseNotes.savedSense.originalDefinition)
                                        ? "" : qsTr("Could not restore the original definition. Try again.")
                                    return
                                }
                                const settings = root.modelSettings
                                if (!settings.modelReady())
                                    return
                                dictionarySenseNotes.refinementError = ""
                                dictionarySenseNotes.refinementId = ++root.nextRefinementId
                                backend.refineDefinition(dictionarySenseNotes.refinementId,
                                    dictionarySenseNotes.word, dictionarySenseNotes.partOfSpeech,
                                    dictionarySenseNotes.definition, dictionarySenseNotes.displayedDefinition,
                                    dictionarySenseNotes.source, settings.provider.endpoint,
                                    settings.provider.model, settings.apiKey)
                            }
                        }

                        Connections {
                            target: backend
                            function onDefinitionRefined(id, error) {
                                if (id !== dictionarySenseNotes.refinementId)
                                    return
                                dictionarySenseNotes.refinementId = 0
                                dictionarySenseNotes.refinementError = error
                            }
                        }

                        definitionContent: Column {
                            baselineOffset: definitionLabel.y + definitionLabel.baselineOffset
                            spacing: 4

                            SelectableDefinition {
                                id: definitionLabel
                                width: parent.width
                                markup: dictionarySenseNotes.linkedDefinition(dictionarySenseNotes.displayedDefinition)
                                linkColor: root.accent
                                onLinkActivated: (link) => root.wordLinkActivated(decodeURIComponent(link))
                                color: root.foreground
                                font.pixelSize: Typography.scaled(16, backend.fontSizePercent, Window.window)
                                lineSpacingPercent: 140
                            }

                            Text {
                                width: parent.width
                                visible: text.length > 0
                                text: dictionarySenseNotes.refinementId ? qsTr("Refining definition…")
                                    : dictionarySenseNotes.refinementError
                                color: dictionarySenseNotes.refinementError ? "#ff9ba0" : root.hint
                                font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                            }
                        }

                        afterDefinition: Text {
                            height: text.length > 0 ? implicitHeight : 0
                            text: {
                                const examples = senseRow.sense.examples || []
                                const shown = []
                                for (let i = 0; i < Math.min(examples.length, 2); ++i) {
                                    let example = examples[i]
                                    if (example.length > 200) {
                                        // Cut at a word, not in the middle of
                                        // one, and keep the open quote short.
                                        const cut = example.lastIndexOf(" ", 197)
                                        example = example.slice(0, cut > 0 ? cut : 197).trim() + "…"
                                    }
                                    shown.push("“" + example + "”")
                                }
                                return shown.join("  ")
                            }
                            color: root.hint
                            font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                            font.italic: true
                            lineHeight: 1.4
                            lineHeightMode: Text.ProportionalHeight
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // Keep a slot in the column so pinning never changes the scroll range.
            Item {
                id: disclosureSlot
                visible: part.extraCount > 0 && !root.canFocusDefinition
                width: parent.width
                // Show more already has vertical padding. Use the column gap
                // for its hit area while keeping the pinned Show less unchanged.
                height: disclosure.implicitHeight - (part.expanded ? 0 : part.spacing)
                z: 1

                Rectangle {
                    readonly property real sectionBottom: root.viewportBottom - part.y
                    width: parent.width
                    height: disclosure.implicitHeight
                    y: part.expanded ? Math.min(0, sectionBottom - disclosureSlot.y - height)
                                     : parent.height - height
                    visible: !part.expanded || sectionBottom >= height * 2
                    color: y < 0 ? (Window.window?.color ?? root.surface) : "transparent"
                    // Keep covered links from receiving clicks through the pinned strip.
                    MouseArea { anchors.fill: parent; enabled: parent.y < 0 }

                    Button {
                        id: disclosure
                        flat: true
                        icon.source: part.expanded ? "qrc:/icons/chevron-up.svg" : "qrc:/icons/chevron-down.svg"
                        icon.width: 16
                        icon.height: 16
                        icon.color: root.accent
                        text: part.expanded ? qsTr("Show less") : qsTr("Show more")
                        Accessible.name: part.expanded ? text : text + " " + extraCountLabel.text
                        Accessible.description: part.partOfSpeech
                        contentItem: Row {
                            spacing: 4
                            ControlsImpl.IconLabel {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: disclosure.spacing
                                mirrored: disclosure.mirrored
                                icon: disclosure.icon
                                text: disclosure.text
                                font: disclosure.font
                                color: root.accent
                            }
                            Label {
                                id: extraCountLabel
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !part.expanded
                                text: qsTr("(%L1)").arg(part.extraCount)
                                font.pixelSize: disclosure.font.pixelSize
                                color: "#9898a2"
                            }
                        }
                        onClicked: {
                            part.expanded = !part.expanded
                            if (!part.expanded)
                                root.sectionFolded(part.y)
                        }
                        ClickCursor {}
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 8
                visible: modelData.synonyms && modelData.synonyms.length > 0

                Text {
                    text: qsTr("Synonyms")
                    color: root.hint
                    font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                    font.letterSpacing: 1
                }

                Flow {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: modelData.synonyms.slice(0, 10)

                        delegate: Rectangle {
                            width: Math.min(parent.width, synonymText.implicitWidth + 20)
                            height: 26
                            radius: Math.min(4, theme.radius)
                            color: synonymMouse.containsMouse
                                   ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                                   : "#1c1c22"

                            Text {
                                id: synonymText
                                width: parent.width - 20
                                anchors.centerIn: parent
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: modelData
                                color: root.foreground
                                font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                            }

                            MouseArea {
                                id: synonymMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.lookupRequested(modelData)
                            }
                        }
                    }

                    Text {
                        height: 26
                        verticalAlignment: Text.AlignVCenter
                        visible: modelData.synonyms.length > 10
                        text: "+" + (modelData.synonyms.length - 10)
                        color: root.hint
                        font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 8
                visible: modelData.antonyms && modelData.antonyms.length > 0

                Text {
                    text: qsTr("Antonyms")
                    color: root.hint
                    font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                    font.letterSpacing: 1
                }

                Flow {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: modelData.antonyms.slice(0, 8)

                        delegate: Rectangle {
                            width: Math.min(parent.width, antonymText.implicitWidth + 20)
                            height: 26
                            radius: Math.min(4, theme.radius)
                            color: antonymMouse.containsMouse
                                   ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                                   : "#1c1c22"

                            Text {
                                id: antonymText
                                width: parent.width - 20
                                anchors.centerIn: parent
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: modelData
                                color: root.foreground
                                font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                            }

                            MouseArea {
                                id: antonymMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.lookupRequested(modelData)
                            }
                        }
                    }

                    Text {
                        height: 26
                        verticalAlignment: Text.AlignVCenter
                        visible: modelData.antonyms.length > 8
                        text: "+" + (modelData.antonyms.length - 8)
                        color: root.hint
                        font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                    }
                }
            }
        }
    }
}
