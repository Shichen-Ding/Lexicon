import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

ColumnLayout {
    id: panel
    required property bool motionEnabled
    required property var testTime
    signal testTimeRequested(var value)
    signal previewRequested(string page)
    signal noticeRequested(string kind)
    signal replayWarning()
    spacing: 10

    component Heading: SettingsCaption {
        Layout.topMargin: 4
    }

    component ReplayAction: SettingsAction {
        id: replay
        glyph: "update"
        property string confirmation
        function confirm(message) {
            confirmation = message
            clear.restart()
        }
        Timer {
            id: clear
            interval: 3200
            onTriggered: replay.confirmation = ""
        }
        onVisibleChanged: if (!visible) confirmation = ""
    }

    component Confirmation: SettingsCaption {
        required property ReplayAction action
        text: action.confirmation
        visible: text.length > 0
        color: theme.accent
    }

    SettingsCaption {
        text: qsTr("Preview locked features and replay notifications.")
    }

    Heading { text: qsTr("Dictionary mascot position") + " · " + backend.mascotPosition + "%" }
    SettingsCard {
        padding: 10
        contentItem: ColumnLayout {
            Item {
                Layout.fillWidth: true
                implicitHeight: 69
                DictionaryMascot {
                    id: mascotPreview
                    objectName: "mascotPreview"
                    testTime: panel.testTime
                    width: 93
                    height: 69
                    x: (parent.width - width) * backend.mascotPosition / 100
                    accent: theme.accent
                    ink: theme.accentForeground
                    motionEnabled: panel.motionEnabled
                }
            }
            SettingsCaption {
                visible: !!panel.testTime
                text: mascotPreview.greeting
                horizontalAlignment: Text.AlignHCenter
            }
            Slider {
                objectName: "mascotPositionSlider"
                Layout.fillWidth: true
                Accessible.name: qsTr("Dictionary mascot position")
                from: 0
                to: 100
                stepSize: 1
                value: backend.mascotPosition
                onMoved: backend.mascotPosition = Math.round(value)
            }
            Switch {
                objectName: "mascotClockSwitch"
                text: qsTr("Test mascot time")
                checked: !!panel.testTime
                onToggled: {
                    const now = checked ? new Date() : null
                    if (now) clockInput.initialize(now)
                    panel.testTimeRequested(now)
                }
            }
            TextField {
                id: clockInput
                objectName: "mascotClockInput"
                Layout.fillWidth: true
                visible: !!panel.testTime
                Accessible.name: qsTr("Mascot month, day and 24-hour time")
                placeholderText: "MM-DD | HH:mm"
                selectByMouse: true
                property bool invalid: false
                function initialize(value) {
                    text = Qt.formatDateTime(value, "MM-dd | HH:mm")
                    invalid = false
                }
                Component.onCompleted: if (panel.testTime) initialize(panel.testTime)
                onTextEdited: {
                    // Keep the draft independent of the last valid preview.
                    const parts = /^(\d{2})-?(\d{2})\s*\|?\s*(\d{2}):?(\d{2})$/.exec(text.trim())
                    // Use a leap year so February 29 can always be previewed.
                    const date = parts && new Date(2000, Number(parts[1]) - 1, Number(parts[2]),
                                                  Number(parts[3]), Number(parts[4]))
                    invalid = !date || Qt.formatDateTime(date, "MMddHHmm") !== parts.slice(1).join("")
                    if (!invalid) panel.testTimeRequested(date)
                }
            }
            SettingsCaption {
                visible: !!panel.testTime
                text: clockInput.invalid ? qsTr("Enter a valid date and time (MM-DD | HH:mm).")
                                         : qsTr("MM-DD | HH:mm · Mascot only. Resets on restart.")
            }
        }
    }

    Heading { text: qsTr("Practice") }
    SettingsCard {
        contentItem: ColumnLayout {
            spacing: 0
            SettingsAction {
                divider: false
                glyph: "lock"
                text: qsTr("Preview locks")
                onClicked: panel.previewRequested("practice")
            }
            ReplayAction {
                id: resetPractice
                text: qsTr("Reset badges")
                onClicked: {
                    backend.resetPracticeBadges()
                    confirm(qsTr("Unlocked exercises will show NEW until opened."))
                }
            }
        }
    }
    Confirmation { action: resetPractice }

    Heading { text: qsTr("Wordbook") }
    SettingsCard {
        contentItem: ReplayAction {
            id: replayWords
            divider: false
            text: qsTr("Replay badges")
            enabled: backend.notebookSize > 0
            onClicked: {
                const count = backend.replayWordbookBadges()
                confirm(count === 1 ? qsTr("Marked the latest word NEW.")
                    : qsTr("Marked the two latest words NEW."))
            }
        }
    }
    Confirmation { action: replayWords }

    Heading { text: qsTr("Activity Calendar") }
    SettingsCard {
        contentItem: ColumnLayout {
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: panel.width < 230 ? 8 : 12
                Layout.rightMargin: Layout.leftMargin
                Layout.minimumHeight: 43
                spacing: panel.width < 230 ? 6 : 10
                ControlsImpl.IconImage {
                    source: backend.calendarUnlocked && !backend.calendarNotice
                        ? "qrc:/icons/unlock.svg" : "qrc:/icons/lock.svg"
                    sourceSize: Qt.size(17, 17)
                    color: theme.accent
                }
                Label {
                    text: qsTr("Status")
                    font.pixelSize: Typography.scaled(16, backend.fontSizePercent, Window.window)
                    wrapMode: Text.Wrap
                }
                SettingsCaption {
                    horizontalAlignment: Text.AlignRight
                    text: !backend.calendarUnlocked ? qsTr("Locked")
                        : backend.calendarNotice ? qsTr("Ready to unlock") : qsTr("Unlocked")
                    color: !backend.calendarUnlocked ? Window.window.textSecondary
                        : backend.calendarNotice ? theme.accent : "#98c5a6"
                }
            }
            SettingsAction {
                glyph: "lock"
                text: qsTr("Preview locked state")
                onClicked: panel.previewRequested("calendar")
            }
            ReplayAction {
                id: replayCalendar
                text: qsTr("Replay unlock")
                enabled: backend.calendarUnlocked
                onClicked: {
                    backend.replayCalendarUnlock()
                    confirm(qsTr("Open Activity Calendar to replay the unlock."))
                }
            }
        }
    }
    Confirmation { action: replayCalendar }

    Heading { text: qsTr("Notices") }
    SettingsCard {
        contentItem: ColumnLayout {
            spacing: 0
            SettingsAction {
                divider: false
                glyph: "spoiler"
                text: qsTr("Replay spoiler warning")
                onClicked: panel.replayWarning()
            }
            SettingsAction {
                glyph: "update"
                text: qsTr("Preview update notice")
                onClicked: panel.noticeRequested("update")
            }
            SettingsAction {
                glyph: "sparkle"
                text: qsTr("What’s New in Lexicat %1").arg(Qt.application.version)
                onClicked: panel.noticeRequested("notes")
            }
            SettingsAction {
                glyph: "sparkle"
                text: qsTr("Preview next release")
                onClicked: panel.noticeRequested("next")
            }
        }
    }
}
