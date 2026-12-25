import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

ColumnLayout {
    id: panel
    signal previewRequested(string page)
    signal noticeRequested(string kind)
    signal replayWarning()
    signal sourceChanging()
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
        text: qsTr("Explore experimental features and replay notifications.")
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
            enabled: backend.notebook.length > 0
            onClicked: {
                const count = backend.replayWordbookBadges()
                confirm(count === 1 ? qsTr("Marked the latest word NEW.")
                    : qsTr("Marked the two latest words NEW."))
            }
        }
    }
    Confirmation { action: replayWords }
    SettingsCard {
        contentItem: SettingsAction {
            objectName: "openSentenceTimeline"
            divider: false
            glyph: "history"
            text: qsTr("Sentence timeline (experimental)")
            onClicked: timelineLoader.active = true
        }
    }
    Loader {
        id: timelineLoader
        active: false
        visible: false
        sourceComponent: SentenceTimeline {
            onSourceChanging: panel.sourceChanging()
            onClosed: timelineLoader.active = false
        }
        onLoaded: item.open()
    }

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
                text: qsTr("What’s New in Lexicon %1").arg(Qt.application.version)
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
