import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography
import "MeaningMatch.js" as Match

Column {
    id: game
    signal advanced()
    spacing: 10
    property var pool: null
    property var sampleQuestion: null
    property var question: sampleQuestion
    property int selected: -1
    property bool submitted: false
    property int hints: 0
    readonly property bool solved: submitted && selected === question.correct
    readonly property bool motion: backend.animationsEnabled
        && (Application.styleHints.accessibility?.motionPreference ?? 0) !== (Qt.MotionPreference?.ReducedMotion ?? 1)
    readonly property int small: Typography.scaled(14, backend.fontSizePercent, Window.window)
    readonly property int normal: Typography.scaled(17, backend.fontSizePercent, Window.window)

    component PartOfSpeech: Label {
        textFormat: Text.PlainText
        font.pixelSize: game.small
        font.italic: true
        color: theme.accent
        wrapMode: Text.Wrap
    }

    function next() {
        submitted = false
        selected = -1
        // Identical card lists can reuse the existing delegates across questions.
        for (let i = 0; i < choices.count; ++i)
            choices.itemAt(i).revealed = false
        if (sampleQuestion) {
            hints = 0
            return
        }
        if (!pool)
            pool = Match.buildPool(backend.notebook, word => backend.wordFrequency(word))
        question = Match.draw(pool, question?.target)
        advanced()
    }

    function choose(index) {
        if (submitted) return
        if (selected === index) submitted = true
        else selected = index
    }

    Component.onCompleted: if (!pool) next()
    Connections {
        target: backend
        enabled: !game.sampleQuestion
        function onNotebookChanged() {
            game.pool = null
            if (game.visible && !game.question) game.next()
        }
    }
    onVisibleChanged: if (visible && !pool) next()

    Label {
        width: parent.width
        visible: !game.question
        text: qsTr("Save sentences for three words with distinct meanings and the same part of speech to play.")
        font.pixelSize: game.normal
        wrapMode: Text.Wrap
        color: Window.window.textSecondary
    }

    RowLayout {
        visible: !!game.question
        width: parent.width
        Label {
            Layout.fillWidth: true
            text: game.question?.target.pos ?? ""
            textFormat: Text.PlainText
            font.italic: true
            font.pixelSize: game.small
            color: theme.accent
            wrapMode: Text.Wrap
        }
        Label {
            text: qsTr("Hints used: %1").arg(game.hints)
            font.pixelSize: game.small
            color: Window.window.textSecondary
        }
    }
    Label {
        visible: !!game.question
        width: parent.width
        text: Typography.definitionText(game.question?.target.sense.definition)
        textFormat: Text.PlainText
        font.pixelSize: game.normal
        wrapMode: Text.Wrap
        bottomPadding: 6
    }

    Repeater {
        id: choices
        model: game.question?.cards ?? []
        delegate: Item {
            id: card
            required property int index
            required property var modelData
            property bool revealed: false
            readonly property bool chosen: game.selected === index
            readonly property bool correct: game.submitted && index === game.question.correct
            readonly property color mark: correct ? "#91d9a4"
                : chosen ? (game.submitted ? "#ff939b" : theme.accent) : "transparent"
            width: game.width
            height: answer.implicitHeight

            ItemDelegate {
                id: answer
                anchors.fill: parent
                padding: 12
                hoverEnabled: true
                Accessible.name: card.modelData.word
                Accessible.description: card.correct ? qsTr("Correct answer")
                    : card.chosen ? (game.submitted ? qsTr("Incorrect answer") : qsTr("Selected")) : ""
                onClicked: {
                    forceActiveFocus()
                    game.choose(card.index)
                }
                Keys.onReturnPressed: event => { if (!event.isAutoRepeat) click() }
                Keys.onEnterPressed: event => { if (!event.isAutoRepeat) click() }
                ClickCursor { enabled: !game.submitted }
                background: Rectangle {
                    radius: Window.window.searchRadius
                    color: Qt.tint(Window.window.surfaceColor, card.chosen || card.correct
                        ? Qt.alpha(card.mark, 0.12)
                        : Qt.alpha(theme.accent, answer.hovered && !game.submitted ? 0.06 : 0))
                    border.color: card.chosen || card.correct ? card.mark
                        : answer.visualFocus ? theme.accent : "transparent"
                }
                contentItem: Column {
                    spacing: 6
                    RowLayout {
                        width: parent.width - 36
                        spacing: 8
                        Label {
                            id: headword
                            Layout.maximumWidth: parent.width
                            Layout.alignment: Qt.AlignBaseline
                            text: card.modelData.word
                            textFormat: Text.PlainText
                            font.pixelSize: game.normal
                            font.weight: Font.Medium
                            wrapMode: Text.Wrap
                        }
                        PartOfSpeech {
                            objectName: "choicePartOfSpeech"
                            Layout.alignment: Qt.AlignBaseline
                            Layout.maximumWidth: parent.width * 0.45
                            text: game.question.target.pos
                        }
                        Item { Layout.fillWidth: true }
                    }
                    Label {
                        objectName: "matchDefinition"
                        visible: game.submitted
                        width: parent.width
                        text: game.submitted ? Typography.definitionText(card.modelData.definition) : ""
                        textFormat: Text.PlainText
                        font.pixelSize: game.small
                        color: Window.window.textSecondary
                        wrapMode: Text.Wrap
                    }
                    Label {
                        objectName: "matchHint"
                        visible: card.revealed
                        width: parent.width
                        text: card.revealed ? card.modelData.sentence : ""
                        textFormat: Text.PlainText
                        font.pixelSize: game.small
                        color: Window.window.textSecondary
                        wrapMode: Text.Wrap
                        opacity: card.revealed ? 1 : 0
                        Behavior on opacity {
                            enabled: game.motion
                            NumberAnimation { duration: 140 }
                        }
                    }
                }
            }
            // Keep clicks on an exhausted bulb from reaching the answer underneath.
            MouseArea {
                anchors.fill: bulb
                enabled: !bulb.enabled
            }
            ActionIcon {
                id: bulb
                anchors.right: parent.right
                anchors.rightMargin: 6
                y: answer.topPadding + (headword.height - height) / 2
                glyph: "lightbulb"
                text: qsTr("Reveal a sentence for %1").arg(card.modelData.word)
                enabled: !card.revealed
                ink: card.revealed ? "#f7d77b" : Window.window.textSecondary
                icon.color: enabled ? ink : Qt.alpha(ink, 0.4)
                onClicked: {
                    card.revealed = true
                    game.hints++
                    if (game.selected >= 0) choices.itemAt(game.selected).focusAnswer()
                }
            }
            function focusAnswer() { answer.forceActiveFocus() }
        }
    }

    RowLayout {
        width: parent.width
        visible: !!game.question
        Label {
            Layout.fillWidth: true
            text: !game.submitted ? qsTr("Select a word, then click it again or press Enter.")
                : game.solved ? qsTr("Correct!") : qsTr("Correct answer: %1").arg(game.question.cards[game.question.correct].word)
            textFormat: Text.PlainText
            font.pixelSize: game.small
            color: game.submitted ? "#91d9a4" : Window.window.textSecondary
            wrapMode: Text.Wrap
        }
        Button {
            visible: game.submitted
            objectName: "nextMeaning"
            text: game.sampleQuestion ? qsTr("Retry") : qsTr("Next")
            Keys.onReturnPressed: click()
            onClicked: game.next()
            ClickCursor {}
        }
    }
}
