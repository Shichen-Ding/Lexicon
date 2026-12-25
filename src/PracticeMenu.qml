import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: menu
    required property var exercises
    signal chosen(string section)
    PracticeStatus { id: status }
    readonly property bool sentenceUnlocked: status.sentenceUnlocked
    readonly property bool matchUnlocked: status.matchUnlocked
    spacing: 16

    component ExerciseLock: Rectangle {
        id: lock
        required property int goal
        required property string title
        required property string instruction
        required property string progressName
        width: parent.width
        implicitHeight: details.implicitHeight + 26
        radius: Window.window.searchRadius
        color: Window.window.surfaceColor
        Accessible.role: Accessible.StaticText
        Accessible.name: qsTr("%1 locked. %2. %3").arg(title).arg(instruction).arg(count.text)

        RowLayout {
            id: details
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 14
            ControlsImpl.IconImage {
                source: "qrc:/icons/lock.svg"
                sourceSize: Qt.size(20, 20)
                color: Qt.alpha(Window.window.textSecondary, 0.7)
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 7
                Label {
                    id: requirement
                    Layout.fillWidth: true
                    text: lock.instruction
                    font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                    color: Window.window.textSecondary
                    wrapMode: Text.Wrap
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Qt.alpha(Window.window.textSecondary, 0.16)
                    Rectangle {
                        width: parent.width * Math.min(1, status.recorded / lock.goal)
                        height: parent.height
                        radius: parent.radius
                        color: Qt.alpha(Window.window.textSecondary, 0.65)
                    }
                }
            }
            Label {
                id: count
                objectName: lock.progressName
                text: status.recorded + "/" + lock.goal
                font: requirement.font
                color: Window.window.textSecondary
            }
        }
    }

    component ExerciseOption: ItemDelegate {
        id: option
        required property string exerciseId
        readonly property var modelData: menu.exercises.find(item => item.id === exerciseId)
        width: parent.width
        padding: 16
        hoverEnabled: true
        readonly property bool fresh: exerciseId === "sentence" ? status.newSentence
            : exerciseId === "match" && status.newMatch
        Accessible.name: fresh ? qsTr("%1, new").arg(modelData.title) : modelData.title
        Accessible.description: modelData.description
        onClicked: {
            if (fresh) backend.markPracticeOpened(exerciseId)
            menu.chosen(exerciseId)
        }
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
                text: option.modelData.title
                font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
                wrapMode: Text.Wrap
            }
            Label {
                objectName: option.exerciseId + "NewBadge"
                visible: option.fresh
                text: qsTr("NEW")
                font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                color: theme.accent
                Layout.minimumWidth: implicitWidth
            }
            Item { Layout.fillWidth: true }
            ControlsImpl.IconImage {
                source: "qrc:/icons/chevron-right.svg"
                sourceSize: Qt.size(17, 17)
                color: Window.window.textSecondary
                mirror: Qt.application.layoutDirection === Qt.RightToLeft
            }
        }
    }

    ExerciseLock {
        objectName: "sentenceWritingLock"
        visible: !menu.sentenceUnlocked
        goal: status.sentenceGoal
        title: qsTr("Sentence Writing")
        instruction: qsTr("Record %1 distinct words").arg(goal)
        progressName: "sentenceProgress"
    }
    ExerciseOption {
        exerciseId: "match"
        visible: menu.matchUnlocked
    }
    ExerciseOption {
        exerciseId: "sentence"
        visible: menu.sentenceUnlocked
    }
    ExerciseLock {
        objectName: "meaningMatchLock"
        visible: !menu.matchUnlocked
        goal: status.matchGoal
        title: qsTr("Meaning Match")
        instruction: qsTr("Record sentences for %1 distinct words").arg(goal)
        progressName: "matchProgress"
    }
    ExerciseOption { exerciseId: "essay" }
}
