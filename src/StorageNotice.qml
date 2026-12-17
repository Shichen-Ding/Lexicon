import QtQuick
import QtQuick.Controls

Dialog {
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(440, parent.width - 24)
    modal: true
    standardButtons: Dialog.Ok
    title: backend.backupWarning ? qsTr("Check Wordbook storage") : qsTr("Wordbook storage upgraded")
    contentItem: Label {
        wrapMode: Text.Wrap
        text: backend.backupWarning || qsTr("Your original files are saved in a legacy-v1 folder. Older versions cannot use this profile. Close any older windows and use a separate profile for rollback.")
    }
}
