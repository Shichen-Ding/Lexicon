import QtQuick
import QtQuick.Controls

ToolButton {
    id: action
    required property string glyph
    property bool tooltipOnFocus: true
    property color ink: "#b8b8c4"

    display: AbstractButton.IconOnly
    implicitWidth: 36
    implicitHeight: 36
    padding: 8
    hoverEnabled: true
    icon.source: "qrc:/icons/" + glyph + ".svg"
    icon.width: 18
    icon.height: 18
    icon.color: !enabled ? Qt.alpha(ink, 0.4) : visualFocus || hovered ? theme.accent : ink
    Accessible.name: text
    ClickCursor {}
    HoverTip {
        text: action.text
        visible: action.hovered || (action.tooltipOnFocus && action.visualFocus)
    }
}
