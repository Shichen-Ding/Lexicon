import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl
import "Typography.js" as Typography
import QtQuick.Layouts

Pane {
    id: demo
    required property string heading
    required property bool motionEnabled
    required property string body
    readonly property string emblem: heading === "Dashboard" ? "dashboard"
        : heading === "Bugs Squashed" ? "bug" : ""
    readonly property var measurements: body.match(/\d+(?:\.\d+)? MiB/g) ?? []
    // Match the draft's Markdown headings. Other release notes remain readable as text.
    readonly property Component example: ({
        "Performance Optimisation": measurements.length === 2 ? memory : null,
        "Introducing Source": sourceExample,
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
        id: memory
        ColumnLayout {
            objectName: "tourMemory"
            spacing: 10
            Repeater {
                model: demo.measurements
                ColumnLayout {
                    required property int index
                    required property string modelData
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: index === 0 ? qsTr("Before") : qsTr("Now")
                            color: Window.window.textSecondary
                            wrapMode: Text.Wrap
                        }
                        Label {
                            text: modelData
                            font.weight: Font.DemiBold
                            color: index === 0 ? Window.window.textPrimary : theme.accent
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 7
                        radius: height / 2
                        color: Qt.alpha(Window.window.textPrimary, 0.08)
                        Rectangle {
                            width: parent.width * parseFloat(modelData)
                                / Math.max(1, ...demo.measurements.map(value => parseFloat(value)))
                            height: parent.height
                            radius: parent.radius
                            color: index === 0 ? Window.window.textSecondary : theme.accent
                        }
                    }
                }
            }
        }
    }

    Component {
        id: sourceExample
        ColumnLayout {
            spacing: 8
            Label {
                Layout.fillWidth: true
                text: qsTr("“Let’s go over the plan together.”")
                color: Window.window.textPrimary
                font.italic: true
                wrapMode: Text.Wrap
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ControlsImpl.IconImage {
                    source: "qrc:/icons/open-book.svg"
                    sourceSize: Qt.size(18, 18)
                    color: theme.accent
                }
                Label {
                    text: qsTr("Source")
                    color: Window.window.textSecondary
                    wrapMode: Text.Wrap
                }
                ComboBox {
                    id: sourcePicker
                    objectName: "tourSource"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    model: [qsTr("Study group"), qsTr("Podcast"), qsTr("Personal writing"), "-"]
                    Accessible.name: qsTr("Sample sentence source")
                    ClickCursor {}
                }
            }
            Label {
                objectName: "tourSourceResult"
                Layout.fillWidth: true
                text: sourcePicker.currentText === "-" ? qsTr("Next sentence · Unspecified")
                    : qsTr("Next sentence · %1").arg(sourcePicker.currentText)
                color: Window.window.textSecondary
                wrapMode: Text.Wrap
                font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
            }
        }
    }

    Component {
        id: match
        MeaningMatch {
            objectName: "tourMatch"
            readonly property var apple: ({
                "word": "apple", "definition": "A round fruit with a core.",
                "sentence": "I ate an apple for lunch."
            })
            readonly property var chair: ({
                "word": "chair", "definition": "A seat for one person.",
                "sentence": "She sat on the chair."
            })
            sampleQuestion: ({
                target: { pos: "noun", sense: chair },
                cards: [apple, chair],
                correct: 1
            })
        }
    }
    Component {
        id: goals
        ColumnLayout {
            Pane {
                id: exercise
                readonly property bool unlocked: count.value === count.to
                Layout.fillWidth: true
                padding: 12
                Accessible.role: Accessible.StaticText
                Accessible.name: unlocked ? qsTr("Sample exercise unlocked")
                    : qsTr("Sample exercise locked, %1 of 3 words").arg(count.value)
                background: Rectangle {
                    radius: Window.window.searchRadius
                    color: Window.window.surfaceColor
                    border.color: exercise.unlocked ? theme.accent : "transparent"
                    Behavior on border.color {
                        enabled: demo.motionEnabled
                        ColorAnimation { duration: 160 }
                    }
                }
                contentItem: RowLayout {
                    spacing: 12
                    ControlsImpl.IconImage {
                        source: exercise.unlocked ? "qrc:/icons/practice.svg" : "qrc:/icons/lock.svg"
                        sourceSize: Qt.size(22, 22)
                        color: exercise.unlocked ? theme.accent : Window.window.textSecondary
                    }
                    Label {
                        Layout.fillWidth: true
                        text: exercise.unlocked ? qsTr("Sample exercise") : qsTr("Record 3 words")
                        color: exercise.unlocked ? Window.window.textPrimary : Window.window.textSecondary
                        wrapMode: Text.Wrap
                    }
                    Label {
                        objectName: "sampleExerciseProgress"
                        text: exercise.unlocked ? qsTr("NEW") : count.value + "/" + count.to
                        color: exercise.unlocked ? theme.accent : Window.window.textSecondary
                        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                    }
                }
            }
            Slider {
                id: count
                objectName: "sampleExerciseWords"
                Layout.fillWidth: true
                Accessible.name: qsTr("Simulated words")
                to: 3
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
    component BadgeButton: SampleButton {
        id: badgeButton
        required property bool fresh
        Accessible.name: fresh ? qsTr("%1, new").arg(text) : text
        contentItem: RowLayout {
            spacing: 12
            Item { Layout.fillWidth: true }
            ControlsImpl.IconImage {
                source: badgeButton.icon.source
                sourceSize: Qt.size(22, 22)
                color: theme.accent
            }
            Label {
                text: badgeButton.text
                color: Window.window.textPrimary
                font: badgeButton.font
            }
            Label {
                objectName: "tourNewBadge"
                visible: badgeButton.fresh
                text: qsTr("NEW")
                color: theme.accent
                font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
            }
            Item { Layout.fillWidth: true }
        }
    }

    Component {
        id: badges
        BadgeButton {
            icon.source: "qrc:/icons/wordbook.svg"
            text: "sprightly"
            fresh: !checked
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
        BadgeButton {
            icon.source: checked ? "qrc:/icons/sparkle.svg" : "qrc:/icons/developer.svg"
            text: qsTr("Replay badge")
            fresh: checked
        }
    }
}
