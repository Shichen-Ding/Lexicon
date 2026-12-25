import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

Rectangle {
    id: card
    required property var entry
    required property QtObject sentenceEditors
    required property var wordsBySentence
    required property var linkTargets
    property var highlightDefinition: null
    property var highlightSentence: null
    property color deleteColor: "#ff777e"
    signal sourceChanging()
    signal lookupRequested(string word)
    signal deleteRequested(string word)
    signal wordLinkActivated(string word)
    signal familyRequested(string family)
    signal startFamilyRequested(string word)
    property bool pronunciationActive: true
    property bool previewOnly: false
    property real stripRadius: 3
    property bool wordMapEnabled: false
    readonly property var families: wordMapEnabled ? (entry?.families ?? []) : []
    required property ModelSettings modelSettings

    color: "#17171b"
    border.color: "#32323b"
    border.width: 1
    radius: Math.min(8, theme.radius)

    Item {
        width: parent.width
        height: 3
        clip: true

        Rectangle {
            width: parent.width
            height: card.stripRadius * 2
            radius: card.stripRadius
            color: frequencyBadge.visible ? frequencyBadge.tagColor : "#32323b"
        }
    }

    function dateLabel(timestamp, format) {
        if (!timestamp)
            return ""
        const date = new Date(timestamp)
        return isNaN(date.getTime()) ? "" : format.arg(date.toLocaleDateString(Qt.locale(), Locale.ShortFormat))
    }

    readonly property int contentInset: 6
    readonly property int panelMargin: 14
    readonly property string displayedWord: entry?.word ?? ""
    readonly property int firstSentenceSectionIndex: {
        const senses = entry?.senses ?? []
        for (let index = 0; index < senses.length; ++index) {
            if ((senses[index].sentences?.length ?? 0) > 0)
                return index
        }
        return -1
    }
    // Saving a sentence can rebuild the sense delegates. Keep their state on the card.
    property var sentenceDisclosure: ({})

    function sentenceSectionKey(sense) {
        return [sense?.partOfSpeech ?? "",
                sense?.originalDefinition ?? sense?.definition ?? ""].join("\u001f")
    }

    function setSentenceSectionExpanded(key, expanded) {
        if (sentenceDisclosure[key] === expanded)
            return
        const next = Object.assign({}, sentenceDisclosure)
        next[key] = expanded
        sentenceDisclosure = next
    }

    function updatePronunciationRequest() {
        if (!pronunciationActive || !visible || !entry || !displayedWord.length) {
            backend.cancelWordPronunciation(displayedWord)
            return
        }
        backend.requestWordPronunciation(displayedWord)
    }

    onDisplayedWordChanged: {
        sentenceDisclosure = ({})
        if (headerScroll.contentItem)
            headerScroll.contentItem.contentY = 0
        if (cardScroll.contentItem)
            cardScroll.contentItem.contentY = 0
        updatePronunciationRequest()
    }
    onPronunciationActiveChanged: updatePronunciationRequest()
    onVisibleChanged: updatePronunciationRequest()
    Component.onCompleted: updatePronunciationRequest()

    // Keep the title pinned. Only an oversized header needs its own scrolling.
    ScrollView {
        id: headerScroll
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: card.panelMargin
        readonly property real availableSpace: Math.max(0, card.height - 2 * card.panelMargin)
        height: Math.min(contentHeight, availableSpace - Math.min(56, availableSpace * 0.4))
        clip: true
        contentWidth: availableWidth
        contentHeight: headerContent.implicitHeight + card.contentInset
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AsNeeded
        Binding {
            target: headerScroll.contentItem
            property: "interactive"
            value: headerScroll.contentHeight > headerScroll.height
        }

        Column {
            id: headerContent
            width: Math.max(0, headerScroll.availableWidth - 2 * card.contentInset)
            x: card.contentInset
            y: card.contentInset
            spacing: 6

            RowLayout {
                width: parent.width
                visible: frequencyBadge.visible || card.families.length > 0 || encounteredDate.text.length > 0
                spacing: 8

                Flow {
                    Layout.fillWidth: true
                    spacing: 5

                    FrequencyBadge {
                        id: frequencyBadge
                        word: card.visible && card.entry ? card.entry.word : ""
                    }

                    Repeater {
                        model: card.families

                        AbstractButton {
                            id: familyTag
                            required property string modelData
                            text: modelData
                            Accessible.name: qsTr("Open %1 family").arg(modelData)
                            horizontalPadding: 8
                            verticalPadding: 4
                            hoverEnabled: true
                            width: Math.min(implicitWidth, parent.width)
                            font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                            ClickCursor {}
                            contentItem: Label {
                                text: familyTag.text
                                textFormat: Text.PlainText
                                font: familyTag.font
                                color: theme.accent
                                elide: Text.ElideRight
                            }
                            background: Rectangle {
                                radius: 5
                                color: Qt.alpha(theme.accent, familyTag.hovered ? 0.22 : 0.12)
                                border.color: theme.accent
                                border.width: familyTag.visualFocus ? 2 : 1
                            }
                            onClicked: card.familyRequested(modelData)
                        }
                    }
                }

                Label {
                    id: encounteredDate
                    Layout.preferredWidth: Math.min(implicitWidth, headerContent.width * 0.42)
                    Layout.minimumWidth: 0
                    text: card.entry ? card.dateLabel(card.entry.created, qsTr("Encountered %1")) : ""
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.Wrap
                    opacity: 0.72
                    font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)

                    HoverHandler { id: encounteredHover }
                    HoverTip {
                        text: card.entry ? card.dateLabel(card.entry.updated, qsTr("Updated %1")) : ""
                        visible: encounteredHover.hovered && text.length > 0
                    }
                }
            }

            Flow {
                width: parent.width
                spacing: 6

                Label {
                    text: card.entry ? card.entry.word : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.pixelSize: Typography.scaled(Typography.headwordSize, backend.fontSizePercent, Window.window)
                    font.weight: Font.DemiBold
                    width: implicitWidth + actions.width + parent.spacing <= parent.width
                        ? parent.width - actions.width - parent.spacing : parent.width
                }

                Row {
                    id: actions
                    visible: !!card.entry

                    ActionIcon {
                        text: qsTr("Look up")
                        glyph: "search"
                        onClicked: card.lookupRequested(card.entry.word)
                    }

                    ActionIcon {
                        visible: card.wordMapEnabled
                        text: qsTr("Start family")
                        glyph: "wordmap"
                        onClicked: card.startFamilyRequested(card.entry.word)
                    }

                    ActionIcon {
                        text: qsTr("Delete")
                        glyph: "trash"
                        ink: card.deleteColor
                        onClicked: card.deleteRequested(card.entry.word)
                    }
                }
            }

            PronunciationText {
                width: parent.width
                word: card.displayedWord
                modelSettings: card.modelSettings
            }
        }
    }

    ScrollView {
        id: cardScroll
        anchors.top: headerScroll.bottom
        anchors.topMargin: card.contentInset
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: card.panelMargin
        anchors.rightMargin: card.panelMargin
        anchors.bottomMargin: card.panelMargin
        clip: true
        contentWidth: availableWidth
        contentHeight: entryContent.implicitHeight + card.contentInset
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        Column {
            id: entryContent
            width: Math.max(0, cardScroll.availableWidth - 2 * card.contentInset)
            x: card.contentInset
            spacing: 6

            // Keep the actual definitions readable while repeated navigation skips
            // the interactive sentence editors, linked text and their layout work.
            Repeater {
                model: card.previewOnly && card.entry ? card.entry.senses : []
                delegate: Column {
                    required property var modelData
                    width: entryContent.width
                    spacing: 6

                    Label {
                        width: parent.width
                        visible: text.length > 0
                        text: parent.modelData.contextualDefinition ? qsTr("AI definition in context")
                            : parent.modelData.partOfSpeech
                        textFormat: Text.PlainText
                        color: theme.accent
                    }
                    Label {
                        width: parent.width
                        text: Typography.definitionText(parent.modelData.definition)
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
                        color: "#e9e9ec"
                    }
                }
            }

            Repeater {
                model: !card.previewOnly && card.entry ? card.entry.senses : []
                delegate: ColumnLayout {
                    id: meaning
                    required property var modelData
                    required property int index
                    readonly property string sentenceSectionKey: card.sentenceSectionKey(modelData)
                    readonly property bool defaultSentenceExpanded: index === card.firstSentenceSectionIndex
                    width: parent.width
                    spacing: 6

                    Rectangle {
                        visible: meaning.index > 0
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        Layout.bottomMargin: 4
                        implicitHeight: 1
                        color: Qt.alpha(savedSenseNotes.neutralInk, 0.10)
                    }

                    Label {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: meaning.modelData.contextualDefinition ? qsTr("AI definition in context")
                        : meaning.modelData.partOfSpeech
                        textFormat: Text.PlainText
                        color: theme.accent
                    }

                    SentenceNotes {
                        id: savedSenseNotes
                        editableAttribution: true
                        onSourceChanging: card.sourceChanging()
                        sentenceEditors: card.sentenceEditors
                        Layout.fillWidth: true
                        word: card.entry ? card.entry.word : ""
                        definition: meaning.modelData.originalDefinition ?? meaning.modelData.definition
                        partOfSpeech: meaning.modelData.partOfSpeech
                        sentences: meaning.modelData.sentences
                        sentenceSources: meaning.modelData.sentenceSources ?? ({})
                        wordsBySentence: card.wordsBySentence
                        linkTargets: card.linkTargets
                        highlightDefinition: card.highlightDefinition
                        highlightSentence: card.highlightSentence
                        onWordLinkActivated: (word) => card.wordLinkActivated(word)
                        expanded: card.sentenceDisclosure[meaning.sentenceSectionKey]
                            ?? meaning.defaultSentenceExpanded
                        onDisclosureToggled: (open) => card.setSentenceSectionExpanded(
                            meaning.sentenceSectionKey, open)

                        definitionActionAlwaysVisible: !!meaning.modelData.originalDefinition
                        definitionAction: definitionActionAlwaysVisible ? restoreAction : null
                        property bool restoreFailed: false

                        Component {
                            id: restoreAction

                            ToolButton {
                                flat: true
                                padding: 6
                                icon.source: "qrc:/icons/undo.svg"
                                icon.width: 20
                                icon.height: 20
                                icon.color: hovered ? theme.tintedGray("#e9e9ec", theme.accent) : theme.tintedGray("#9898a2", theme.accent)
                                Accessible.name: qsTr("Restore original definition")
                                ClickCursor {}
                                HoverTip {
                                    text: parent.Accessible.name
                                    visible: parent.hovered
                                }
                                onClicked: savedSenseNotes.restoreFailed = !backend.restoreDefinition(
                                    savedSenseNotes.word, savedSenseNotes.partOfSpeech, savedSenseNotes.definition)
                            }
                        }

                        definitionContent: SelectableDefinition {
                            markup: savedSenseNotes.linkedDefinition(meaning.modelData.definition)
                            font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
                            onLinkActivated: (link) => card.wordLinkActivated(decodeURIComponent(link))
                        }

                        afterDefinition: Column {
                            Label {
                                width: parent.width
                                visible: savedSenseNotes.restoreFailed
                                text: qsTr("Could not restore the original definition. Try again.")
                                color: "#ff9ba0"
                                wrapMode: Text.Wrap
                            }

                        }
                    }
                }
            }
        }
    }
}
