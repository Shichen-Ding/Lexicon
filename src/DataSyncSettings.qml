import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

ColumnLayout {
    id: panel
    required property bool canExport
    required property string transferStatus
    signal syncRequested()
    signal reviewRequested()
    signal importRequested()
    signal exportRequested()
    signal restoreRequested()

    spacing: 8
    readonly property int small: Typography.scaled(14, backend.fontSizePercent, Window.window)
    readonly property int normal: Typography.scaled(16, backend.fontSizePercent, Window.window)
    readonly property int inset: width < 230 ? 8 : 12
    readonly property bool connected: backend.githubSyncEnabled
    readonly property bool busy: backend.githubSyncBusy

    component Caption: Label {
        Layout.fillWidth: true
        font.pixelSize: panel.small
        color: "#c9c9d2"
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    component Card: Pane {
        Layout.fillWidth: true
        padding: 0
        background: Rectangle {
            color: "#222228"
            radius: 12
        }
    }

    component ActionRow: ItemDelegate {
        id: row
        required property string glyph
        property bool divider: true
        property color ink: theme.accent
        property color labelColor: Window.window.textPrimary
        Layout.fillWidth: true
        Layout.minimumHeight: 43
        horizontalPadding: panel.inset
        verticalPadding: 10
        hoverEnabled: true
        Accessible.name: text
        Keys.onReturnPressed: click()
        ClickCursor {}
        background: Rectangle {
            radius: 10
            color: row.down ? Qt.alpha(theme.accent, 0.16)
                : row.hovered || row.visualFocus ? Qt.alpha(theme.accent, 0.08) : "transparent"
            border.color: row.visualFocus ? theme.accent : "transparent"
            Rectangle {
                visible: row.divider && !row.visualFocus
                x: panel.inset
                width: parent.width - 2 * panel.inset
                height: 1
                color: "#38383f"
            }
        }
        contentItem: RowLayout {
            spacing: panel.width < 230 ? 6 : 10
            opacity: row.enabled ? 1 : 0.45
            ControlsImpl.IconImage {
                source: "qrc:/icons/" + row.glyph + ".svg"
                sourceSize: Qt.size(17, 17)
                color: row.ink
            }
            Label {
                Layout.fillWidth: true
                text: row.text
                color: row.labelColor
                font.pixelSize: panel.normal
                wrapMode: Text.Wrap
            }
            ControlsImpl.IconImage {
                source: "qrc:/icons/chevron-right.svg"
                sourceSize: Qt.size(15, 15)
                color: "#c9c9d2"
                mirror: Qt.application.layoutDirection === Qt.RightToLeft
            }
        }
    }

    Caption { text: qsTr("Cloud sync") }
    Card {
        contentItem: ColumnLayout {
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: panel.inset
                spacing: 12
                ControlsImpl.IconImage {
                    source: "qrc:/icons/github.svg"
                    sourceSize: Qt.size(25, 25)
                    color: Window.window.textPrimary
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Label {
                        text: "GitHub"
                        color: Window.window.textPrimary
                        font.pixelSize: panel.normal
                        font.weight: Font.DemiBold
                    }
                    RowLayout {
                        spacing: 5
                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            color: status.color
                        }
                        Caption {
                            id: status
                            text: panel.busy ? qsTr("Syncing…")
                                : panel.connected ? qsTr("Connected") : qsTr("Not connected")
                            color: panel.busy ? theme.accent
                                : panel.connected ? "#98c5a6" : Window.window.textSecondary
                        }
                    }
                }
            }
            Caption {
                Layout.leftMargin: panel.inset
                Layout.rightMargin: panel.inset
                Layout.bottomMargin: 10
                text: backend.githubSyncStatus
                visible: text.length > 0 && text !== qsTr("Notebook synced with GitHub.")
            }
            ActionRow {
                glyph: "update"
                text: panel.connected ? qsTr("Sync now") : qsTr("Connect GitHub")
                enabled: !panel.busy
                onClicked: panel.syncRequested()
            }
            ActionRow {
                glyph: "disconnect"
                ink: "#ff777e"
                labelColor: ink
                text: qsTr("Disconnect")
                visible: panel.connected
                enabled: !panel.busy
                onClicked: backend.disconnectGitHub()
            }
            ActionRow {
                glyph: "attention"
                text: qsTr("Review removals…")
                visible: !!backend.pendingLoss
                enabled: !panel.busy
                onClicked: panel.reviewRequested()
            }
            ActionRow {
                glyph: "check"
                text: qsTr("Keep this device’s version")
                visible: !!backend.githubSyncConflict
                enabled: !panel.busy
                onClicked: backend.resolveGitHubConflict(true)
            }
            ActionRow {
                glyph: "github"
                text: qsTr("Keep GitHub version")
                visible: !!backend.githubSyncConflict
                enabled: !panel.busy
                onClicked: backend.resolveGitHubConflict(false)
            }
        }
    }

    Caption {
        Layout.topMargin: 6
        text: qsTr("Local data")
    }
    Card {
        contentItem: ColumnLayout {
            spacing: 0
            ActionRow {
                divider: false
                glyph: "import"
                text: qsTr("Import wordbook")
                onClicked: panel.importRequested()
            }
            ActionRow {
                glyph: "export"
                text: qsTr("Export wordbook")
                enabled: panel.canExport
                onClicked: panel.exportRequested()
            }
            ActionRow {
                glyph: "history"
                text: qsTr("Restore backup")
                enabled: !panel.busy
                onClicked: panel.restoreRequested()
            }
        }
    }
    Caption {
        visible: text.length > 0
        text: backend.backupWarning
    }
    Caption {
        visible: text.length > 0
        text: panel.transferStatus
    }
}
