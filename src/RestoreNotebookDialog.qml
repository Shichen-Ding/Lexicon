import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

Dialog {
    id: restore
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(460, parent.width - 24)
    title: qsTr("Restore Wordbook")
    modal: true
    signal completed(string message)
    property string revision
    property url externalFile
    property var snapshots: []

    onAboutToShow: {
        revision = backend.notebookRevision()
        externalFile = ""
        snapshots = backend.notebookBackups()
        choices.currentIndex = snapshots.length ? 0 : -1
    }

    contentItem: ColumnLayout {
        spacing: 8
        Dropdown {
            id: choices
            Layout.fillWidth: true
            visible: count > 0
            model: restore.snapshots.map(item => {
                const time = item.time.toLocaleString(Qt.locale(), Locale.ShortFormat)
                if (item.pinned) return qsTr("%1 · Protected").arg(time)
                return item.daily ? qsTr("%1 · Daily").arg(time) : qsTr("%1 · Before change").arg(time)
            })
            onActivated: restore.externalFile = ""
        }
        Button {
            Layout.fillWidth: true
            text: restore.externalFile.toString()
                ? decodeURIComponent(restore.externalFile.toString().split("/").pop())
                : qsTr("Choose backup file…")
            onClicked: picker.open()
            ClickCursor {}
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: qsTr("This replaces your Wordbook and pauses GitHub sync. Lexicon keeps a copy of your current data.")
        }
    }
    footer: DialogButtonBox {
        standardButtons: DialogButtonBox.Cancel
        Button {
            text: qsTr("Restore")
            enabled: !backend.githubSyncBusy && !!restore.revision
                && (!!restore.externalFile.toString() || choices.currentIndex >= 0)
            DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole
            ClickCursor {}
        }
    }
    onAccepted: {
        const file = externalFile.toString() ? externalFile : snapshots[choices.currentIndex].url
        const error = backend.restoreNotebook(file, revision)
        completed(error || qsTr("Wordbook restored."))
    }

    FileDialog {
        id: picker
        title: qsTr("Choose backup file")
        nameFilters: [qsTr("Wordbook backups (*.json.br *.json)"), qsTr("All files (*)")]
        onAccepted: {
            restore.externalFile = selectedFile
            choices.currentIndex = -1
        }
    }
}
