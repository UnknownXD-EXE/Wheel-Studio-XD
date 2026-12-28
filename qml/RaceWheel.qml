import QtQuick

// The rim and brushed spokes are rasterized once at double resolution.
// Only the rotation and live shift lights change with telemetry.
Item {
    id: rig
    property real degrees: win.f.angle || 0
    property color trim: win.accent
    property real throttle: (win.f.levels || [])[1] || 0
    property real reveal: 0
    Component.onCompleted: reveal = 1
    Behavior on reveal {
        NumberAnimation {
            duration: win.motion(520)
            easing.type: Easing.OutCubic
        }
    }
    Item {
        id: body
        anchors.centerIn: parent
        width: 620
        height: 620
        scale: Math.min(rig.width, rig.height) / width * (.9 + rig.reveal * .1)
        rotation: rig.degrees
        opacity: rig.reveal
        Behavior on rotation {
            NumberAnimation {
                duration: win.motion(48)
                easing.type: Easing.OutQuad
            }
        }
        Canvas {
            width: 1240
            height: 1240
            anchors.centerIn: parent
            scale: .5
            smooth: true
            antialiasing: true
            property color tone: rig.trim
            onToneChanged: requestPaint()
            onPaint: {
                var c = getContext("2d");
                c.reset();
                c.scale(2, 2);
                c.translate(310, 310);
                var pi = Math.PI;
                function gradient(x, y, a, b, colors) {
                    var g = c.createLinearGradient(x, y, a, b);
                    for (var i = 0; i < colors.length; i++)
                        g.addColorStop(i / (colors.length - 1), colors[i]);
                    return g;
                }
                function finish(fill, line, size) {
                    if (fill) {
                        c.fillStyle = fill;
                        c.fill();
                    }
                    if (line) {
                        c.strokeStyle = line;
                        c.lineWidth = size || 1;
                        c.stroke();
                    }
                }
                function disc(x, y, r, col, edge, size) {
                    c.beginPath();
                    c.arc(x, y, r, 0, 2 * pi);
                    finish(col, edge, size);
                }
                function bolt(x, y) {
                    disc(x, y, 10, "#090c10", "#536172", 1.5);
                    disc(x, y, 7, gradient(x, y - 7, x, y + 7, ["#e3eaf3", "#505e72", "#b6c5d5"]));
                    c.beginPath();
                    for (var j = 0; j < 6; j++)
                        c.lineTo(x + Math.cos(j * pi / 3) * 4.5, y + Math.sin(j * pi / 3) * 4.5);
                    c.closePath();
                    finish("#0c1118");
                }
                function line(x1, y1, x2, y2, tint, weight) {
                    c.beginPath();
                    c.moveTo(x1, y1);
                    c.lineTo(x2, y2);
                    finish(null, tint, weight);
                }
                function arc(r, a, b, col, weight) {
                    c.beginPath();
                    c.arc(0, 0, r, a, b);
                    finish(null, col, weight);
                }
                function spoke() {
                    c.beginPath();
                    c.moveTo(56, -69);
                    c.quadraticCurveTo(90, -40, 185, -57);
                    c.lineTo(271, -73);
                    c.lineTo(271, 49);
                    c.lineTo(182, 30);
                    c.quadraticCurveTo(103, 15, 67, 55);
                    c.closePath();
                }
                var steel = gradient(-200, -98, 200, 99, ["#8492a4", "#f2f6fd", "#808ea2", "#444f61", "#aab9c9", "#535d70"]);
                var brushed = gradient(-50, -100, 64, 113, ["#192433", "#465364", "#263344", "#111925", "#3c485b"]);
                var leather = gradient(0, -286, 0, 280, ["#586374", "#242c37", "#05090f", "#1c2634", "#3c4652"]);
                // Contoured spokes and inset thumb rests.
                for (var j = 0; j < 3; j++) {
                    c.save();
                    if (j === 1)
                        c.scale(-1, 1);
                    if (j === 2) {
                        c.rotate(pi * .5);
                        c.scale(1, .93);
                    }
                    c.save();
                    c.translate(0, 7);
                    spoke();
                    finish("#040609", "#050812", 9);
                    c.restore();
                    spoke();
                    finish(steel, "#222939", 4);
                    c.save();
                    c.scale(1, .91);
                    spoke();
                    finish(brushed, "#050709", 2);
                    c.clip();
                    for (var i = 0; i < 92; i++)
                        line(55, -66 + 1.5 * i, 280, -81 + 1.5 * i, "rgba(255,255,255,.045)", .7);
                    c.restore();
                    c.save();
                    c.translate(126, -21);
                    c.rotate(-.068);
                    c.beginPath();
                    c.roundedRect(0, 0, 84, 24, 12, 12);
                    finish("#04070b", "#738294", 2);
                    line(12, 5, 71, 5, "#18212f", 5);
                    if (j === 2)
                        line(10, 16, 74, 16, tone, 3);
                    c.restore();
                    c.beginPath();
                    c.moveTo(185, -50);
                    c.bezierCurveTo(225, -77, 201, -111, 247, -136);
                    c.lineTo(273, -74);
                    c.lineTo(267, 72);
                    c.bezierCurveTo(236, 75, 229, 41, 197, 29);
                    c.quadraticCurveTo(218, -15, 185, -50);
                    finish(leather, "#0b0f17", 3);
                    c.restore();
                }
                // Raised leather rim with a top stripe, stitched inner seam and perforations.
                c.save();
                c.translate(0, 5);
                disc(0, 0, 267, null, "#030711", 75);
                c.restore();
                disc(0, 0, 268, null, gradient(-110, -310, 94, 310, ["#e7f3fc", "#6f7c93", "#2c3542", "#7d90aa"]), 75);
                var rim = c.createRadialGradient(0, 0, 231, 0, 0, 305);
                var stops = ["#090e14", "#202835", "#0a1018", "#151d2a", "#313d4e", "#1b2330", "#070c13", "#384050"];
                for (i = 0; i < stops.length; i++)
                    rim.addColorStop(i / (stops.length - 1), stops[i]);
                disc(0, 0, 268, null, rim, 71);
                disc(0, 0, 268, null, gradient(54, -307, -52, 277, ["rgba(224,238,255,.18)", "rgba(31,45,65,.12)", "rgba(2,4,10,.34)"]), 70);
                for (var side of [0, 1]) {
                    c.save();
                    c.rotate(pi * side);
                    for (j = 0; j < 10; j++) {
                        var rr = 241 + 6 * j;
                        for (i = 0; i < 60; i++) {
                            var a = -.705 + i * .0237 + (j % 2) * .012;
                            var x = rr * Math.cos(a), y = rr * Math.sin(a);
                            disc(x, y + 1, 1.7, "rgba(235,246,255,.15)");
                            disc(x, y, 1.8, "#080d14");
                        }
                    }
                    for (var sign of [-1, 1]) {
                        var sep = sign * .745;
                        arc(268, sep - .009, sep + .009, "#080e16", 72);
                        arc(268, sep + .009, sep + .016, "#657287", 68);
                    }
                    c.restore();
                }
                disc(0, 0, 243, null, "#090d14", 5);
                for (i = 0; i < 166; i++) {
                    var t = i * pi / 83;
                    arc(243, t, t + .022, tone, 1.9);
                }
                var top = -pi / 2;
                arc(268, top - .069, top + .069, "#070d14", 74);
                arc(268, top - .054, top + .054, tone, 73);
                arc(289, top - .054, top + .054, "rgba(255,255,255,.49)", 6);
                arc(246, top - .054, top + .054, "rgba(2,10,15,.37)", 23);
                // Machined hub and three-stripe badge.
                disc(0, 3, 108, "#05080f", "#17202e", 5);
                disc(0, 0, 105, steel, "#0b0d11", 3);
                disc(0, 0, 99, brushed, "#374457", 2);
                for (i = 0; i < 6; i++)
                    bolt(85 * Math.cos(i * pi / 3 + pi / 6), 85 * Math.sin(i * pi / 3 + pi / 6));
                disc(0, 0, 68, "#040910", "#7d8a9e", 2);
                disc(0, 0, 61, gradient(-20, -65, 30, 56, ["#334251", "#0c141e", "#16212d"]), tone, 2.7);
                for (i = -1; i <= 1; i++) {
                    x = i * 20;
                    c.beginPath();
                    c.moveTo(x, -19);
                    c.lineTo(x + 17, -19);
                    c.lineTo(x + 1, 19);
                    c.lineTo(x - 16, 19);
                    c.closePath();
                    finish(i < 0 ? "#f7fcff" : tone);
                }
            }
        }
        Repeater {
            model: 10
            Rectangle {
                x: 306 + 258 * Math.sin((index - 4.5) * .052)
                y: 306 - 258 * Math.cos((index - 4.5) * .052)
                width: 8
                height: 8
                radius: 4
                color: index < Math.round(rig.throttle * 10) ? (index < 6 ? rig.trim : index < 8 ? "#ffc453" : "#ff4c67") : "#0a131f"
                border.width: 1
                border.color: "#101720"
                Behavior on color {
                    ColorAnimation {
                        duration: win.motion(75)
                    }
                }
            }
        }
    }
}
