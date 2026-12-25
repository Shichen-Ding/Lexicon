import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: workspace
    required property ModelSettings modelSettings
    signal lookupRequested(string term)
    signal scrollRequested(real position)
    property string section: ""
    property bool preview: false
    property real viewportHeight: 0
    readonly property string displayedSection: preview ? "" : section
    onPreviewChanged: if (preview) words.value = 3
    spacing: 16
    onSectionChanged: scrollRequested(0)

    PageHeading {
        width: parent.width
        visible: !!workspace.displayedSection && workspace.displayedSection !== "sentence"
        page: "practice"
        title: qsTr("Practice")
    }

    PracticeMenu {
        id: menu
        width: parent.width
        previewCount: workspace.preview ? Math.round(words.value) : -1
        visible: !workspace.displayedSection
        onChosen: section => workspace.section = section
    }

    Connections {
        target: menu.status
        function onSentenceUnlockedChanged() {
            if (!menu.status.sentenceUnlocked && (workspace.section === "sentence" || workspace.section === "usage"))
                workspace.section = ""
        }
        function onMatchUnlockedChanged() {
            if (!menu.status.matchUnlocked && workspace.section === "match")
                workspace.section = ""
        }
    }

    RowLayout {
        width: parent.width
        visible: !!workspace.displayedSection && workspace.displayedSection !== "sentence"
        spacing: 6
        ActionIcon {
            glyph: "arrow-left"
            text: workspace.section === "usage" ? qsTr("Back to sentences") : qsTr("Back to Practice")
            onClicked: workspace.section = workspace.section === "usage" ? "sentence" : ""
        }
        Label {
            Layout.fillWidth: true
            text: workspace.section === "usage" ? qsTr("My usage")
                : menu.exercises.find(item => item.id === workspace.section)?.title ?? ""
            font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
            wrapMode: Text.Wrap
        }
    }

    RowLayout {
        width: parent.width
        visible: workspace.displayedSection === "sentence"
        spacing: 4

        Button {
            id: goBack
            readonly property bool compact: workspace.width < font.pixelSize * 21
            display: compact ? AbstractButton.IconOnly : AbstractButton.TextBesideIcon
            implicitWidth: implicitContentWidth + leftPadding + rightPadding
            Accessible.name: qsTr("Back to Practice")
            flat: true
            leftPadding: 4
            rightPadding: 4
            icon.source: "qrc:/icons/arrow-left.svg"
            icon.width: 17
            icon.height: 17
            text: qsTr("Practice")
            font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
            Material.foreground: Window.window.textSecondary
            onClicked: workspace.section = ""
            ClickCursor {}
        }
        Label {
            visible: !goBack.compact
            text: "/"
            color: Window.window.textSecondary
            font: goBack.font
        }
        Label {
            Layout.fillWidth: true
            text: goBack.compact ? qsTr("Practice") + " / " + qsTr("Sentence Writing") : qsTr("Sentence Writing")
            font: goBack.font
            wrapMode: Text.Wrap
        }
        Button {
            flat: true
            font: goBack.font
            leftPadding: 4
            rightPadding: 4
            text: qsTr("My usage")
            onClicked: workspace.section = "usage"
            ClickCursor {}
        }
    }

    Loader {
        width: parent.width
        active: workspace.section === "match" && menu.status.matchUnlocked
        visible: active && !workspace.preview
        sourceComponent: MeaningMatch {
            onAdvanced: workspace.scrollRequested(0)
        }
    }

    // Keep started exercises alive so switching sections preserves drafts.
    component ExerciseLoader: Loader {
        required property string sectionName
        width: parent.width
        visible: workspace.displayedSection === sectionName
        active: false
        onVisibleChanged: if (visible) active = true
        Component.onCompleted: if (visible) active = true
    }

    ExerciseLoader {
        sectionName: "sentence"
        sourceComponent: SentencePractice {
            modelSettings: workspace.modelSettings
            onLookupRequested: term => workspace.lookupRequested(term)
        }
    }

    ExerciseLoader {
        sectionName: "usage"
        sourceComponent: SentenceUsage {}
    }

    ExerciseLoader {
        id: essay
        sectionName: "essay"
        sourceComponent: StructuredExercise {
            modelSettings: workspace.modelSettings
            onScrollRequested: position => {
                if (visible)
                    workspace.scrollRequested(essay.y + position)
            }
            onLookupRequested: term => workspace.lookupRequested(term)
        }
    }

    Item {
        visible: workspace.preview
        width: parent.width
        height: Math.max(tools.implicitHeight + 16, workspace.viewportHeight - menu.height - workspace.spacing)

        ColumnLayout {
            id: tools
            anchors.bottom: parent.bottom
            width: parent.width
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: qsTr("Simulated words") + "  " + menu.previewCount
                    font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                    wrapMode: Text.Wrap
                }
                Button {
                    text: qsTr("Reset")
                    flat: true
                    Material.foreground: theme.accent
                    onClicked: words.value = 3
                    ClickCursor {}
                }
            }
            Slider {
                id: words
                objectName: "practicePreviewWords"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                from: 0
                to: menu.maximumGoal
                stepSize: 1
                snapMode: Slider.SnapAlways
                value: 3
                Accessible.name: qsTr("Simulated words")
                ClickCursor {}
            }
            Label {
                Layout.fillWidth: true
                text: qsTr("Preview only. Your Wordbook and exercise access stay unchanged.")
                color: Window.window.textSecondary
                font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                wrapMode: Text.Wrap
            }
        }
    }
}
