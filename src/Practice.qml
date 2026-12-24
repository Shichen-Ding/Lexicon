import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: workspace
    required property ModelSettings modelSettings
    signal lookupRequested(string term)
    signal scrollRequested(real position)
    property string section: ""
    readonly property var exercises: [
        { id: "match", title: qsTr("Meaning Match"), icon: "list",
          description: qsTr("Match a definition to a Wordbook word using your saved sentences.") },
        { id: "sentence", title: qsTr("Sentence Writing"), icon: "spell-check",
          description: qsTr("Use a Wordbook word in context and get feedback.") },
        { id: "essay", title: qsTr("Essay Writing"), icon: "edit",
          description: qsTr("Build an essay in stages with guided questions.") }
    ]
    spacing: 16
    onSectionChanged: scrollRequested(0)

    PageHeading {
        width: parent.width
        visible: workspace.section !== "sentence"
        page: "practice"
        title: qsTr("Practice")
    }

    Repeater {
        model: workspace.exercises
        delegate: ItemDelegate {
            id: option
            required property var modelData
            visible: !workspace.section
            width: parent.width
            padding: 16
            hoverEnabled: true
            Accessible.name: modelData.title
            Accessible.description: modelData.description
            onClicked: workspace.section = modelData.id
            text: modelData.title
            Keys.onReturnPressed: click()
            ClickCursor {}

            background: Rectangle {
                radius: Window.window.searchRadius
                color: option.hovered || option.down || option.visualFocus
                    ? Qt.tint(Window.window.surfaceColor, Qt.alpha(theme.accent, 0.09))
                    : Window.window.surfaceColor
                border.color: option.visualFocus ? theme.accent : "transparent"
            }

            contentItem: RowLayout {
                spacing: 14
                ControlsImpl.IconImage {
                    source: "qrc:/icons/" + option.modelData.icon + ".svg"
                    sourceSize: Qt.size(22, 22)
                    color: theme.accent
                }
                Label {
                    Layout.fillWidth: true
                    text: option.modelData.title
                    font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
                    wrapMode: Text.Wrap
                }
                ControlsImpl.IconImage {
                    source: "qrc:/icons/chevron-right.svg"
                    sourceSize: Qt.size(17, 17)
                    color: Window.window.textSecondary
                    mirror: Qt.application.layoutDirection === Qt.RightToLeft
                }
            }
        }
    }

    RowLayout {
        width: parent.width
        visible: !!workspace.section && workspace.section !== "sentence"
        spacing: 6
        ActionIcon {
            glyph: "arrow-left"
            text: workspace.section === "usage" ? qsTr("Back to sentences") : qsTr("Back to Practice")
            onClicked: workspace.section = workspace.section === "usage" ? "sentence" : ""
        }
        Label {
            Layout.fillWidth: true
            text: workspace.section === "usage" ? qsTr("My usage")
                : workspace.exercises.find(item => item.id === workspace.section)?.title ?? ""
            font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
            wrapMode: Text.Wrap
        }
    }

    RowLayout {
        width: parent.width
        visible: workspace.section === "sentence"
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
        active: workspace.section === "match"
        visible: active
        sourceComponent: MeaningMatch {
            onAdvanced: workspace.scrollRequested(0)
        }
    }

    SentencePractice {
        width: parent.width
        visible: workspace.section === "sentence"
        modelSettings: workspace.modelSettings
        onLookupRequested: term => workspace.lookupRequested(term)
    }

    SentenceUsage {
        width: parent.width
        visible: workspace.section === "usage"
    }

    StructuredExercise {
        id: essay
        width: parent.width
        visible: workspace.section === "essay"
        modelSettings: workspace.modelSettings
        onScrollRequested: position => {
            if (visible)
                workspace.scrollRequested(essay.y + position)
        }
        onLookupRequested: term => workspace.lookupRequested(term)
    }
}
