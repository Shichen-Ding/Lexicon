import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

Item {
    id: navigator
    required property int position
    required property int total
    required property bool goldOnly
    signal step(int delta)
    signal toggleGold()
    implicitHeight: previous.implicitHeight

    component Arrow: AbstractButton {
        id: arrow
        required property int direction
        implicitWidth: 34
        implicitHeight: 34
        padding: 6
        hoverEnabled: true
        Accessible.name: direction < 0 ? qsTr("Previous word") : qsTr("Next word")
        onClicked: navigator.step(direction)
        ClickCursor {}
        contentItem: ControlsImpl.IconImage {
            source: "qrc:/icons/chevron-right.svg"
            rotation: arrow.direction < 0 ? 180 : 0
            color: !arrow.enabled ? "#585861" : arrow.hovered || arrow.visualFocus ? "#ffffff" : "#b8b8c4"
        }
    }

    Arrow {
        id: previous
        anchors.left: parent.left
        direction: -1
        enabled: navigator.position > 0
    }

    AbstractButton {
        id: counter
        readonly property color ink: navigator.goldOnly ? "#f7d77b" : "#c9c9d2"
        readonly property string hint: navigator.goldOnly ? qsTr("Show all words") : qsTr("Show Gold words only")
        anchors.centerIn: parent
        width: Math.min(implicitWidth, Math.max(0, parent.width - previous.width - next.width - 8))
        implicitWidth: 2 * horizontalPadding + 16 + 7 + Math.ceil(widest.advanceWidth)
        implicitHeight: 34
        horizontalPadding: 8
        hoverEnabled: true
        font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
        font.family: lexiconCountDigitFamily
        text: qsTr("%L1 / %L2").arg(navigator.position + 1).arg(navigator.total)
        Accessible.name: text
        Accessible.description: hint
        onClicked: navigator.toggleGold()
        ClickCursor {}
        HoverTip { visible: counter.hovered; text: counter.hint }

        // Reserve enough digits to keep the hover area stable as the position changes.
        TextMetrics {
            id: widest
            font: counter.font
            text: qsTr("%L1 / %L2").arg(navigator.total).arg(navigator.total)
        }
        background: Rectangle {
            radius: 6
            color: Qt.alpha(counter.ink, counter.down ? 0.14 : counter.hovered ? 0.08 : 0)
            border.color: counter.visualFocus ? counter.ink : "transparent"
        }
        contentItem: Item {
            RowLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width, implicitWidth)
                spacing: 7
                ControlsImpl.IconImage {
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    source: navigator.goldOnly ? "qrc:/icons/trophy.svg" : "qrc:/icons/wordbook.svg"
                    color: counter.ink
                }
                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: counter.text
                    color: counter.ink
                    font: counter.font
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 10
                }
            }
        }
    }

    Arrow {
        id: next
        anchors.right: parent.right
        direction: 1
        enabled: navigator.position >= 0 && navigator.position + 1 < navigator.total
    }
}
