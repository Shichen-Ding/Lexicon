import QtQuick

// Shared 155 × 115 canvas. The head stays in the original icon coordinates.
Canvas {
    id: cat
    required property color accent
    required property color ink
    required property bool motionEnabled
    property real earShift: 0
    signal tickled()

    property var testTime: null
    onTestTimeChanged: if (visible) refreshClock()
    property date localTime: new Date()
    readonly property int hour: localTime.getHours()
    readonly property bool sleeping: hour >= 22 || hour < 7
    readonly property string greeting: sleeping ? qsTr("It's getting late.")
        : hour < 12 ? qsTr("Goood meowning~")
        : hour < 19 ? qsTr("Good afternoon~") : qsTr("Evening~")
    readonly property bool lit: hour >= 19 && hour < 22
    readonly property bool festive: localTime.getMonth() === 11 && localTime.getDate() >= 24

    function refreshClock() {
        if (testTime) {
            boundary.stop()
            localTime = testTime
            return
        }
        const now = new Date()
        localTime = now
        const next = new Date(now.getTime())
        next.setHours(hour < 7 ? 7 : hour < 12 ? 12 : hour < 19 ? 19 : hour < 22 ? 22 : 24, 0, 0, 0)
        boundary.interval = Math.max(1, next.getTime() - now.getTime())
        boundary.restart()
    }

    Timer {
        id: boundary
        onTriggered: cat.refreshClock()
    }
    Component.onCompleted: if (visible) refreshClock()
    Connections {
        target: Qt.application
        function onStateChanged() {
            if (cat.visible && Qt.application.state === Qt.ApplicationActive)
                cat.refreshClock()
        }
    }
    onSleepingChanged: {
        if (sleeping) wiggle.stop()
        requestPaint()
    }
    onLitChanged: requestPaint()
    onFestiveChanged: requestPaint()
    onAccentChanged: requestPaint()
    onInkChanged: requestPaint()
    onEarShiftChanged: requestPaint()
    onVisibleChanged: {
        if (visible) {
            refreshClock()
            requestPaint()
        } else {
            boundary.stop()
            wiggle.stop()
        }
    }
    onMotionEnabledChanged: if (!motionEnabled) wiggle.stop()

    TapHandler {
        onTapped: {
            if (cat.motionEnabled && !wiggle.running) wiggle.start()
            cat.tickled()
        }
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

    // Animate only the three glyphs, leaving the painted scene cached.
    property real drift: 0
    NumberAnimation on drift {
        running: cat.visible && cat.sleeping && cat.motionEnabled
            && cat.Window.window?.visible === true && cat.Window.window.visibility !== Window.Minimized
        from: 0
        to: 1
        duration: 5100
        loops: Animation.Infinite
        onStopped: cat.drift = 0
    }

    Repeater {
        model: cat.sleeping ? 3 : 0
        Text {
            required property int index
            readonly property real phase: (cat.drift + (index + 0.5) / 3) % 1
            text: "z"
            color: cat.accent
            font.bold: true
            font.pixelSize: 16
            transformOrigin: Item.TopLeft
            scale: (8.5 + 9 * phase) / 16 * cat.width / 155
            x: (109 + 30 * phase + 2 * Math.sin(phase * Math.PI * 2)) * cat.width / 155
            y: (47.5 - 27 * phase) * cat.height / 115 - baselineOffset * scale
            opacity: 0.85 * Math.min(1, phase * 6, (1 - phase) * 6)
        }
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.scale(width / 155, height / 115)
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

        function lamp() {
            if (lit) {
                const glow = ctx.createRadialGradient(88, 85, 0, 88, 85, 53)
                glow.addColorStop(0, "rgba(255,213,138,0.22)")
                glow.addColorStop(1, "rgba(255,213,138,0)")
                ctx.save()
                ctx.translate(88, 85)
                ctx.scale(1, 29 / 53)
                ctx.translate(-88, -85)
                draw("M35 85a53 53 0 1 0 106 0a53 53 0 1 0 -106 0Z", glow, null)
                ctx.restore()
            }
            draw("M20 99V31 Q20 10 35 15", null, outline, 5)
            draw("M20 99V31 Q20 10 35 15", null, "#C29C70", 2.4)
            draw("M5 101a15 4.5 0 1 0 30 0a15 4.5 0 1 0 -30 0Z", accent)
            ctx.save()
            ctx.translate(45, 34)
            ctx.rotate(-40 * Math.PI / 180)
            ctx.translate(-45, -34)
            if (lit) {
                const beam = ctx.createLinearGradient(0, 35, 0, 122.5)
                beam.addColorStop(0, "rgba(255,226,165,0.36)")
                beam.addColorStop(0.65, "rgba(255,213,138,0.15)")
                beam.addColorStop(1, "rgba(255,213,138,0)")
                draw("M28 35H62L88 116Q45 129 2 116Z", beam, null)
            }
            draw("M39 15Q45 11 51 15L62 35H28Z", accent)
            draw("M28 35a17 4 0 1 0 34 0a17 4 0 1 0 -34 0Z", lit ? "#FFE2A5" : "#83786A")
            if (festive) {
                draw("M45 25Q35 26 36 19Q43 19 45 25Q46 17 53 19Q53 25 45 25", "#83AA6D", outline, 0.8)
                for (const point of [[43,25], [47,25], [45,28]]) {
                    ctx.beginPath()
                    ctx.arc(point[0], point[1], 2.1, 0, 2 * Math.PI)
                    ctx.fillStyle = "#C54C50"
                    ctx.fill()
                    ctx.stroke()
                }
            }
            ctx.restore()
        }

        function head() {
            // Shift the tips and inner ears together, keeping the face fixed.
            const d = 20 * earShift
            draw(`M24 49 Q17 37 ${23+d} 17 Q${24+d} 14 ${27+d} 17 L39 28 Q50 24 61 28
                  L${73-d} 17 Q${76-d} 14 ${77-d} 18 Q83 37 76 49 Q70 65 50 65 Q30 65 24 49Z`, fur)
            draw(`M${27+d} 23L28 34L35 29Z M${73-d} 23L72 34L65 29Z`, pink, null)
            if (festive) {
                draw("M37 27 Q39 11 49 3 Q55 -1 65 9 L69 17 Q59 11 56 15 L62 27Z", "#C54C50", outline, 1.8)
                draw("M64.5 17a4.5 4.5 0 1 0 9 0a4.5 4.5 0 1 0 -9 0Z", "#FFF0DD", outline, 1.8)
                draw("M38.5 23H60.5a3.5 3.5 0 0 1 0 7H38.5a3.5 3.5 0 0 1 0 -7Z", "#FFF0DD", outline, 1.8)
            }
            draw("M33 43 Q37 48 41 43 M59 43 Q63 48 67 43", null)
            draw("M47 49 L50 52 L53 49Z", pink, outline, 1.5)
            draw("M50 52 Q47 56 44 54 M50 52 Q53 56 56 54", null, outline, 1.6)
            ctx.globalAlpha = 0.8
            draw("M26 51a4 2 0 1 0 8 0a4 2 0 1 0 -8 0 M66 51a4 2 0 1 0 8 0a4 2 0 1 0 -8 0", pink, null)
            ctx.globalAlpha = 1
        }

        function reading() {
            ctx.translate(35, 14)
            head()
            draw("M50 65 Q35 53 13 56 L17 82 Q36 80 50 91 Q64 80 83 82 L87 56 Q65 53 50 65Z", accent)
            draw("M50 65V91", null)
            draw("M22 65Q33 65 42 72 M24 73Q34 73 42 79 M58 72Q66 65 78 65 M58 79Q66 73 76 73",
                 null, ink, 2)
            draw("M12 69a6 8 0 1 0 12 0a6 8 0 1 0 -12 0Z M76 69a6 8 0 1 0 12 0a6 8 0 1 0 -12 0Z", fur)
        }

        function asleep() {
            ctx.translate(35, 13)
            draw("M20 76H94V88H20C12 88 12 76 20 76Z", "#FFF0DD", outline, 1.5)
            draw("M97 72H20C5 72 5 92 20 92H97V87H20C13 87 13 77 20 77H97Z", accent, outline, 2)
            ctx.globalAlpha = 0.55
            draw("M24 80.5H38 M42 81H65 M72 80.5H85 M25 84H33 M49 84H76", null, outline, 0.8)
            ctx.globalAlpha = 1
            ctx.save()
            ctx.translate(5, 15)
            head()
            ctx.restore()
            draw("M25 74a9 5.5 0 1 0 18 0a9 5.5 0 1 0 -18 0Z M67 74a9 5.5 0 1 0 18 0a9 5.5 0 1 0 -18 0Z", fur)
        }

        lamp()
        if (sleeping) asleep()
        else reading()
    }
}
