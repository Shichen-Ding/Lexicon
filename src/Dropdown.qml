import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl

ComboBox {
    id: control

    property real menuWidth: width
    property bool markSelection: false
    property int editableOptionCount: 0
    signal editOption(int index)
    property size chevronSize: Qt.size(20, 20)
    property real chevronInset: padding
    property color chevronColor: "transparent"
    readonly property bool motionEnabled: backend.animationsEnabled
        && (Application.styleHints.accessibility?.motionPreference ?? 0) !== (Qt.MotionPreference?.ReducedMotion ?? 1)
    readonly property real optionHeight: Math.max(36, optionFont.height + 12)
    readonly property bool dark: control.Material.theme === Material.Dark
    readonly property color optionHoverColor: Qt.tint(control.Material.dialogColor,
        dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.13))
    readonly property color optionSelectedColor: Qt.tint(control.Material.dialogColor,
        dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06))

    hoverEnabled: true
    highlightOnHover: false
    ClickCursor {}

    property bool reopenOnRelease: false
    onPressedChanged: {
        if (pressed) {
            reopenOnRelease = menu.closing
        } else if (reopenOnRelease) {
            reopenOnRelease = false
            Qt.callLater(menu.open)
        }
    }

    FontMetrics { id: optionFont; font: control.font }

    indicator: ControlsImpl.IconImage {
        x: control.mirrored ? control.chevronInset : control.width - width - control.chevronInset
        y: (control.height - height) / 2
        width: control.chevronSize.width
        height: control.chevronSize.height
        source: "qrc:/icons/chevron-down.svg"
        opacity: control.enabled ? 1 : 0.45
        rotation: 180 * (1 - surface.offset)
        color: control.chevronColor
    }

    delegate: MenuItem {
        id: option
        required property int index
        width: ListView.view?.width ?? 0
        height: control.optionHeight
        padding: 10
        font: control.font
        text: control.textAt(index)
        readonly property bool selected: control.currentIndex === index
        highlighted: control.highlightedIndex === index
        hoverEnabled: control.hoverEnabled
        Accessible.selected: selected
        ClickCursor {}

        contentItem: Label {
            text: option.text
            textFormat: Text.PlainText
            readonly property int extra: (control.markSelection ? 22 : 0) + editAction.width
            rightPadding: control.mirrored ? 0 : extra
            leftPadding: control.mirrored ? extra : 0
            Loader {
                id: editAction
                active: option.index < control.editableOptionCount
                width: active ? 32 : 0
                height: control.optionHeight
                anchors.verticalCenter: parent.verticalCenter
                x: control.mirrored ? 0 : parent.width - width
                sourceComponent: ToolButton {
                    icon.source: "qrc:/icons/edit.svg"
                    icon.width: 16
                    icon.height: 16
                    icon.color: hovered || visualFocus ? theme.accent : control.Material.foreground
                    Accessible.name: qsTr("Rename %1").arg(option.text)
                    HoverTip { visible: parent.hovered; text: parent.Accessible.name }
                    ClickCursor {}
                    onClicked: {
                        control.popup.close()
                        control.editOption(option.index)
                    }
                }
            }
            ControlsImpl.IconImage {
                visible: control.markSelection && option.selected
                source: visible ? "qrc:/icons/check.svg" : ""
                sourceSize: Qt.size(16, 16)
                color: parent.color
                anchors.verticalCenter: parent.verticalCenter
                x: control.mirrored ? editAction.width : parent.width - width - editAction.width
            }
            font: option.font
            color: control.Material.foreground
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: Rectangle {
            radius: Math.min(5, theme.radius)
            color: option.hovered || (option.highlighted && !option.selected) ? control.optionHoverColor
                : option.selected ? control.optionSelectedColor : "transparent"

            Behavior on color {
                enabled: control.motionEnabled
                ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
        }
    }

    popup: Popup {
        id: menu
        readonly property int gap: 6
        readonly property int edge: 8
        readonly property int framePadding: 5
        readonly property real preferredHeight: control.count * control.optionHeight + 2 * framePadding
        readonly property Item viewport: Overlay.overlay
        property point trigger: Qt.point(0, 0)
        property bool closing: false
        readonly property int openDuration: control.motionEnabled ? 175 : 0
        readonly property int closeDuration: control.motionEnabled ? 155 : 0
        readonly property real roomBelow: Math.max(0, (viewport?.height ?? 0) - edge - trigger.y - control.height - gap)
        readonly property real roomAbove: Math.max(0, trigger.y - edge - gap)
        readonly property bool opensUp: roomBelow < preferredHeight && roomAbove > roomBelow

        function updateAnchor() {
            if (viewport)
                trigger = control.mapToItem(viewport, 0, 0)
        }

        onAboutToShow: {
            closing = false
            updateAnchor()
        }
        onAboutToHide: closing = true
        onClosed: closing = false

        // Keep the popup's frame in place. Only the painted surface slides.
        popupType: Popup.Item
        padding: 0
        readonly property bool alignRight: control.mirrored !== (control.menuWidth > control.width)
        x: Math.max(edge, Math.min(trigger.x + (alignRight ? control.width - width : 0),
                                  (viewport?.width ?? width) - edge - width)) - trigger.x
        y: opensUp ? -height - gap : control.height + gap
        width: Math.max(0, Math.min(control.menuWidth, (viewport?.width ?? control.width) - 2 * edge))
        height: Math.min(preferredHeight, opensUp ? roomAbove : roomBelow)
        background: null

        enter: Transition {
            NumberAnimation {
                target: surface
                property: "offset"
                to: 0
                duration: menu.openDuration
                easing.type: Easing.OutCubic
            }
        }
        exit: Transition {
            NumberAnimation {
                target: surface
                property: "offset"
                to: 1
                duration: menu.closeDuration
                easing.type: Easing.InCubic
            }
        }

        contentItem: Rectangle {
            id: surface
            property real offset: 1
            opacity: 1 - offset
            scale: 1 - 0.02 * offset
            transformOrigin: menu.opensUp ? Item.Bottom : Item.Top
            radius: Math.min(8, theme.radius)
            color: control.Material.dialogColor
            border.color: "#2a2a33"
            transform: Translate { y: surface.offset * (menu.opensUp ? menu.gap : -menu.gap) }

            ListView {
                clip: true
                anchors.fill: parent
                anchors.margins: menu.framePadding
                model: control.delegateModel
                currentIndex: control.highlightedIndex
                highlightMoveDuration: 0
                keyNavigationEnabled: false
                ScrollBar.vertical: ScrollBar {}
            }
        }

        Connections {
            target: menu.viewport
            function onWidthChanged() { if (menu.visible) menu.updateAnchor() }
            function onHeightChanged() { if (menu.visible) menu.updateAnchor() }
        }
    }
}
