import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

Pane {
    id: demo
    required property string heading
    required property bool motionEnabled
    // Match the draft's Markdown headings. Other release notes remain readable as text.
    readonly property Component example: ({
        "Meaning Match": match,
        "Practice goals": goals,
        "Unlockables": locks,
        "New badges": badges,
        "Data & Sync": sync,
        "Experimental features": experimental,
        "Developer previews": developer
    })[heading] ?? null
    visible: !!example
    padding: 12
    background: Rectangle {
        radius: 12
        color: Qt.alpha(theme.accent, 0.08)
    }
    contentItem: Loader {
        active: demo.visible
        sourceComponent: demo.example
    }

    component SampleButton: Button {
        flat: true
        checkable: true
        icon.color: theme.accent
        Material.foreground: checked ? theme.accent : Window.window.textPrimary
        horizontalPadding: 8
        ClickCursor {}
    }

    Component {
        id: match
        ColumnLayout {
            property int answer: -1
            id: quiz
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: quiz.answer < 0 ? qsTr("A sudden, steep fall.")
                    : quiz.answer === 1 ? qsTr("Correct! A plummet is a steep fall.") : qsTr("Try again.")
                wrapMode: Text.Wrap
            }
            Flow {
                Layout.fillWidth: true
                layoutDirection: Qt.LeftToRight
                Repeater {
                    model: ["drift", "plummet", "glimpse"]
                    SampleButton {
                        required property int index
                        required property string modelData
                        width: parent.width / (parent.width < 300 ? 1 : 3)
                        text: modelData
                        checkable: false
                        highlighted: quiz.answer === index
                        onClicked: quiz.answer = index
                    }
                }
            }
        }
    }
    Component {
        id: goals
        ColumnLayout {
            PracticeStatus { id: goalsStatus }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: count.value < goalsStatus.sentenceGoal
                    ? qsTr("Sentence Writing · %1/%2").arg(count.value).arg(goalsStatus.sentenceGoal)
                    : count.value < count.to
                    ? qsTr("Meaning Match · %1/%2").arg(count.value - goalsStatus.sentenceGoal).arg(goalsStatus.matchWords)
                    : qsTr("Both exercises unlocked")
                wrapMode: Text.Wrap
            }
            Slider {
                id: count
                Layout.fillWidth: true
                Accessible.name: qsTr("Simulated words")
                value: 3
                to: goalsStatus.matchGoal
                stepSize: 1
                snapMode: Slider.SnapAlways
            }
        }
    }
    Component {
        id: locks
        RowLayout {
            spacing: 0
            Item { Layout.fillWidth: true }
            Repeater {
                model: 3
                ToolButton {
                    id: mystery
                    required property int index
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 60
                    icon.source: "qrc:/icons/lock.svg"
                    icon.width: 32
                    icon.height: 32
                    icon.color: theme.accent
                    Accessible.name: qsTr("Mystery lock %1").arg(index + 1)
                    onClicked: if (demo.motionEnabled) wobble.restart()
                    ClickCursor {}
                    SequentialAnimation {
                        id: wobble
                        RotationAnimation { target: mystery; to: -14; duration: 85; easing.type: Easing.OutQuad }
                        RotationAnimation { target: mystery; to: 10; duration: 125; easing.type: Easing.InOutSine }
                        RotationAnimation { target: mystery; to: -5; duration: 120; easing.type: Easing.InOutSine }
                        RotationAnimation { target: mystery; to: 0; duration: 100; easing.type: Easing.InOutSine }
                    }
                }
            }
            Item { Layout.fillWidth: true }
        }
    }
    Component {
        id: badges
        SampleButton {
            icon.source: "qrc:/icons/wordbook.svg"
            text: checked ? "sprightly" : "sprightly     " + qsTr("NEW")
        }
    }
    Component {
        id: sync
        SampleButton {
            icon.source: checked ? "qrc:/icons/check.svg" : "qrc:/icons/update.svg"
            text: checked ? qsTr("Demo complete") : qsTr("Simulate sync")
        }
    }
    Component {
        id: experimental
        RowLayout {
            CheckBox { text: qsTr("Wordmap") }
            CheckBox { text: qsTr("Notepad") }
        }
    }
    Component {
        id: developer
        SampleButton {
            icon.source: checked ? "qrc:/icons/sparkle.svg" : "qrc:/icons/developer.svg"
            text: checked ? qsTr("NEW") : qsTr("Replay badge")
        }
    }
}
