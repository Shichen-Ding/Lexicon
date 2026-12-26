import QtQuick
import QtQml.Models
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

// The switchable dictionary sources, drawn as tabs. Switching keeps the word
// on screen and asks the new source for it.
Item {
    id: root
    implicitHeight: actions.visible ? Math.max(sources.implicitHeight, actions.y + actions.height) : sources.implicitHeight
    implicitWidth: sources.implicitWidth + 6 + actions.width
    property bool editing: false
    onVisibleChanged: if (!visible) editing = false
    onEditingChanged: if (!editing) available.close()
    property color hint: "#9898a2"
    readonly property color accent: theme.accent
    readonly property color selectedText: theme.accent
    readonly property color selectionColor: Qt.alpha(theme.accent, 0.14)
    property bool showingAiDefinition: false
    property bool aiDefinitionAvailable: false
    property bool showAiBack: false
    property bool showAiRegenerate: false
    property bool aiRegenerateEnabled: false
    signal aiBackRequested()
    signal aiRegenerateRequested()
    signal dictionarySelected(string source)
    signal aiDefinitionSelected()

    readonly property bool compact: width <= 300
    readonly property int tabHeight: Math.max(29, Typography.scaled(13, backend.fontSizePercent, Window.window) + 14)
    readonly property string selectedSource: showingAiDefinition ? "ai" : backend.source

    Rectangle {
        anchors.left: parent.left
        width: sources.implicitWidth
        height: sources.implicitHeight
        radius: 7
        color: Window.window.surfaceColor
    }

    SlidingSelection {
        id: sourceSelection
        objectName: "dictionarySourceSelection"
        color: root.selectionColor
        radius: 6
        selectedItem: {
            const source = root.selectedSource
            for (let index = 0; index < sourceChips.count; ++index) {
                const chip = sourceChips.itemAt(index)
                if (chip?.modelData.id === source)
                    return chip
            }
            return null
        }
    }

    Flow {
        id: sources
        width: parent.width
        padding: 4
        spacing: 3

        function focusSource(index, offset) {
            const chip = sourceChips.itemAt(index + offset)
            if (chip) {
                chip.forceActiveFocus(Qt.TabFocusReason)
                chip.clicked()
            }
        }

        ToolButton {
            visible: root.showAiBack
            width: root.tabHeight
            height: root.tabHeight
            padding: 4
            icon.source: "qrc:/icons/arrow-left.svg"
            icon.width: 20
            icon.height: 20
            display: AbstractButton.IconOnly
            Accessible.name: qsTr("Back to AI results")
            ClickCursor {}
            onClicked: root.aiBackRequested()
        }

        ToolButton {
            visible: root.showAiRegenerate
            enabled: root.aiRegenerateEnabled
            width: root.tabHeight
            height: root.tabHeight
            padding: 4
            icon.source: "qrc:/icons/update.svg"
            icon.width: 20
            icon.height: 20
            display: AbstractButton.IconOnly
            Accessible.name: qsTr("Regenerate AI definition")
            ClickCursor {}
            HoverTip {
                text: parent.Accessible.name
                visible: parent.hovered
            }
            onClicked: root.aiRegenerateRequested()
        }

        move: Transition {
            enabled: sourceSelection.motionEnabled
            NumberAnimation { properties: "x,y"; duration: 145; easing.type: Easing.OutCubic }
        }

        Repeater {
            id: sourceChips
            model: tabs
        }

        DelegateModel {
            id: tabs
            model: Array.from(backend.enabledSources).concat(root.aiDefinitionAvailable
                ? [{ id: "ai", name: "AI Definition" }] : [])

            delegate: AbstractButton {
                id: chip
                objectName: "sourceTab-" + modelData.id
                required property var modelData
                required property int index
                readonly property bool ai: modelData.id === "ai"
                readonly property real selectionCoverage: sourceSelection.coverage(chip)
                Accessible.name: text
                Accessible.selected: root.selectedSource === modelData.id
                width: label.implicitWidth + (root.compact ? 12 : 20)
                height: root.tabHeight
                hoverEnabled: true
                text: qsTr(modelData.name)
                ClickCursor { enabled: !chip.movable }

                background: Rectangle {
                    radius: 6
                    color: pointer.dragging ? root.Window.window.surfaceColor
                        : chip.hovered || chip.visualFocus ? Qt.alpha(root.accent, 0.1) : "transparent"
                    border.width: pointer.dragging || chip.visualFocus ? 1 : 0
                    border.color: root.accent
                    opacity: pointer.dragging ? 1 : 1 - chip.selectionCoverage

                    Behavior on color {
                        enabled: sourceSelection.motionEnabled
                        ColorAnimation { duration: 120 }
                    }
                }

                contentItem: Text {
                    id: label
                    text: chip.text
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: sourceSelection.foreground(chip, root.hint, root.selectedText)
                    font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                }

                readonly property bool movable: root.editing && !ai && backend.enabledSources.length > 1
                z: pointer.dragging ? 1 : 0
                transform: Translate {
                    x: pointer.dragging ? pointer.dragPoint.x - pointer.grab.x - chip.x : 0
                    y: pointer.dragging ? pointer.dragPoint.y - pointer.grab.y - chip.y : 0
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    enabled: chip.movable
                    preventStealing: true
                    pressAndHoldInterval: 400
                    cursorShape: dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point grab
                    property point dragPoint
                    property int targetIndex: -1
                    readonly property bool dragging: targetIndex >= 0
                    property var slots: []

                    onPressed: mouse => {
                        grab = Qt.point(mouse.x, mouse.y)
                        // Freeze hit regions so shifting unequal tabs cannot
                        // reverse a move under a stationary pointer.
                        slots = []
                        for (let i = 0; i < backend.enabledSources.length; ++i) {
                            const tab = sourceChips.itemAt(i)
                            slots.push(Qt.rect(tab.x, tab.y, tab.width, tab.height))
                        }
                    }
                    function update(mouse) {
                        dragPoint = mapToItem(sources, mouse.x, mouse.y)
                        if (!dragging)
                            targetIndex = chip.index
                        const next = slots.findIndex(r => dragPoint.x >= r.x && dragPoint.x <= r.x + r.width
                            && dragPoint.y >= r.y && dragPoint.y <= r.y + r.height)
                        if (next >= 0 && next !== targetIndex) {
                            tabs.items.move(targetIndex, next)
                            targetIndex = next
                        }
                    }
                    onPressAndHold: mouse => { if (!dragging) update(mouse) }
                    onPositionChanged: mouse => {
                        if (dragging || (pressed && Math.hypot(mouse.x - grab.x, mouse.y - grab.y) >= 6))
                            update(mouse)
                    }
                    function cancel() {
                        if (dragging && targetIndex !== chip.index)
                            tabs.items.move(targetIndex, chip.index)
                        targetIndex = -1
                    }
                    onCanceled: cancel()
                    onReleased: mouse => {
                        if (!dragging) {
                            chip.clicked()
                            return
                        }
                        update(mouse)
                        if (!sources.contains(dragPoint)) {
                            cancel()
                            return
                        }
                        const target = backend.enabledSources[targetIndex].id
                        targetIndex = -1
                        backend.moveDictionaryTab(chip.modelData.id, target)
                    }
                }

                SourceAction {
                    visible: root.editing && !chip.ai && !pointer.dragging
                    enabled: backend.enabledSources.length > 1
                    width: 20
                    height: 20
                    x: -width / 2
                    y: -height / 2
                    opacity: enabled ? 1 : 0.4
                    text: enabled ? qsTr("Disable %1").arg(chip.text) : qsTr("Keep at least one dictionary enabled")
                    onClicked: backend.setDictionaryEnabled(chip.modelData.id, false)
                    CircleMark { anchors.centerIn: parent; plus: false }
                }

                Keys.onLeftPressed: sources.focusSource(index, Qt.application.layoutDirection === Qt.RightToLeft ? 1 : -1)
                Keys.onRightPressed: sources.focusSource(index, Qt.application.layoutDirection === Qt.RightToLeft ? -1 : 1)
                Keys.onReturnPressed: clicked()
                Keys.onMenuPressed: root.editing = true
                onPressAndHold: if (!actions.visible) root.editing = true
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: root.editing = true
                }
                onClicked: {
                    if (ai)
                        root.aiDefinitionSelected()
                    else
                        root.dictionarySelected(modelData.id)
                }
            }
        }
    }

    component SourceAction: AbstractButton {
        id: action
        implicitWidth: root.tabHeight
        implicitHeight: root.tabHeight
        hoverEnabled: true
        Accessible.name: text
        ClickCursor {}
        HoverTip { visible: action.hovered && !available.visible; text: action.text }
        background: Rectangle {
            radius: 6
            color: action.hovered || action.visualFocus ? Qt.alpha(root.accent, 0.1) : "transparent"
        }
    }

    component CircleMark: Rectangle {
        id: mark
        required property bool plus
        width: plus ? 20 : 14
        height: width
        radius: width / 2
        color: plus ? "transparent" : Window.window.surfaceColor
        border.color: plus ? root.accent : "#ff777e"
        border.width: 1.5
        antialiasing: true
        Rectangle {
            anchors.centerIn: parent
            width: mark.plus ? 10 : 8
            height: 2
            radius: 1
            color: mark.border.color
        }
        Rectangle {
            visible: mark.plus
            anchors.centerIn: parent
            width: 2
            height: 10
            radius: 1
            color: mark.border.color
        }
    }

    Row {
        id: actions
        visible: root.editing || (!root.compact && !wrapped && sources.implicitHeight <= root.tabHeight + 8)
        readonly property bool wrapped: sources.implicitWidth + 6 + width > root.width
        x: wrapped ? 0 : sources.implicitWidth + 6
        y: wrapped ? sources.implicitHeight + 3 : 4
        spacing: 3

        SourceAction {
            id: add
            visible: root.editing
            text: qsTr("Available dictionaries")
            onClicked: available.visible ? available.close() : available.open()
            CircleMark { anchors.centerIn: parent; plus: true }

            Popup {
                id: available
                x: parent.width - width
                y: parent.height + 6
                margins: 8
                padding: 8
                focus: true
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                background: Rectangle {
                    radius: 8
                    color: root.Window.window.surfaceColor
                    border.color: root.Window.window.lineColor
                }
                contentItem: ColumnLayout {
                    spacing: 2
                    Label {
                        padding: 6
                        text: add.text
                        color: root.hint
                        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                    }
                    Label {
                        visible: disabledSources.count === 0
                        padding: 6
                        text: qsTr("All dictionaries enabled")
                        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                    }
                    Repeater {
                        id: disabledSources
                        model: Array.from(backend.sources).filter(source =>
                            !backend.enabledSources.some(active => active.id === source.id))

                        SourceAction {
                            id: choice
                            required property var modelData
                            Layout.fillWidth: true
                            implicitWidth: contentItem.implicitWidth + 12
                            horizontalPadding: 6
                            text: qsTr(modelData.name)
                            contentItem: RowLayout {
                                spacing: 16
                                Label {
                                    Layout.fillWidth: true
                                    text: choice.text
                                    font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                                }
                                CircleMark { plus: true }
                            }
                            onClicked: {
                                available.close()
                                backend.setDictionaryEnabled(modelData.id, true)
                            }
                        }
                    }
                }
            }
        }

        SourceAction {
            id: edit
            text: root.editing ? qsTr("Done") : qsTr("Edit dictionaries")
            onClicked: root.editing = !root.editing
            ControlsImpl.IconImage {
                anchors.centerIn: parent
                width: root.editing ? 20 : 16
                height: width
                source: root.editing ? "qrc:/icons/check.svg" : "qrc:/icons/edit.svg"
                color: root.editing || edit.hovered ? root.accent : root.hint
            }
        }
    }
}
