import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: notes
    baselineOffset: definitionBlock.y + definitionRow.y + definitionLoader.y
        + (definitionLoader.item?.baselineOffset ?? 0)
    required property string word
    required property string definition
    property string partOfSpeech: ""
    property string source: ""
    property var sentences: []
    property bool editableAttribution: false
    property Item sourceAnchor
    readonly property bool sourceOnly: sourceAnchor !== null
    onOriginalSentenceChanged: if (!originalSentence) sourceAnchor = null
    property var sentenceSources: ({})

    function attribution(text) {
        return Object.prototype.hasOwnProperty.call(sentenceSources, text) ? sentenceSources[text] : ""
    }
    property var sentenceIndex: null
    property int linkRevision: -1
    property var highlightDefinition: null
    property var highlightSentence: null
    property bool expanded: true
    readonly property color deleteColor: Material.theme === Material.Dark ? "#ff777e" : Material.color(Material.Red, Material.Shade800)
    readonly property color neutralInk: Material.theme === Material.Dark ? "#e9e9ec" : "#212125"
    readonly property bool motionEnabled: backend.animationsEnabled
        && (Application.styleHints.accessibility?.motionPreference ?? 0) !== (Qt.MotionPreference?.ReducedMotion ?? 1)
    signal wordLinkActivated(string word)
    signal sourceChanging()
    signal additionReady(Item editor)
    signal disclosureToggled(bool expanded)

    function escapeText(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;")
                   .replace(/>/g, "&gt;").replace(/\r?\n/g, "<br>")
    }

    function wordLink(target, label, renderText = escapeText) {
        return '<a href="' + encodeURIComponent(target) + '">' + renderText(label) + '</a>'
    }

    function linkedSentence(sentence) {
        const quoted = qsTr("“%1”").arg(sentence)
        return linkedText(quoted, sentenceIndex ? Array.from(backend.sentenceOwners(sentence)) : [], "sentence")
    }

    function linkedDefinition(definitionText) {
        const text = Typography.definitionText(definitionText)
        // A leading usage label can also be an inflection of a saved word.
        const labels = text.match(/^(?:\s*\([^()]+\)\s*)+/)
        const usage = /\b(slang|informal|formal|colloquial|vulgar|archaic|obsolete|dated|rare|figurative|figuratively|idiomatic|regional|dialectal|derogatory|offensive|humorous)\b/i
        if (!labels || !usage.test(labels[0]))
            return linkedText(text, [], "definition")
        const render = highlightDefinition || escapeText
        return render(labels[0]) + linkedText(text.slice(labels[0].length), [], "definition")
    }

    function linkedText(text, sharedWords, kind) {
        const highlightText = kind === "sentence" ? highlightSentence : highlightDefinition
        const currentWord = word.toLowerCase()
        const renderText = highlightText || escapeText
        if (linkRevision < 0)
            return renderText(text)

        const linkedWords = new Set()
        let result = ""
        let offset = 0
        for (const match of backend.wordLinkMatches(text)) {
            const label = text.slice(match.start, match.end)
            const target = match.target
            result += renderText(text.slice(offset, match.start))
            linkedWords.add(target)
            result += target.toLowerCase() === currentWord ? renderText(label) : wordLink(target, label, renderText)
            offset = match.end
        }
        result += renderText(text.slice(offset))
        const otherLinks = sharedWords
            .filter(target => target.toLowerCase() !== currentWord && !linkedWords.has(target))
            .map(target => wordLink(target, target))
        if (otherLinks.length)
            result += " (" + otherLinks.join(", ") + ")"
        return result
    }

    required property Component definitionContent
    property bool definitionActionAlwaysVisible: false
    property Component definitionAction
    property Component afterDefinition
    property bool addBesideDefinition: false
    required property QtObject sentenceEditors
    property string additionDraft: ""

    function beginAddingSentence() {
        const previous = sentenceEditors.activeAddition
        if (previous && previous !== notes && previous.originalSentence === "")
            previous.originalSentence = null
        sentenceEditors.activeAddition = notes
        originalSentence = ""
    }

    // null means closed, and an empty string opens the editor for a new sentence.
    property var originalSentence: null
    readonly property bool editing: originalSentence !== null && !sourceOnly
    spacing: 8

    onWordChanged: {
        originalSentence = null
        additionDraft = ""
    }
    onDefinitionChanged: {
        originalSentence = null
        additionDraft = ""
    }

    Column {
        id: definitionBlock
        width: notes.width
        spacing: 4

        RowLayout {
            id: definitionRow
            width: notes.width
            spacing: 6

            HoverHandler {
                id: definitionHover
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            }

            Loader {
                id: definitionLoader
                Layout.fillWidth: true
                sourceComponent: notes.definitionContent
            }

            Item {
                visible: notes.addBesideDefinition
                Layout.preferredWidth: definitionAdd.width
                Layout.preferredHeight: definitionAdd.height
                Layout.alignment: Qt.AlignTop

                AddSentenceButton {
                    id: definitionAdd
                    objectName: "addSentenceButton"
                    visible: definitionHover.hovered && !notes.editing
                }
            }

            Item {
                visible: notes.definitionAction !== null
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                Layout.alignment: Qt.AlignTop

                Loader {
                    anchors.fill: parent
                    visible: notes.definitionActionAlwaysVisible || definitionHover.hovered
                    sourceComponent: notes.definitionAction
                }
            }
        }

        InlineEditor {
            active: notes.addBesideDefinition && notes.originalSentence === ""
        }
    }

    Loader {
        width: notes.width
        sourceComponent: notes.afterDefinition
        visible: height > 0
    }

    RowLayout {
        width: notes.width
        visible: !notes.addBesideDefinition && (notes.sentences.length > 0 || !notes.editing)
        spacing: 4

        AbstractButton {
            id: disclosure
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            visible: notes.sentences.length > 0
            padding: 0
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            ClickCursor {}
            Accessible.name: notes.expanded
                ? qsTr("Collapse my sentences") : qsTr("Expand my sentences")
            Accessible.checkable: true
            Accessible.checked: notes.expanded
            onClicked: notes.disclosureToggled(!notes.expanded)

            contentItem: RowLayout {
                spacing: 6

                ControlsImpl.IconImage {
                    source: notes.expanded ? "qrc:/icons/chevron-down.svg"
                                           : "qrc:/icons/chevron-right.svg"
                    color: Qt.alpha(notes.neutralInk, 0.62)
                    Layout.preferredWidth: 14
                    Layout.preferredHeight: 14
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: qsTr("My sentences")
                    color: Qt.alpha(notes.neutralInk, 0.78)
                    font.pixelSize: Typography.scaled(Typography.sectionLabelSize - 2, backend.fontSizePercent, Window.window)
                    font.weight: Font.Medium
                    Layout.alignment: Qt.AlignBaseline
                }

                Text {
                    text: qsTr("(%L1)").arg(notes.sentences.length)
                    color: Qt.alpha(notes.neutralInk, 0.62)
                    font.pixelSize: Typography.scaled(Typography.sectionLabelSize - 4, backend.fontSizePercent, Window.window)
                    Layout.alignment: Qt.AlignBaseline
                }

                Item { Layout.fillWidth: true }
            }

            background: Rectangle {
                radius: 6
                color: disclosure.hovered || disclosure.visualFocus
                    ? Qt.alpha(notes.neutralInk, disclosure.pressed ? 0.1 : 0.06)
                    : "transparent"
                border.color: disclosure.visualFocus ? theme.accent : "transparent"
                border.width: disclosure.visualFocus ? 1 : 0
            }
        }

        Item {
            Layout.fillWidth: true
            visible: !disclosure.visible
        }

        AddSentenceButton {
            visible: !notes.editing
            hoverEnabled: true
            Layout.preferredWidth: 36
            Layout.preferredHeight: 34
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        }
    }

    Item {
        id: sentenceRegion
        width: notes.width
        property real reveal: notes.expanded ? 1 : 0
        height: sentenceList.implicitHeight * reveal
        visible: height > 0
        clip: reveal < 1

        Behavior on reveal {
            enabled: notes.motionEnabled
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Column {
            id: sentenceList
            x: notes.addBesideDefinition ? 0 : 12
            width: parent.width - x
            spacing: notes.spacing

            Repeater {
                model: notes.sentences
                delegate: Column {
                    id: savedSentence
                    required property string modelData
                    readonly property bool revising: notes.originalSentence === modelData
                    width: sentenceList.width
                    spacing: 4

                    GridLayout {
                        width: parent.width
                        visible: !savedSentence.revising || notes.sourceOnly
                        columns: 2
                        columnSpacing: 6
                        rowSpacing: 4

                        HoverHandler {
                            id: sentenceHover
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        }

                        Text {
                            Layout.fillWidth: true
                            id: sentenceText
                            Layout.columnSpan: notes.editableAttribution ? 2 : 1
                            font.family: lexiconTextFamily
                            text: notes.sentenceIndex ? notes.linkedSentence(savedSentence.modelData)
                                                        : qsTr("“%1”").arg(savedSentence.modelData)
                            textFormat: notes.sentenceIndex ? Text.StyledText : Text.PlainText
                            linkColor: theme.accent
                            onLinkActivated: (link) => notes.wordLinkActivated(decodeURIComponent(link))

                            WordLinkPreview {
                                link: sentenceText.hoveredLink
                                hoverPosition: wordLinkHover.point.position
                            }
                            HoverHandler {
                                id: wordLinkHover
                                cursorShape: sentenceText.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
                            }
                            color: "#f4e6c9"
                            font.italic: true
                            font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                            wrapMode: Text.Wrap
                        }

                        Item {
                            Layout.preferredWidth: sentenceActions.implicitWidth
                            Layout.preferredHeight: sentenceActions.implicitHeight
                            Layout.alignment: Qt.AlignTop
                            visible: !notes.editing
                            Layout.columnSpan: notes.editableAttribution && parent.width < 165 ? 2 : 1

                            Row {
                                id: sentenceActions
                                visible: sentenceHover.hovered || (notes.sourceOnly && savedSentence.revising)

                                ToolButton {
                                    ClickCursor {}
                                    width: 32
                                    height: 32
                                    display: AbstractButton.IconOnly
                                    icon.source: copied.running ? "qrc:/icons/check.svg" : "qrc:/icons/copy.svg"
                                    icon.width: 18
                                    icon.height: 18
                                    Accessible.name: qsTr("Copy sentence")
                                    HoverTip {
                                        text: parent.Accessible.name
                                        visible: parent.hovered && !copied.running
                                    }
                                    onClicked: {
                                        backend.copySentence(savedSentence.modelData)
                                        copied.restart()
                                    }

                                    Timer {
                                        id: copied
                                        interval: 1500
                                    }
                                }

                                ToolButton {
                                    ClickCursor {}
                                    width: 32
                                    height: 32
                                    display: AbstractButton.IconOnly
                                    icon.source: "qrc:/icons/edit.svg"
                                    icon.width: 18
                                    icon.height: 18
                                    Accessible.name: qsTr("Edit sentence")
                                    HoverTip {
                                        text: parent.Accessible.name
                                        visible: parent.hovered
                                    }
                                    onClicked: {
                                        deleteFailure.visible = false
                                        notes.sourceAnchor = null
                                        notes.originalSentence = savedSentence.modelData
                                    }
                                }

                                ToolButton {
                                    ClickCursor {}
                                    width: 32
                                    height: 32
                                    display: AbstractButton.IconOnly
                                    icon.source: "qrc:/icons/trash.svg"
                                    icon.width: 18
                                    icon.height: 18
                                    icon.color: notes.deleteColor
                                    Accessible.name: qsTr("Delete sentence")
                                    HoverTip {
                                        text: parent.Accessible.name
                                        visible: parent.hovered
                                    }
                                    onClicked: {
                                        if (!backend.deleteSentence(notes.word, notes.partOfSpeech,
                                                                    notes.definition, savedSentence.modelData))
                                            deleteFailure.visible = true
                                    }
                                }
                            }
                        }

                        ToolButton {
                            id: attributionButton
                            objectName: "editSentenceSource"
                            visible: notes.editableAttribution && !notes.editing
                            Layout.alignment: Qt.AlignRight
                            Layout.maximumWidth: parent.width >= 165 ? parent.width - 102 : parent.width
                            Layout.columnSpan: parent.width >= 165 ? 1 : 2
                            Layout.preferredHeight: 32
                            horizontalPadding: 6
                            spacing: 6
                            hoverEnabled: true
                            text: notes.attribution(savedSentence.modelData) || "-"
                            font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                            icon.source: "qrc:/icons/open-book.svg"
                            icon.width: 15
                            icon.height: 15
                            icon.color: hovered || visualFocus ? theme.accent : Qt.alpha(notes.neutralInk, 0.62)
                            Material.foreground: icon.color
                            Accessible.name: qsTr("Edit source: %1").arg(text)
                            ClickCursor {}
                            HoverTip {
                                text: attributionButton.Accessible.name
                                visible: attributionButton.hovered
                            }
                            onClicked: {
                                notes.sourceAnchor = attributionButton
                                notes.originalSentence = savedSentence.modelData
                            }
                        }
                    }

                    Label {
                        width: parent.width
                        visible: !notes.editableAttribution && !savedSentence.revising && text.length > 0
                        text: notes.attribution(savedSentence.modelData)
                        textFormat: Text.PlainText
                        Accessible.name: qsTr("Source: %1").arg(text)
                        color: notes.neutralInk
                        opacity: 0.72
                        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                        wrapMode: Text.Wrap
                    }

                    Label {
                        id: deleteFailure
                        width: parent.width
                        visible: false
                        text: qsTr("Could not delete the sentence. Try again.")
                        wrapMode: Text.Wrap
                    }

                    InlineEditor {
                        active: savedSentence.revising
                    }
                }
            }
        }
    }

    InlineEditor {
        active: !notes.addBesideDefinition && notes.originalSentence === ""
    }

    component AddSentenceButton: Button {
        ClickCursor {}
        id: addSentenceButton
        width: 36
        height: 34
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        text: "+"
        Accessible.name: qsTr("Add sentence")
        HoverTip {
            text: parent.Accessible.name
            visible: parent.hovered
        }
        contentItem: Item {
            Rectangle {
                anchors.centerIn: parent
                width: 14
                height: 2
                radius: 1
                color: notes.addBesideDefinition ? "#e9e9ec" : theme.accent
            }

            Rectangle {
                anchors.centerIn: parent
                width: 2
                height: 14
                radius: 1
                color: notes.addBesideDefinition ? "#e9e9ec" : theme.accent
            }
        }
        opacity: !notes.addBesideDefinition || hovered || visualFocus ? 1 : 0.72
        background: Rectangle {
            color: !notes.addBesideDefinition && addSentenceButton.hovered
                ? Qt.alpha(addSentenceButton.palette.buttonText, addSentenceButton.pressed ? 0.12 : 0.07) : "transparent"
            border.color: addSentenceButton.visualFocus ? theme.accent : "transparent"
            radius: notes.addBesideDefinition ? Math.min(6, theme.radius) : 6
        }
        onClicked: notes.beginAddingSentence()
    }

    component InlineEditor: Loader {
        width: parent.width
        visible: active
        height: item ? item.implicitHeight : 0
        sourceComponent: sentenceEditor
    }

    Component {
        id: sentenceEditor

        Column {
            id: editor
            spacing: original.length ? 4 : 8
            readonly property string original: notes.originalSentence ?? ""

            readonly property real inputHeight: sentence.height
            function focusInput() { sentence.forceActiveFocus() }

            // Wait for the enclosing columns to settle, including any previous draft closing.
            Connections {
                target: notes.addBesideDefinition && notes.originalSentence === "" ? editor.Window.window : null
                function onFrameSwapped() {
                    target = null
                    if (editor.visible)
                        notes.additionReady(editor)
                    else
                        editor.opacity = 1
                }
            }

            function applySource() {
                const target = notes
                notes.sourceChanging()
                const saved = backend.reviseSentence(notes.word, notes.partOfSpeech, notes.definition,
                                                      original, original, picker.value)
                if (!target)
                    return
                if (saved)
                    target.originalSentence = null
                else
                    failure.visible = true
            }

            TextArea {
                id: sentence
                visible: !notes.sourceOnly
                objectName: "sentenceDraft"
                font.family: lexiconTextFamily
                width: editor.width
                readonly property bool compact: width <= 300
                placeholderText: compact ? qsTr("Source sentence") : qsTr("Paste or type a source sentence")
                Accessible.name: editor.original.length ? qsTr("Edit sentence") : placeholderText
                wrapMode: TextEdit.Wrap
                font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                topPadding: compact ? 12 : 18
                bottomPadding: 14
                height: Math.max(editor.original.length ? 72 : compact ? 84 : 132,
                                 contentHeight + topPadding + bottomPadding)

                onTextChanged: {
                    if (!editor.original && notes.originalSentence === "") {
                        notes.additionDraft = text
                        choices.suggestSource()
                    }
                }

                Component.onCompleted: {
                    if (!editor.original)
                        backend.prepareSentenceSave(editor)
                    text = editor.original || notes.additionDraft
                    cursorPosition = length
                    if (notes.addBesideDefinition && notes.originalSentence === "") {
                        if (notes.motionEnabled)
                            editor.opacity = 0
                    } else if (!notes.sourceOnly) {
                        forceActiveFocus()
                    }
                }
            }

            Item {
                id: footer
                width: parent.width
                readonly property real available: width - actions.width - 12 - caption.width - picker.spacing
                readonly property bool stacked: available < 96
                height: notes.sourceOnly ? actions.height
                    : stacked ? actions.height + 4 + picker.height : Math.max(actions.height, picker.height)

                Row {
                    id: actions
                    y: footer.stacked ? 0 : (footer.height - height) / 2
                    spacing: 4

                    Button {
                        ClickCursor {}
                        objectName: "saveSentenceButton"
                        visible: !notes.sourceOnly
                        text: qsTr("Save sentence")
                        enabled: !picker.renaming && sentence.text.trim().length > 0 && (!picker.creating
                            || (picker.value.length > 0 && picker.value !== "-"))
                        onClicked: {
                            // A successful save may synchronously replace this delegate.
                            const target = notes
                            const original = target.originalSentence
                            const reveal = !original && !target.expanded
                            if (reveal)
                                target.disclosureToggled(true)
                            if (picker.value !== target.attribution(original))
                                target.sourceChanging()
                            const saved = original
                                ? backend.reviseSentence(notes.word, notes.partOfSpeech, notes.definition,
                                                         original, sentence.text, picker.value)
                                : backend.saveSentence(notes.word, notes.partOfSpeech, notes.definition,
                                                       sentence.text, notes.source, picker.value)
                            if (!target)
                                return
                            if (saved) {
                                if (!original)
                                    target.additionDraft = ""
                                target.originalSentence = null
                            } else {
                                if (reveal)
                                    target.disclosureToggled(false)
                                failure.visible = true
                            }
                        }
                    }

                    Button {
                        ClickCursor {}
                        objectName: "cancelSentenceButton"
                        visible: !notes.sourceOnly
                        text: qsTr("Cancel")
                        flat: true
                        onClicked: {
                            if (!editor.original)
                                notes.additionDraft = ""
                            notes.originalSentence = null
                        }
                    }
                }

                Row {
                    id: picker
                    anchors.right: parent.right
                    y: footer.stacked ? actions.height + 4 : (footer.height - height) / 2
                    spacing: 10
                    readonly property string lastSource: editor.original ? "" : backend.lastSentenceSource()
                    readonly property var names: choices.names
                    property bool creating: false
                    property string renameFrom: ""
                    readonly property bool renaming: renameFrom.length > 0
                    readonly property string value: creating ? newName.text.trim() : choices.selectedName

                    Row {
                        id: caption
                        visible: !notes.sourceOnly
                        spacing: 7
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: 0.72
                        ControlsImpl.IconImage {
                            source: "qrc:/icons/open-book.svg"
                            sourceSize: Qt.size(18, 18)
                            anchors.verticalCenter: parent.verticalCenter
                            color: notes.neutralInk
                        }
                        Label {
                            text: qsTr("Source")
                            color: notes.neutralInk
                            font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    SourceDropdown {
                        id: choices
                        // Use the existing label as the popup trigger without adding a second row.
                        parent: notes.sourceAnchor ?? picker
                        // The label's foreground changes on hover. Keep the menu on the editor palette.
                        Material.foreground: notes.neutralInk
                        opacity: notes.sourceOnly ? 0 : 1
                        deleteColor: notes.deleteColor
                        objectName: "sentenceSourcePicker"
                        width: notes.sourceOnly ? parent.width : Math.min(140, footer.stacked ? footer.width - caption.width - picker.spacing
                                                           : footer.available)
                        height: notes.sourceOnly ? parent.height : Math.max(42, font.pixelSize + 22)
                        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                        leftPadding: mirrored ? 30 : 10
                        rightPadding: mirrored ? 10 : 30
                        topPadding: 0
                        bottomPadding: 0
                        contentItem: Label {
                            text: choices.displayText
                            textFormat: Text.PlainText
                            font: choices.font
                            color: notes.neutralInk
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                        chevronInset: 8
                        chevronSize: Qt.size(16, 16)
                        chevronColor: Qt.alpha(notes.neutralInk, 0.8)
                        background: Rectangle {
                            radius: 6
                            color: Qt.alpha(notes.neutralInk, choices.hovered ? 0.09 : 0.045)
                            border.color: choices.activeFocus || choices.popup.visible ? theme.accent : Qt.alpha(notes.neutralInk, 0.16)
                        }
                        menuWidth: Math.max(width, 252)
                        markSelection: true
                        onArchiveFailed: {
                            sourceFailure.text = qsTr("Could not update the source. Try again.")
                            sourceFailure.visible = true
                        }
                        onSelectionArchived: if (!editor.original) manual = true
                        onDeleteRequested: name => {
                            const target = notes
                            notes.sourceChanging()
                            const saved = backend.deleteSentenceSource(name)
                            if (!target)
                                return
                            if (!saved)
                                archiveFailed()
                            else if (notes.sourceOnly)
                                target.originalSentence = null
                        }
                        onRenameRequested: name => {
                            picker.creating = false
                            picker.renameFrom = name
                            newName.text = picker.renameFrom
                            if (!notes.sourceOnly) {
                                newName.forceActiveFocus()
                                newName.selectAll()
                            }
                        }
                        Connections {
                            target: choices.popup
                            function onClosed() {
                                Qt.callLater(choices.finishSourceMenu)
                                if (!notes.sourceOnly && (picker.renaming || picker.creating)) {
                                    newName.forceActiveFocus()
                                    if (picker.renaming)
                                        newName.selectAll()
                                }
                            }
                        }
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_F2 && currentIndex < editableOptionCount && currentIndex >= 0) {
                                popup.close()
                                editOption(currentIndex)
                                event.accepted = true
                            }
                        }
                        Accessible.name: qsTr("Sentence source")
                        property bool manual: false
                        retainedSource: !manual && editor.original ? notes.attribution(editor.original) : ""
                        function suggestSource() {
                            if (manual)
                                return
                            const text = sentence.text.trim()
                            const known = text && backend.sentenceOwners(text).length
                            const name = editor.original ? notes.attribution(editor.original)
                                : (known && backend.savedSentenceSource(text)) || picker.lastSource
                            const index = picker.names.indexOf(name)
                            currentIndex = archived.includes(retainedSource) ? -1 : index < 0 ? picker.names.length : index
                        }
                        Component.onCompleted: {
                            refresh()
                            suggestSource()
                            if (notes.sourceOnly)
                                Qt.callLater(openChoices)
                        }
                        function finishSourceMenu() {
                            if (notes.sourceOnly && !popup.visible && !confirming && !picker.renaming
                                    && !picker.creating && !failure.visible && !sourceFailure.visible)
                                notes.originalSentence = null
                        }
                        onConfirmingChanged: if (!confirming) Qt.callLater(finishSourceMenu)
                        function openChoices() {
                            if (visible && notes.sourceOnly) {
                                forceActiveFocus()
                                popup.open()
                            }
                        }
                        onActivated: index => {
                            manual = true
                            if (picker.renaming) {
                                picker.renameFrom = ""
                                newName.clear()
                            }
                            picker.creating = index === picker.names.length + 1
                            if (picker.creating) {
                                if (!notes.sourceOnly)
                                    newName.forceActiveFocus()
                            } else if (notes.sourceOnly && picker.value === notes.attribution(editor.original))
                                notes.originalSentence = null
                            else if (notes.sourceOnly)
                                editor.applySource()
                        }
                    }
                }
            }

            // A Wordbook label may sit at the very bottom of a clipped card.
            // Present the same form on the window overlay for source-only edits.
            Popup {
                id: sourceForm
                objectName: "sourceNamePopup"
                parent: Overlay.overlay
                anchors.centerIn: parent
                modal: true
                focus: true
                padding: 16
                width: Math.min(420, (parent?.width ?? 444) - 24)
                visible: notes.sourceOnly && !choices.popup.visible && (picker.creating || picker.renaming)
                enter.enabled: notes.motionEnabled
                exit.enabled: notes.motionEnabled
                onOpened: {
                    newName.forceActiveFocus()
                    if (picker.renaming)
                        newName.selectAll()
                }
                onClosed: if (notes.sourceOnly && (picker.creating || picker.renaming))
                    notes.originalSentence = null
                background: Rectangle {
                    radius: Math.min(theme.radius, 12)
                    color: notes.Material.dialogColor
                    border.color: Qt.alpha(notes.neutralInk, 0.16)
                }
                contentItem: Column {
                    id: sourceFields
                    spacing: 6
                }
            }

            GridLayout {
                parent: notes.sourceOnly ? sourceFields : editor
                visible: picker.creating || picker.renaming
                width: parent.width
                columns: width >= saveSource.implicitWidth + (notes.sourceOnly ? cancelSource.implicitWidth + 8 : 150) ? 2 : 1
                columnSpacing: 8
                rowSpacing: 0

                TextField {
                    id: newName
                    objectName: "sentenceSourceName"
                    Layout.columnSpan: notes.sourceOnly ? parent.columns : 1
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    maximumLength: 128
                    placeholderText: picker.renaming ? qsTr("Rename source everywhere") : qsTr("New source name")
                    Accessible.name: placeholderText
                    onTextChanged: sourceFailure.visible = false
                    onAccepted: if (saveSource.enabled) saveSource.click()
                }

                Button {
                    id: cancelSource
                    visible: notes.sourceOnly
                    text: qsTr("Cancel")
                    flat: true
                    ClickCursor {}
                    onClicked: sourceForm.close()
                }

                Button {
                    id: saveSource
                    objectName: "saveSourceButton"
                    Layout.alignment: Qt.AlignRight
                    text: picker.renaming ? qsTr("Rename") : qsTr("Save source")
                    enabled: newName.text.trim().length > 0 && newName.text.trim() !== "-"
                        && newName.text.trim() !== picker.renameFrom
                    ClickCursor {}
                    onClicked: {
                        const name = newName.text.trim()
                        if (picker.renaming) {
                            const old = picker.renameFrom
                            const selected = picker.value === old ? name : picker.value
                            if (picker.names.includes(name) || choices.archived.includes(name)) {
                                sourceFailure.text = qsTr("That source already exists.")
                                sourceFailure.visible = true
                                return
                            }
                            const target = notes
                            notes.sourceChanging()
                            const saved = backend.renameSentenceSource(old, name)
                            if (!target)
                                return
                            if (!saved) {
                                sourceFailure.text = qsTr("Could not rename the source.")
                                sourceFailure.visible = true
                                return
                            }
                            if (notes.sourceOnly) {
                                target.originalSentence = null
                                return
                            }
                            choices.manual = !choices.archived.includes(selected)
                            choices.currentIndex = choices.archived.includes(selected) ? -1
                                : picker.names.includes(selected) ? picker.names.indexOf(selected) : picker.names.length
                            picker.renameFrom = ""
                            newName.clear()
                            sentence.forceActiveFocus()
                            return
                        }
                        if (choices.archived.includes(name)) {
                            sourceFailure.text = qsTr("Restore this archived source before using it.")
                            sourceFailure.visible = true
                            return
                        }
                        if (!backend.saveSentenceSource(name)) {
                            sourceFailure.text = qsTr("Could not save the source. Try again.")
                            sourceFailure.visible = true
                            return
                        }
                        choices.currentIndex = picker.names.indexOf(name)
                        picker.creating = false
                        newName.clear()
                        if (notes.sourceOnly)
                            editor.applySource()
                        else
                            sentence.forceActiveFocus()
                    }
                }
            }

            Label {
                id: sourceFailure
                parent: sourceForm.visible ? sourceFields : editor
                width: parent.width
                visible: false
                text: qsTr("Could not save the source. Try again.")
                wrapMode: Text.Wrap
            }

            Label {
                id: failure
                width: parent.width
                visible: false
                text: notes.sourceOnly ? qsTr("Could not update the source. Try again.")
                                       : qsTr("Could not save the sentence. Your text is still above.")
                wrapMode: Text.Wrap
            }
        }
    }
}
