import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: practice
    spacing: 12

    required property ModelSettings modelSettings
    signal scrollRequested(real position)
    signal lookupRequested(string term)

    property var exercises: backend.writingExercises()
    property string selectedId: backend.selectedWritingExercise() || (exercises.length ? exercises[0].id : "")
    readonly property var exercise: exercises.find(item => item.id === selectedId)
    readonly property var stages: exercise?.stages || []
    readonly property int stageIndex: stages.findIndex(item => item.id === exercise?.current)
    property var stage: ({})
    property string status: ""
    property string pending: ""
    property bool loadingDraft: false
    property bool setupOpen: exercises.length === 0
    property bool reviewOpen: false
    property bool showOriginal: false
    readonly property var review: exercise?.review || ({})
    readonly property bool finished: stages.length > 0 && !exercise.needsPlan
        && stages.every(item => item.completed && (item.id === stage.id ? response.text : item.draft || "").trim())
    readonly property bool hasGuidance: !!stage.objective && !!stage.instruction && (stage.questions?.length || 0) >= 2
    readonly property bool stageReviewed: stage.reviewedDraft === response.text
    readonly property string currentEssay: stages.map(item => (item.id === stage.id ? response.text : item.draft || "").trim())
        .filter(text => text.length).join("\n\n")
    readonly property string originalEssay: stages.map(item =>
        (item.original ?? (item.id === stage.id ? response.text : item.draft) ?? "").trim())
        .filter(text => text.length).join("\n\n")
    readonly property bool currentReview: review.originalEssay === originalEssay && review.revisedEssay === currentEssay

    function loadStage() {
        loadingDraft = true
        stage = stages[stageIndex] || ({})
        if (response.text !== (stage.draft || ""))
            response.text = stage.draft || ""
        loadingDraft = false
    }

    function reload() {
        exercises = backend.writingExercises()
        loadStage()
    }

    function switchStage(index) {
        backend.selectWritingStage(selectedId, stages[index].id)
        reload()
        reviewOpen = false
        status = ""
        response.forceActiveFocus()
        scrollRequested(editor.y)
    }

    function changeSuggestion(index, alternative, action) {
        const updated = backend.editWritingSuggestion(selectedId, stage.id, index, alternative, action)
        if (!updated.id) {
            status = qsTr("This change could not be applied to the current draft.")
            return
        }
        reload()
        const item = stage.suggestions?.[index]
        if (action === "apply" && item)
            highlight(item.start, item.replacement)
    }

    function highlight(start, passage) {
        response.forceActiveFocus()
        response.select(start, start + passage.length)
        scrollRequested(editor.y)
    }

    Component.onCompleted: loadStage()

    Connections {
        target: backend

        function onWritingExerciseGenerated(result, error) {
            practice.pending = ""
            practice.status = error
            if (error)
                return
            practice.selectedId = result.id
            backend.setSelectedWritingExercise(result.id)
            practice.reload()
            practice.setupOpen = false
            practice.reviewOpen = false
            response.forceActiveFocus()
            practice.scrollRequested(editor.y)
        }

        function onWritingGuidanceGenerated(id, section, error) {
            practice.pending = ""
            if (practice.selectedId !== id)
                return
            practice.status = error
            if (!error) {
                practice.reload()
                practice.scrollRequested(editor.y)
            }
        }

        function onWritingStageEvaluated(id, section, error) {
            practice.pending = ""
            if (practice.selectedId === id) {
                practice.status = error
                if (!error) {
                    practice.reload()
                    practice.scrollRequested(editor.y + feedback.y)
                }
            }
        }

        function onWritingExerciseReviewed(id, result, error) {
            practice.pending = ""
            if (practice.selectedId === id) {
                practice.status = error
                if (!error) {
                    practice.reload()
                    practice.reviewOpen = true
                    practice.showOriginal = true
                    practice.scrollRequested(finalReview.y)
                }
            }
        }
    }

    RowLayout {
        width: parent.width

        Dropdown {
            visible: practice.exercises.length > 0
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            model: practice.exercises
            textRole: "title"
            implicitHeight: 40
            font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
            padding: 4
            leftPadding: mirrored ? 36 : 12
            rightPadding: mirrored ? 12 : 36
            displayText: {
                const exercise = practice.exercise
                if (!exercise?.created || !exercise.genre)
                    return currentText
                const date = new Date(Number(exercise.created)).toLocaleDateString(Qt.locale(), Locale.ShortFormat)
                return width < 270 ? date : qsTr("%1 · %2").arg(exercise.genre).arg(date)
            }
            valueRole: "id"
            currentIndex: practice.exercises.findIndex(item => item.id === practice.selectedId)
            Accessible.name: qsTr("Saved exercises")
            enabled: !practice.pending
            onActivated: {
                practice.selectedId = currentValue
                backend.setSelectedWritingExercise(currentValue)
                practice.loadStage()
                practice.status = ""
                practice.reviewOpen = false
                practice.setupOpen = false
            }
        }

        ActionIcon {
            visible: practice.exercises.length > 0
            text: practice.setupOpen ? qsTr("Close setup") : qsTr("New exercise")
            glyph: practice.setupOpen ? "clear" : "edit"
            enabled: !practice.pending
            onClicked: practice.setupOpen = !practice.setupOpen
        }
    }

    Column {
        width: parent.width
        visible: practice.setupOpen
        spacing: 8

        Flow {
            width: parent.width
            spacing: 8

            Column {
                spacing: 4
                Label { text: qsTr("Genre") }
                Dropdown {
                    id: genre
                    textRole: "label"
                    valueRole: "value"
                    model: [
                        { label: qsTr("Argumentative"), value: "Argumentative" },
                        { label: qsTr("Explanatory"), value: "Explanatory" },
                        { label: qsTr("Narrative"), value: "Narrative" },
                        { label: qsTr("Reflective"), value: "Reflective" },
                        { label: "IELTS Writing Task 2", value: "IELTS Writing Task 2" }
                    ]
                    Accessible.name: qsTr("Writing genre")
                }
            }

            Column {
                spacing: 4
                Label { text: qsTr("Difficulty") }
                Dropdown {
                    id: difficulty
                    currentIndex: 1
                    textRole: "label"
                    valueRole: "value"
                    model: [
                        { label: qsTr("Beginner"), value: "Beginner" },
                        { label: qsTr("Intermediate"), value: "Intermediate" },
                        { label: qsTr("Advanced"), value: "Advanced" }
                    ]
                    Accessible.name: qsTr("Writing difficulty")
                }
            }

            Column {
                spacing: 4
                Label { text: qsTr("Word limit") }
                SpinBox {
                    id: wordLimit
                    from: genre.currentValue === "IELTS Writing Task 2" ? 250 : 50
                    to: 2000
                    value: 250
                    stepSize: 25
                    editable: true
                    Accessible.name: qsTr("Essay word limit")
                }
            }
        }

        Button {
            ClickCursor {}
            highlighted: enabled
            text: practice.pending === "generate" ? qsTr("Generating exercise…") : qsTr("Generate exercise")
            enabled: !practice.modelSettings.busy
            onClicked: {
                const settings = practice.modelSettings
                if (settings.modelReady()) {
                    practice.status = ""
                    practice.pending = "generate"
                    backend.generateWritingExercise(settings.provider.endpoint, settings.provider.model, settings.apiKey,
                        genre.currentValue, difficulty.currentValue, wordLimit.value)
                }
            }
        }
    }

    Label {
        width: parent.width
        visible: !!practice.exercise
        text: practice.exercise?.topic || ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.pixelSize: Typography.scaled(18, backend.fontSizePercent, Window.window)
        font.weight: Font.DemiBold
    }

    RowLayout {
        width: parent.width
        visible: !!practice.exercise
        spacing: 12

        Label {
            text: qsTr("Stage %1 of %2").arg(practice.stageIndex + 1).arg(practice.stages.length)
            font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
            color: "#aaaab6"
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 4

            Repeater {
                model: practice.stages.length
                Rectangle {
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: 3
                    radius: 1.5
                    color: index <= practice.stageIndex ? theme.accent : "#34343d"
                }
            }
        }

        Label {
            text: qsTr("%1 / %2 words").arg(backend.writingEssayWordCount(practice.currentEssay))
                .arg(practice.exercise?.wordLimit || 0)
            font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
            color: "#aaaab6"
        }
    }

    Column {
        id: editor
        width: parent.width
        visible: !!practice.stage.id
        spacing: 8

        Column {
            width: parent.width
            visible: practice.hasGuidance
            spacing: 6

            Label {
                width: parent.width
                text: practice.stage.title || ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: Typography.scaled(Typography.sectionLabelSize, backend.fontSizePercent, Window.window)
                font.weight: Font.DemiBold
            }

            Label {
                width: parent.width
                text: practice.stage.instruction || ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }

            Column {
                id: hints
                width: parent.width
                spacing: 4

                property bool pinned: false
                property bool preview: false
                property bool suppressPreview: false
                readonly property bool expanded: pinned || preview
                readonly property string stageId: practice.stage.id || ""
                readonly property bool motionEnabled: backend.animationsEnabled
                    && (Application.styleHints.accessibility?.motionPreference ?? 0)
                        !== (Qt.MotionPreference?.ReducedMotion ?? 1)

                onStageIdChanged: {
                    pinned = false
                    preview = false
                    suppressPreview = false
                }

                HoverHandler {
                    onHoveredChanged: {
                        if (!hovered) {
                            hints.preview = false
                            hints.suppressPreview = false
                        }
                    }
                }

                Timer {
                    interval: 500
                    running: hintButton.hovered && !hints.expanded && !hints.suppressPreview
                    onTriggered: hints.preview = true
                }

                RowLayout {
                    width: parent.width
                    spacing: 4

                    Button {
                        id: hintButton
                        hoverEnabled: true
                        ClickCursor {}
                        icon.source: "qrc:/icons/chevron-down.svg"
                        horizontalPadding: 6
                        flat: !hints.expanded
                        icon.width: 14
                        icon.height: 14
                        text: qsTr("Hints (%1)").arg(practice.stage.questions?.length || 0)
                        Accessible.description: hints.expanded ? qsTr("Hints expanded") : qsTr("Hints collapsed")
                        onClicked: {
                            hints.pinned = !hints.pinned
                            hints.preview = false
                            hints.suppressPreview = !hints.pinned
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        horizontalAlignment: Text.AlignRight
                        wrapMode: Text.Wrap
                        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                        verticalAlignment: Text.AlignVCenter
                        text: practice.stage.min_words === practice.stage.max_words
                            ? qsTr("%1 words suggested").arg(practice.stage.min_words || 0)
                            : qsTr("%1–%2 words suggested").arg(practice.stage.min_words || 0)
                                .arg(practice.stage.max_words || 0)
                        opacity: 0.78
                    }
                }

                Column {
                    width: parent.width
                    spacing: 4
                    visible: hints.expanded
                    opacity: hints.expanded ? 1 : 0

                    Behavior on opacity {
                        enabled: hints.motionEnabled
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }

                    Label {
                        width: parent.width
                        text: practice.stage.objective || ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        font.weight: Font.DemiBold
                    }

                    Repeater {
                        model: practice.stage.questions || []

                        delegate: Label {
                            required property string modelData
                            width: parent.width
                            text: "•  " + modelData
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }

        Button {
            ClickCursor {}
            visible: !practice.hasGuidance
            text: practice.pending === "guidance" ? qsTr("Generating guidance…") : qsTr("Generate stage guidance")
            enabled: !practice.modelSettings.busy
            onClicked: {
                const settings = practice.modelSettings
                if (settings.modelReady()) {
                    practice.status = ""
                    practice.pending = "guidance"
                    backend.generateWritingGuidance(practice.selectedId, practice.stage.id,
                        settings.provider.endpoint, settings.provider.model, settings.apiKey)
                }
            }
        }

        WritingEditor {
            id: response
            width: parent.width
            minimumHeight: 160
            prompt: qsTr("Write your response…")
            Accessible.name: practice.stage.title || qsTr("Stage response")
            visible: practice.hasGuidance || !!text
            readOnly: practice.pending === "stage" || practice.pending === "review" || practice.pending === "guidance"
            persistentSelection: true

            onTextChanged: {
                if (!practice.loadingDraft && practice.stage.id) {
                    const updated = backend.saveExerciseSection(practice.selectedId, practice.stage.id, text)
                    if (updated.id)
                        practice.stage = updated
                    practice.status = updated.id ? "" : qsTr("Could not save this edit locally.")
                }
            }
        }

        Flow {
            width: parent.width
            spacing: 8

            ActionIcon {
                visible: practice.stageIndex > 0
                text: qsTr("Previous stage")
                glyph: "arrow-left"
                enabled: practice.stageIndex > 0 && !practice.pending
                onClicked: practice.switchStage(practice.stageIndex - 1)
            }

            Button {
                ClickCursor {}
                visible: !practice.stageReviewed
                highlighted: enabled
                text: practice.pending === "stage" ? qsTr("Evaluating…")
                    : practice.stage.completed ? qsTr("Evaluate changes") : qsTr("Submit stage")
                enabled: practice.hasGuidance && !practice.modelSettings.busy
                    && !!response.text.trim() && !practice.stageReviewed
                onClicked: {
                    const settings = practice.modelSettings
                    if (settings.modelReady()) {
                        practice.status = ""
                        practice.pending = "stage"
                        backend.evaluateWritingStage(practice.selectedId, practice.stage.id,
                            settings.provider.endpoint, settings.provider.model, settings.apiKey)
                    }
                }
            }

            Button {
                ClickCursor {}
                visible: !!practice.stage.completed && practice.stageIndex + 1 < practice.stages.length
                highlighted: practice.stageReviewed
                text: qsTr("Next stage")
                enabled: !practice.pending && !!practice.stage.completed
                    && practice.stageIndex + 1 < practice.stages.length
                onClicked: practice.switchStage(practice.stageIndex + 1)
            }

            Button {
                ClickCursor {}
                flat: true
                text: qsTr("Save draft")
                enabled: !practice.pending
                onClicked: {
                    const title = backend.saveWritingExerciseDraft(practice.selectedId)
                    practice.reload()
                    practice.status = title ? qsTr("Draft saved as “%1”.").arg(title) : qsTr("Could not save the draft.")
                }
            }

            ActionIcon {
                glyph: "copy"
                text: qsTr("Compare with original")
                visible: practice.stage.original !== undefined && response.text !== practice.stage.original
                enabled: !practice.pending
                onClicked: originalDialog.open()
            }
        }

        Column {
            id: feedback
            width: parent.width
            visible: !!practice.stage.strength
            spacing: 8

            Label {
                width: parent.width
                visible: !practice.stageReviewed
                text: qsTr("Feedback refers to the previously evaluated draft.")
                wrapMode: Text.Wrap
                opacity: 0.78
            }

            Repeater {
                model: [
                    { label: qsTr("What works"), text: practice.stage.strength },
                    { label: qsTr("Reasoning"), text: practice.stage.reasoning },
                    { label: qsTr("Language"), text: practice.stage.language }
                ].filter(item => item.text)

                delegate: Column {
                    required property var modelData
                    width: feedback.width
                    spacing: 3
                    Label { text: parent.modelData.label; font.weight: Font.DemiBold }
                    Label {
                        width: parent.width
                        text: parent.modelData.text
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                    }
                }
            }

            Repeater {
                model: practice.stage.suggestions || []

                delegate: GroupBox {
                    id: suggestion
                    required property var modelData
                    required property int index
                    width: feedback.width
                    visible: modelData.state === "available" || modelData.state === "applied"
                    title: (modelData.state === "applied" ? qsTr("Applied · %1") : qsTr("%1")).arg(modelData.category)

                    Column {
                        width: parent.width
                        spacing: 6

                        RowLayout {
                            width: parent.width
                            spacing: 2

                            Label {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: qsTr("“%1”").arg(suggestion.modelData.original)
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                color: "#b8b8c4"
                            }

                            ActionIcon {
                                glyph: "edit"
                                text: qsTr("Show in draft")
                                onClicked: {
                                    const item = suggestion.modelData
                                    practice.highlight(item.start, item.state === "applied" ? item.replacement : item.original)
                                }
                            }

                            ActionIcon {
                                glyph: suggestion.modelData.state === "applied" ? "undo" : "clear"
                                enabled: !practice.pending
                                text: suggestion.modelData.state === "applied" ? qsTr("Undo replacement") : qsTr("Dismiss")
                                onClicked: practice.changeSuggestion(suggestion.index, -1,
                                    suggestion.modelData.state === "applied" ? "undo" : "dismiss")
                            }
                        }

                        Label {
                            width: parent.width
                            text: suggestion.modelData.explanation
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                        }

                        Label {
                            width: parent.width
                            visible: !!suggestion.modelData.meaningChange
                            text: qsTr("This suggestion may change your meaning or factual claim.")
                            wrapMode: Text.Wrap
                        }

                        Repeater {
                            model: suggestion.modelData.alternatives

                            delegate: GridLayout {
                                id: option
                                columns: width >= 440 ? 2 : 1
                                rowSpacing: 2
                                columnSpacing: 8
                                required property var modelData
                                required property int index
                                width: parent.width
                                visible: suggestion.modelData.state !== "applied"
                                    || modelData.text === suggestion.modelData.replacement

                                Label {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: option.modelData.text
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    font.weight: Font.DemiBold
                                }

                                Flow {
                                    Layout.preferredWidth: Math.min(implicitWidth, option.width)
                                    Layout.maximumWidth: option.width
                                    spacing: 2

                                    Button {
                                        ClickCursor {}
                                        topInset: 0
                                        bottomInset: 0
                                        height: 36
                                        horizontalPadding: 10
                                        visible: suggestion.modelData.state === "available"
                                        enabled: !practice.pending
                                        text: suggestion.modelData.meaningChange ? qsTr("Apply meaning change") : qsTr("Apply")
                                        Accessible.name: qsTr("%1: %2").arg(text).arg(option.modelData.text)
                                        onClicked: practice.changeSuggestion(suggestion.index, option.index, "apply")
                                    }

                                    ActionIcon {
                                        glyph: "search"
                                        visible: !!option.modelData.term
                                        text: qsTr("Look up")
                                        onClicked: practice.lookupRequested(option.modelData.term)
                                    }

                                    ActionIcon {
                                        glyph: "wordbook"
                                        visible: !!option.modelData.term && !!option.modelData.definition
                                        text: qsTr("Save to Wordbook")
                                        onClicked: {
                                            const item = option.modelData
                                            const saved = backend.saveSentence(item.term, "", item.definition, item.text)
                                            practice.status = saved ? qsTr("Saved “%1” to Wordbook.").arg(item.term)
                                                : qsTr("Could not save the expression.")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Label {
        width: parent.width
        visible: !!practice.status
        text: practice.status
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
    }

    Flow {
        width: parent.width
        spacing: 8
        visible: practice.finished || !!practice.review.overview || !!practice.review.independent

        Button {
            ClickCursor {}
            visible: practice.finished
            highlighted: enabled
            text: practice.pending === "review" ? qsTr("Reviewing essay…") : qsTr("Get final review")
            enabled: !practice.modelSettings.busy && !practice.currentReview
            onClicked: {
                const settings = practice.modelSettings
                if (settings.modelReady()) {
                    practice.status = ""
                    practice.pending = "review"
                    backend.submitWritingExercise(practice.selectedId, settings.provider.endpoint,
                        settings.provider.model, settings.apiKey)
                }
            }
        }

        Button {
            ClickCursor {}
            text: practice.reviewOpen ? qsTr("Hide essay") : qsTr("View essay")
            onClicked: practice.reviewOpen = !practice.reviewOpen
        }
    }

    Column {
        id: finalReview
        width: parent.width
        visible: practice.reviewOpen
        spacing: 8
        readonly property bool showingOriginal: practice.showOriginal || practice.originalEssay === practice.currentEssay
        readonly property var assessment: showingOriginal ? practice.review.independent : practice.review.assisted

        RowLayout {
            width: parent.width
            visible: practice.originalEssay !== practice.currentEssay

            Button {
                ClickCursor {}
                text: qsTr("Original")
                highlighted: practice.showOriginal
                onClicked: practice.showOriginal = true
            }

            Button {
                ClickCursor {}
                text: qsTr("Revised")
                highlighted: !practice.showOriginal
                onClicked: practice.showOriginal = false
            }
        }

        Label {
            text: finalReview.showingOriginal && practice.originalEssay !== practice.currentEssay
                ? qsTr("Original essay · %1 words").arg(backend.writingEssayWordCount(essay.text))
                : qsTr("Essay · %1 words").arg(backend.writingEssayWordCount(essay.text))
            font.weight: Font.DemiBold
        }

        TextArea {
            id: essay
            width: parent.width
            implicitHeight: Math.max(96, contentHeight + topPadding + bottomPadding)
            text: finalReview.showingOriginal ? practice.originalEssay : practice.currentEssay
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            readOnly: true
            selectByMouse: true
            Accessible.name: qsTr("Complete essay")
        }

        Label {
            width: parent.width
            visible: !!practice.review.independent && !practice.currentReview
            text: qsTr("The assessment below refers to a previous version.")
            wrapMode: Text.Wrap
        }

        Repeater {
            model: {
                const report = finalReview.assessment
                if (!report)
                    return practice.review.overview ? [
                        { label: qsTr("Essay overview"), text: practice.review.overview },
                        { label: qsTr("Suggested improvements"), text: practice.review.improvements }
                    ] : []
                return [
                    { label: finalReview.showingOriginal ? qsTr("Independent writing strengths") : qsTr("Revised writing strengths"),
                      text: report.strengths },
                    { label: qsTr("Argumentation"), text: report.argumentation },
                    { label: qsTr("Organization"), text: report.organization },
                    { label: qsTr("Language"), text: report.language },
                    { label: qsTr("Recurring issues"), text: report.recurring_issues },
                    { label: qsTr("Estimated score"), text: report.score }
                ].filter(item => item.text)
            }

            delegate: Column {
                required property var modelData
                width: finalReview.width
                spacing: 3
                Label { text: parent.modelData.label; font.weight: Font.DemiBold }
                Label {
                    width: parent.width
                    text: parent.modelData.text
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    Dialog {
        id: originalDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(640, parent.width - 32)
        height: Math.min(460, parent.height - 32)
        title: qsTr("Original stage response")
        modal: true
        standardButtons: Dialog.Close

        contentItem: ScrollView {
            clip: true
            TextArea {
                text: practice.stage.original || ""
                textFormat: TextEdit.PlainText
                readOnly: true
                wrapMode: TextEdit.Wrap
                selectByMouse: true
            }
        }

        footer: DialogButtonBox {
            standardButtons: Dialog.Close
            onRejected: originalDialog.close()

            Button {
                text: qsTr("Restore original")
                DialogButtonBox.buttonRole: DialogButtonBox.ActionRole
                onClicked: {
                    practice.changeSuggestion(-1, -1, "restore")
                    originalDialog.close()
                }
            }
        }
    }
}
