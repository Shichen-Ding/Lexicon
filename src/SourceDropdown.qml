import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts

Dropdown {
    id: control
    required property color deleteColor
    readonly property bool confirming: confirm.visible
    property bool expanded: false
    property string menuSource: ""
    property bool archivedMenu: false
    property var names: []
    property var archived: []
    signal editOption(int index)
    signal renameRequested(string name)
    signal deleteRequested(string name)
    signal archiveFailed()
    signal selectionArchived()

    editableOptionCount: names.length
    textRole: "label"
    model: ListModel { id: options }
    ListModel { id: archiveOptions }
    readonly property color ink: control.Material.foreground
    readonly property color dividerColor: Qt.alpha(ink, 0.14)
    // A saved attribution can outlive its place in the assignable list.
    property string retainedSource: ""
    readonly property string selectedName: names[currentIndex] ?? (currentIndex < 0 ? retainedSource : "")
    displayText: currentIndex < 0 ? selectedName : currentText
    extraHeight: optionHeight * (1 + (expanded ? archived.length : 0)) + 1
    onEditOption: index => renameRequested(names[index])

    // Keep the model and unaffected delegates alive when a source moves.
    function refresh() {
        const selected = retainedSource || selectedName
        const creating = currentIndex === names.length + 1
        const hidden = backend.archivedSentenceSources()
        const excluded = new Set(hidden)
        const active = backend.sentenceSources().filter(name => !excluded.has(name))
        archived = hidden
        reconcile(archiveOptions, hidden)
        reconcile(options, active.concat(["-", qsTr("+ New source")]))
        names = active
        const index = active.indexOf(selected)
        currentIndex = creating ? active.length + 1 : index >= 0 ? index
            : excluded.has(retainedSource) ? -1 : active.length
        if (selected && excluded.has(selected))
            selectionArchived()
    }

    function reconcile(rows, labels) {
        for (let i = 0; i < labels.length; ++i) {
            if (rows.get(i)?.label === labels[i])
                continue
            if (rows.get(i + 1)?.label === labels[i])
                rows.remove(i)
            else
                rows.insert(i, {label: labels[i]})
        }
        if (rows.count > labels.length)
            rows.remove(labels.length, rows.count - labels.length)
    }

    Connections {
        target: backend
        function onSentenceSourcesChanged() { control.refresh() }
    }
    Connections {
        target: control.popup
        function onClosed() {
            actions.close()
            control.expanded = false
        }
    }

    component MoreButton: ToolButton {
        required property string sourceName
        property bool archivedRow: false
        objectName: "sourceActions-" + sourceName
        width: 32
        height: control.optionHeight
        icon.source: "qrc:/icons/ellipsis.svg"
        icon.width: 18
        icon.height: 18
        icon.color: hovered || visualFocus ? theme.accent : control.ink
        Accessible.name: qsTr("Actions for %1").arg(sourceName)
        ClickCursor {}
        onClicked: {
            control.menuSource = sourceName
            control.archivedMenu = archivedRow
            const point = mapToItem(control.popup.contentItem, width, height)
            const bottom = mapToItem(Overlay.overlay, 0, height).y
            const above = bottom + actions.implicitHeight + actions.margins > Overlay.overlay.height
            actions.popup(point.x - actions.width, above ? point.y - height - actions.implicitHeight : point.y)
        }
    }
    optionAction: MoreButton { sourceName: parent.optionText }

    lastOptionFooter: Column {
        width: ListView.view?.width ?? 0
        Rectangle { width: parent.width; height: 1; color: control.dividerColor }
        MenuItem {
            id: toggle
            objectName: "archivedSourcesToggle"
            width: parent.width
            height: control.optionHeight
            padding: 10
            font: control.font
            Accessible.name: qsTr("Archived sources (%1)").arg(control.archived.length)
            Accessible.expanded: control.expanded
            ClickCursor {}
            onClicked: control.expanded = !control.expanded
            background: Rectangle {
                radius: Math.min(5, theme.radius)
                color: toggle.hovered || toggle.visualFocus ? control.optionHoverColor : "transparent"
            }
            contentItem: RowLayout {
                spacing: 7
                ControlsImpl.IconImage {
                    source: "qrc:/icons/archive.svg"
                    sourceSize: Qt.size(16, 16)
                    color: control.ink
                }
                Label {
                    Layout.fillWidth: true
                    text: qsTr("Archived sources")
                    font: control.font
                    elide: Text.ElideRight
                    color: control.ink
                }
                Label {
                    text: control.archived.length
                    font.pixelSize: control.font.pixelSize * 0.92
                    color: Qt.alpha(control.ink, 0.64)
                }
                ControlsImpl.IconImage {
                    source: control.expanded ? "qrc:/icons/chevron-down.svg" : "qrc:/icons/chevron-right.svg"
                    sourceSize: Qt.size(16, 16)
                    color: control.ink
                }
            }
        }
        Repeater {
            model: control.expanded ? archiveOptions : null
            delegate: Rectangle {
                required property string label
                width: parent.width
                height: control.optionHeight
                radius: Math.min(5, theme.radius)
                color: hover.hovered ? control.optionHoverColor : "transparent"
                HoverHandler { id: hover }
                Label {
                    anchors.fill: parent
                    leftPadding: 10
                    rightPadding: 70
                    verticalAlignment: Text.AlignVCenter
                    font: control.font
                    textFormat: Text.PlainText
                    text: parent.label
                    elide: Text.ElideRight
                    color: Qt.alpha(control.ink, 0.68)
                }
                ControlsImpl.IconImage {
                    visible: control.selectedName === parent.label
                    source: visible ? "qrc:/icons/check.svg" : ""
                    sourceSize: Qt.size(16, 16)
                    anchors.right: parent.right
                    anchors.rightMargin: 48
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.alpha(control.ink, 0.68)
                }
                MoreButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    sourceName: parent.label
                    archivedRow: true
                }
            }
        }
        MenuItem {
            id: create
            objectName: "newSourceAction"
            width: parent.width
            height: control.optionHeight
            font: control.font
            padding: 10
            text: qsTr("+ New source")
            ClickCursor {}
            background: Rectangle {
                radius: Math.min(5, theme.radius)
                color: create.hovered || create.visualFocus || control.highlightedIndex === control.count - 1
                       ? control.optionHoverColor : "transparent"
            }
            onClicked: {
                control.popup.close()
                control.currentIndex = control.count - 1
                control.activated(control.currentIndex)
            }
        }
    }

    component SourceAction: MenuItem {
        id: action
        font: control.font
        height: control.optionHeight
        hoverEnabled: true
        ClickCursor {}
        background: Rectangle {
            radius: Math.min(5, theme.radius)
            color: action.hovered || action.highlighted || action.down
                ? control.optionHoverColor : "transparent"
            Behavior on color {
                enabled: control.motionEnabled
                ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
        }
    }

    // Parent to the popup surface, outside the clipped ListView.
    Menu {
        id: actions
        objectName: "sourceContextMenu"
        parent: control.popup.contentItem
        popupType: Popup.Item
        enter.enabled: control.motionEnabled
        exit.enabled: control.motionEnabled
        margins: 8
        padding: 4
        width: Math.max(148, actionFont.advanceWidth(qsTr("Restore")) + 72)
        FontMetrics { id: actionFont; font: control.font }
        background: Rectangle {
            radius: Math.min(8, theme.radius)
            color: control.Material.dialogColor
            border.color: control.dividerColor
        }
        SourceAction {
            objectName: "editSourceAction"
            text: qsTr("Edit")
            icon.source: "qrc:/icons/edit.svg"
            onTriggered: {
                control.popup.close()
                control.renameRequested(control.menuSource)
            }
        }
        SourceAction {
            objectName: "archiveSourceAction"
            text: control.archivedMenu ? qsTr("Restore") : qsTr("Archive")
            icon.source: control.archivedMenu ? "qrc:/icons/undo.svg" : "qrc:/icons/archive.svg"
            onTriggered: {
                if (!backend.setSentenceSourceArchived(control.menuSource, !control.archivedMenu))
                    control.archiveFailed()
            }
        }
        MenuSeparator {
            padding: 3
            contentItem: Rectangle { implicitHeight: 1; color: control.dividerColor }
        }
        SourceAction {
            objectName: "deleteSourceAction"
            text: qsTr("Delete")
            icon.source: "qrc:/icons/trash.svg"
            Material.foreground: control.deleteColor
            icon.color: control.deleteColor
            onTriggered: {
                control.popup.close()
                confirm.open()
            }
        }
    }
    Dialog {
        id: confirm
        objectName: "deleteSourceDialog"
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        enter.enabled: control.motionEnabled
        exit.enabled: control.motionEnabled
        width: Math.min(380, (parent?.width ?? 404) - 24)
        background: Rectangle {
            color: control.Material.dialogColor
            radius: theme.radius
            border.color: control.dividerColor
        }
        title: qsTr("Delete source?")
        header: null
        footer: null
        contentItem: Column {
            spacing: 16
            Label {
                text: confirm.title
                font.pixelSize: control.font.pixelSize + 5
                font.weight: Font.Medium
            }
            Label {
                width: confirm.width - confirm.leftPadding - confirm.rightPadding
                text: qsTr("Remove “%1” from all sentences? Your words and sentences will be kept.").arg(control.menuSource)
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
            Row {
                anchors.right: parent.right
                Button {
                    text: qsTr("Cancel")
                    flat: true
                    onClicked: confirm.reject()
                }
                Button {
                    text: qsTr("Delete")
                    flat: true
                    Material.foreground: control.deleteColor
                    onClicked: confirm.accept()
                }
            }
        }
        onAccepted: control.deleteRequested(control.menuSource)
    }
}
