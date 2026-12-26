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
    readonly property var timings: body.match(/\d+(?:\.\d+)? ms/g) ?? []
    readonly property var datasets: (body.match(/[\d,]+ words/g) ?? []).map(value => value.split(" ")[0])
    readonly property bool comparison: heading === "Performance Optimisation"
        && measurements.length === 2 && timings.length === 2 && datasets.length === 2
    // Match the draft's Markdown headings. Other release notes remain readable as text.
    readonly property Component example: ({
        "Performance Optimisation": measurements.length === 2 ? memory : null,
        "Meet Lexicat": mascotExample,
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
    padding: comparison ? 0 : 12
    background: Rectangle {
        visible: !demo.comparison
        radius: 12
        color: Qt.alpha(theme.accent, 0.08)
    }
    contentItem: Loader {
        active: demo.visible
        sourceComponent: demo.example
    }

    Component {
        id: mascotExample
        Item {
            implicitHeight: 115
            DictionaryMascot {
                anchors.centerIn: parent
                width: 155
                height: 115
                accent: theme.accent
                ink: theme.accentForeground
                motionEnabled: demo.motionEnabled
            }
        }
    }

    component SampleButton: Button {
        flat: true
        checkable: true
        icon.color: theme.accent
        Material.foreground: checked ? theme.accent : Window.window.textPrimary
        horizontalPadding: 8
        ClickCursor {}
    }

    component MetricCard: Rectangle {
        id: card
        required property string title
        required property string glyph
        required property var values
        required property string dataset
        readonly property color muted: Window.window?.textSecondary ?? demo.palette.placeholderText
        readonly property color ink: Window.window?.textPrimary ?? demo.palette.windowText
        readonly property real beforeValue: Math.max(1, parseFloat(values[0]))
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        implicitHeight: details.implicitHeight + 26
        color: Qt.alpha(ink, 0.035)
        border.color: Qt.alpha(ink, 0.12)
        radius: 8

        ColumnLayout {
            id: details
            anchors.fill: parent
            anchors.margins: 13
            spacing: 9
            RowLayout {
                spacing: 7
                ControlsImpl.IconImage {
                    source: "qrc:/icons/" + card.glyph + ".svg"
                    sourceSize: Qt.size(16, 16)
                    color: card.ink
                    opacity: 0.84
                }
                Label {
                    Layout.fillWidth: true
                    text: card.title
                    color: card.ink
                    opacity: 0.84
                    font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                    wrapMode: Text.Wrap
                }
            }
            Label {
                objectName: card.glyph + "Change"
                readonly property int reduction: Math.round(100 * (1 - parseFloat(card.values[1]) / card.beforeValue))
                text: (reduction > 0 ? "−" : reduction < 0 ? "+" : "") + Math.abs(reduction) + "%"
                color: theme.accent
                font.pixelSize: Typography.scaled(34, backend.fontSizePercent, Window.window)
                font.weight: Font.Medium
                Layout.bottomMargin: 5
            }
            Repeater {
                model: card.values
                ColumnLayout {
                    required property int index
                    required property string modelData
                    Layout.fillWidth: true
                    spacing: 5
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: index === 0 ? qsTr("Before") : qsTr("Now")
                            color: card.muted
                            font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                        }
                        Label {
                            text: modelData
                            font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                            color: index === 0 ? card.muted : theme.accent
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 5
                        radius: height / 2
                        color: Qt.alpha(card.ink, 0.1)
                        Rectangle {
                            width: parent.width * Math.min(1, parseFloat(modelData) / card.beforeValue)
                            height: parent.height
                            radius: parent.radius
                            color: index === 0 ? Qt.alpha(card.muted, 0.75) : theme.accent
                        }
                    }
                }
            }
            Label {
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: qsTr("%1-word dataset").arg(card.dataset)
                visible: !!card.dataset
                color: card.muted
                font.pixelSize: Typography.scaled(11, backend.fontSizePercent, Window.window)
                wrapMode: Text.Wrap
            }
        }
    }

    Component {
        id: memory
        ColumnLayout {
            objectName: "tourMemory"
            spacing: 14
            GridLayout {
                Layout.fillWidth: true
                columns: width >= 2 * Typography.scaled(185, backend.fontSizePercent, Window.window) + 12 ? 2 : 1
                columnSpacing: 12
                rowSpacing: 12
                MetricCard {
                    visible: demo.comparison
                    title: qsTr("Editing latency")
                    glyph: "stopwatch"
                    values: demo.comparison ? demo.timings : []
                    dataset: demo.datasets[0] ?? ""
                }
                MetricCard {
                    title: qsTr("RAM consumption")
                    glyph: "chip"
                    values: demo.measurements
                    dataset: demo.datasets[1] ?? ""
                }
            }
            Label {
                Layout.fillWidth: true
                visible: demo.comparison
                text: qsTr("Measured on Linux under controlled benchmark conditions.")
                color: Window.window?.textSecondary ?? palette.placeholderText
                font.pixelSize: Typography.scaled(11, backend.fontSizePercent, Window.window)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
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
                Dropdown {
                    id: sourcePicker
                    objectName: "tourSource"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    model: [qsTr("Study group"), qsTr("Podcast"), qsTr("Personal writing"), "-"]
                    markSelection: true
                    chevronColor: Window.window.textSecondary
                    Accessible.name: qsTr("Sample sentence source")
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
