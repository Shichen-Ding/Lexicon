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
    readonly property int normal: Typography.scaled(16, backend.fontSizePercent, Window.window)
    readonly property int inset: width < 230 ? 8 : 12
    readonly property bool connected: backend.githubSyncEnabled
    readonly property bool busy: backend.githubSyncBusy

    SettingsCaption { text: qsTr("Cloud sync") }
    SettingsCard {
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
                        SettingsCaption {
                            id: status
                            text: panel.busy ? qsTr("Syncing…")
                                : panel.connected ? qsTr("Connected") : qsTr("Not connected")
                            color: panel.busy ? theme.accent
                                : panel.connected ? "#98c5a6" : Window.window.textSecondary
                        }
                    }
                }
            }
            SettingsCaption {
                Layout.leftMargin: panel.inset
                Layout.rightMargin: panel.inset
                Layout.bottomMargin: 10
                text: backend.githubSyncStatus
                visible: text.length > 0 && text !== qsTr("Notebook synced with GitHub.")
            }
            SettingsAction {
                glyph: "update"
                text: panel.connected ? qsTr("Sync now") : qsTr("Connect GitHub")
                enabled: !panel.busy
                onClicked: panel.syncRequested()
            }
            SettingsAction {
                glyph: "disconnect"
                ink: "#ff777e"
                labelColor: ink
                text: qsTr("Disconnect")
                visible: panel.connected
                enabled: !panel.busy
                onClicked: backend.disconnectGitHub()
            }
            SettingsAction {
                glyph: "attention"
                text: qsTr("Review removals…")
                visible: !!backend.pendingLoss
                enabled: !panel.busy
                onClicked: panel.reviewRequested()
            }
            SettingsAction {
                glyph: "check"
                text: qsTr("Keep this device’s version")
                visible: !!backend.githubSyncConflict
                enabled: !panel.busy
                onClicked: backend.resolveGitHubConflict(true)
            }
            SettingsAction {
                glyph: "github"
                text: qsTr("Keep GitHub version")
                visible: !!backend.githubSyncConflict
                enabled: !panel.busy
                onClicked: backend.resolveGitHubConflict(false)
            }
        }
    }

    SettingsCaption {
        Layout.topMargin: 6
        text: qsTr("Local data")
    }
    SettingsCard {
        contentItem: ColumnLayout {
            spacing: 0
            SettingsAction {
                divider: false
                glyph: "import"
                text: qsTr("Import wordbook")
                onClicked: panel.importRequested()
            }
            SettingsAction {
                glyph: "export"
                text: qsTr("Export wordbook")
                enabled: panel.canExport
                onClicked: panel.exportRequested()
            }
            SettingsAction {
                glyph: "history"
                text: qsTr("Restore backup")
                enabled: !panel.busy
                onClicked: panel.restoreRequested()
            }
        }
    }
    SettingsCaption {
        visible: text.length > 0
        text: backend.backupWarning
    }
    SettingsCaption {
        visible: text.length > 0
        text: panel.transferStatus
    }
}
