import QtQuick

// Same 100 × 100 coordinates as pkgbuild/lexicon.svg.
Canvas {
    id: cat
    required property color accent
    required property color ink
    required property bool motionEnabled
    property real earShift: 0

    onAccentChanged: requestPaint()
    onInkChanged: requestPaint()
    onEarShiftChanged: requestPaint()
    onVisibleChanged: {
        if (visible)
            requestPaint()
        else
            wiggle.stop()
    }
    onMotionEnabledChanged: if (!motionEnabled) wiggle.stop()

    TapHandler {
        enabled: cat.motionEnabled
        onTapped: if (!wiggle.running) wiggle.start()
    }

    SequentialAnimation on earShift {
        id: wiggle
        running: false
        loops: 2
        NumberAnimation { to: -0.14; duration: 110; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.11; duration: 205; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 110; easing.type: Easing.InOutSine }
        onStopped: cat.earShift = 0
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.scale(width / 100, height / 100)
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        const outline = "#634632"
        const fur = "#F4C38A"
        const pink = "#E99B89"

        function draw(path, fill, stroke = outline, thickness = 2.7) {
            ctx.path = path
            if (fill) {
                ctx.fillStyle = fill
                ctx.fill()
            }
            if (stroke) {
                ctx.strokeStyle = stroke
                ctx.lineWidth = thickness
                ctx.stroke()
            }
        }

        // Shift the tips and inner ears together, keeping the face fixed.
        const d = 20 * earShift
        draw(`M24 49 Q17 37 ${23+d} 17 Q${24+d} 14 ${27+d} 17 L39 28 Q50 24 61 28
              L${73-d} 17 Q${76-d} 14 ${77-d} 18 Q83 37 76 49 Q70 65 50 65 Q30 65 24 49Z`, fur)
        draw(`M${27+d} 23L28 34L35 29Z M${73-d} 23L72 34L65 29Z`, pink, null)
        draw("M33 43 Q37 48 41 43 M59 43 Q63 48 67 43", null)
        draw("M47 49 L50 52 L53 49Z", pink, outline, 1.5)
        draw("M50 52 Q47 56 44 54 M50 52 Q53 56 56 54", null, outline, 1.6)
        ctx.globalAlpha = 0.8
        draw("M26 51a4 2 0 1 0 8 0a4 2 0 1 0 -8 0 M66 51a4 2 0 1 0 8 0a4 2 0 1 0 -8 0", pink, null)
        ctx.globalAlpha = 1
        draw("M50 65 Q35 53 13 56 L17 82 Q36 80 50 91 Q64 80 83 82 L87 56 Q65 53 50 65Z", accent)
        draw("M50 65V91", null)
        draw("M22 65Q33 65 42 72 M24 73Q34 73 42 79 M58 72Q66 65 78 65 M58 79Q66 73 76 73",
             null, ink, 2)
        draw("M12 69a6 8 0 1 0 12 0a6 8 0 1 0 -12 0Z M76 69a6 8 0 1 0 12 0a6 8 0 1 0 -12 0Z", fur)
    }
}
