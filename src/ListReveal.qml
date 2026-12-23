import QtQuick

QtObject {
    id: reveal
    required property Flickable view
    property Item item: null
    property real topInset: 0
    property bool continuous: false
    readonly property bool running: scroll.running || follow.running
    readonly property bool motionEnabled: backend.animationsEnabled
        && (Application.styleHints.accessibility?.motionPreference ?? 0) !== (Qt.MotionPreference?.ReducedMotion ?? 1)

    function showItem() {
        if (!item || !view.visible || view.height <= 0)
            return
        const top = item.mapToItem(view.contentItem, 0, 0).y
        const inset = Math.min(topInset, Math.max(0, view.height - item.height))
        const bottom = top + Math.min(item.height, view.height)
        const position = view.contentY
        const margin = Math.min(6, Math.max(0, (view.height - inset - item.height) / 2))
        const destination = Math.max(view.originY, Math.min(
            view.originY + Math.max(0, view.contentHeight - view.height),
            top < position + inset + margin ? top - inset - margin
                : bottom > position + view.height - margin ? bottom + margin - view.height : position))

        if (!continuous && scroll.running && Math.abs(scroll.to - destination) < 0.5)
            return
        scroll.stop()
        if (Math.abs(destination - position) < 0.5) {
            follow.stop()
            return
        }
        if (view.flicking)
            view.cancelFlick()
        if (!motionEnabled) {
            view.contentY = destination
            return
        }
        if (continuous) {
            follow.destination = destination
            if (!follow.running)
                follow.start()
            return
        }
        follow.stop()
        const longMove = Math.abs(destination - position) > view.height / 2
        scroll.from = position
        scroll.to = destination
        scroll.duration = longMove ? 240 : 155
        scroll.easing.type = longMove ? Easing.InOutCubic : Easing.OutCubic
        scroll.start()
    }

    function cancel() {
        scroll.stop()
        follow.stop()
    }

    onMotionEnabledChanged: if (!motionEnabled && running) {
        const destination = follow.running ? follow.destination : scroll.to
        cancel()
        view.contentY = destination
    }

    // Keep advancing towards the latest row instead of restarting an easing
    // curve on every repeat. Use elapsed seconds so the pace follows the display.
    property FrameAnimation follow: FrameAnimation {
        property real destination
        onTriggered: {
            const delta = destination - reveal.view.contentY
            if (Math.abs(delta) < 0.5) {
                stop()
                reveal.view.contentY = destination
            } else {
                reveal.view.contentY += delta * (1 - Math.exp(-frameTime / 0.025))
            }
        }
    }

    property NumberAnimation scroll: NumberAnimation {
        target: reveal.view
        property: "contentY"
    }

    property Connections viewChanges: Connections {
        target: reveal.view
        function onMovementStarted() { reveal.cancel() }
        function onVisibleChanged() { if (!reveal.view.visible) reveal.cancel() }
    }
}
