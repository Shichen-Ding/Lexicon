import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: gate
    spacing: 22
    property bool previewLocked: false
    property bool motionEnabled: false
    property real detailsOpacity: 1
    onMotionEnabledChanged: if (!motionEnabled && releaseLock.running) releaseLock.complete()
    onVisibleChanged: if (!visible && releaseLock.running) releaseLock.complete()
    readonly property bool earned: !previewLocked && backend.calendarUnlocked
    readonly property color muted: Window.window.textSecondary
    readonly property int goal: backend.calendarDailyGoal
    readonly property int days: backend.calendarDayGoal
    property date today: new Date()
    readonly property var counts: visible && !earned && !previewLocked ? backend.activityCounts : ({})
    readonly property int recorded: count(0)
    readonly property int completed: {
        if (earned) return days
        let total = recorded >= goal ? 1 : 0
        for (let i = 1; i < days && count(i) >= goal; ++i)
            ++total
        return total
    }

    function count(offset) {
        if (previewLocked) return offset === 0 ? 6 : offset === 1 ? goal : 0
        const date = new Date(today)
        date.setDate(date.getDate() - offset)
        return counts[Qt.formatDate(date, "yyyy-MM-dd")] ?? 0
    }

    Timer {
        running: gate.visible && !gate.earned && !gate.previewLocked
        interval: 60000
        repeat: true
        triggeredOnStart: true
        onTriggered: gate.today = new Date()
    }

    Item {
        id: suspension
        anchors.horizontalCenter: parent.horizontalCenter
        width: 76
        height: width
        transformOrigin: Item.Top
        property real progress: 0
        // Start at zero velocity and join the pendulum at normal speed by the first peak.
        readonly property real swing: {
            const t = Math.min(1, progress * 12)
            const phase = progress * t * (2 - t)
            return 9 * (1 - progress) ** 2 * Math.sin(6 * Math.PI * phase)
        }
        rotation: gate.motionEnabled ? swing : 0

        SequentialAnimation {
            running: gate.visible && gate.earned && gate.motionEnabled && !releaseLock.running
            paused: running && !gate.Window.window.active
            loops: Animation.Infinite
            NumberAnimation { target: suspension; property: "progress"; from: 0; to: 1; duration: 3720 }
            PauseAnimation { duration: 1100 }
        }

        Item {
            id: padlock
            width: parent.width
            height: width
            readonly property color ink: gate.earned ? theme.accent : Qt.alpha(gate.muted, 0.45)
            ControlsImpl.IconImage {
                source: "qrc:/icons/lock-shackle.svg"
                sourceSize: Qt.size(padlock.width, padlock.height)
                color: padlock.ink
                transform: Rotation {
                    id: hinge
                    // The right leg enters the body at (16.5, 10) in the SVG view box.
                    origin.x: padlock.width * 16.5 / 24
                    origin.y: padlock.height * 10 / 24
                }
            }
            ControlsImpl.IconImage {
                source: "qrc:/icons/lock-body.svg"
                sourceSize: Qt.size(padlock.width, padlock.height)
                color: padlock.ink
            }
        }
    }

    SequentialAnimation {
        id: releaseLock
        ParallelAnimation {
            NumberAnimation { target: gate; property: "detailsOpacity"; to: 0; duration: 150 }
            NumberAnimation { target: hinge; property: "angle"; to: 54; duration: 200; easing.type: Easing.OutBack }
            NumberAnimation { target: padlock; property: "y"; to: -8; duration: 200; easing.type: Easing.OutQuad }
            SequentialAnimation {
                NumberAnimation { target: padlock; property: "rotation"; to: -10; duration: 80; easing.type: Easing.OutQuad }
                NumberAnimation { target: padlock; property: "rotation"; to: 5; duration: 120; easing.type: Easing.InOutSine }
            }
        }
        ParallelAnimation {
            NumberAnimation { target: padlock; property: "y"; to: 190; duration: 380; easing.type: Easing.InQuad }
            NumberAnimation { target: padlock; property: "x"; to: 16; duration: 380 }
            NumberAnimation { target: padlock; property: "rotation"; to: 38; duration: 380 }
            SequentialAnimation {
                PauseAnimation { duration: 200 }
                NumberAnimation { target: padlock; property: "opacity"; to: 0; duration: 180 }
            }
        }
        onFinished: backend.acknowledgeCalendar()
    }

    Label {
        opacity: gate.detailsOpacity
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("Record at least %1 words a day\nfor %2 consecutive days.").arg(gate.goal).arg(gate.days)
        font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
        lineHeight: 1.25
        color: gate.muted
        wrapMode: Text.Wrap
    }

    Row {
        opacity: gate.detailsOpacity
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12
        Accessible.role: Accessible.StaticText
        Accessible.name: qsTr("%1 of %2 consecutive days completed").arg(gate.completed).arg(gate.days)
        Repeater {
            model: gate.days
            delegate: Rectangle {
                required property int index
                readonly property bool checked: index < gate.completed
                width: 40
                height: width
                radius: width / 2
                color: checked ? Qt.alpha(theme.accent, 0.16) : Window.window.surfaceColor
                border.color: checked ? theme.accent : Window.window.lineColor
                ControlsImpl.IconImage {
                    anchors.centerIn: parent
                    visible: parent.checked
                    source: "qrc:/icons/check.svg"
                    sourceSize: Qt.size(18, 18)
                    color: theme.accent
                }
            }
        }
    }

    Button {
        id: unlock
        objectName: gate.previewLocked ? "previewCalendarButton" : "unlockCalendar"
        opacity: gate.detailsOpacity
        enabled: gate.earned && !releaseLock.running
        visible: gate.earned
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, Math.max(190, implicitWidth))
        text: qsTr("Unlock")
        Accessible.name: qsTr("Unlock Activity Calendar")
        font.pixelSize: Typography.scaled(16, backend.fontSizePercent, Window.window)
        Material.foreground: Window.window.surfaceColor
        topInset: 0
        bottomInset: 0
        background: Rectangle {
            implicitHeight: 48
            radius: height / 2
            color: unlock.down ? Qt.darker(theme.accent, 1.12)
                : unlock.hovered ? Qt.lighter(theme.accent, 1.07) : theme.accent
            border.width: unlock.visualFocus ? 2 : 0
            border.color: Window.window.textPrimary
        }
        Keys.onReturnPressed: click()
        onClicked: {
            if (gate.motionEnabled) releaseLock.start()
            else backend.acknowledgeCalendar()
        }
        ClickCursor {}
    }

    ColumnLayout {
        visible: !gate.earned
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, Math.max(190, heading.implicitWidth))
        spacing: 9
        RowLayout {
            id: heading
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: qsTr("Today")
                font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                wrapMode: Text.Wrap
            }
            Label {
                text: gate.recorded + "/" + gate.goal
                color: gate.muted
                font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
            }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 4
            radius: 2
            color: Window.window.lineColor
            Rectangle {
                height: parent.height
                width: parent.width * Math.min(1, gate.recorded / gate.goal)
                radius: parent.radius
                color: theme.accent
            }
        }
    }
}
