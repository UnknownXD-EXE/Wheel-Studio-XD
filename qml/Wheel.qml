import QtQuick

// The wheel face is cached. Only its transform moves on incoming frames.
Item {
    id: wheel
    property real degrees: 0
    property color accent: win.accent
    onAccentChanged: face.requestPaint()
    Canvas {
        id: face
        width: 660
        scale: Math.min(parent.width, parent.height) / width
        height: width
        anchors.centerIn: parent
        smooth: true
        antialiasing: true
        rotation: wheel.degrees
        Behavior on rotation {
            NumberAnimation {
                duration: win.motion(48)
                easing.type: Easing.OutQuad
            }
        }
        onPaint: {
            var c = getContext("2d");
            c.reset();
            c.scale(2.2, 2.2);
            c.translate(150, 150);
            var pi = Math.PI, accent = wheel.accent;
            function metal(x, y, a, b, colors) {
                var g = c.createLinearGradient(x, y, a, b);
                for (var j = 0; j < colors.length; j++)
                    g.addColorStop(j / (colors.length - 1), colors[j]);
                return g;
            }
            function finish(fill, stroke, w) {
                if (fill) {
                    c.fillStyle = fill;
                    c.fill();
                }
                if (stroke) {
                    c.lineWidth = w || 1;
                    c.strokeStyle = stroke;
                    c.stroke();
                }
            }
            function disc(x, y, r, fill, edge, w) {
                c.beginPath();
                c.arc(x, y, r, 0, pi * 2);
                finish(fill, edge, w);
            }
            function rect(x, y, w, h, r, fill, edge) {
                c.beginPath();
                c.roundedRect(x, y, w, h, r, r);
                finish(fill, edge);
            }
            function arc(r, a, b, col, w) {
                c.beginPath();
                c.arc(0, 0, r, a * pi / 180, b * pi / 180);
                finish(null, col, w);
            }
            function bolt(x, y, r) {
                disc(x, y, r + 1, "#06070a");
                disc(x, y, r, metal(x, y - r, x, y + r, ["#f1f5fc", "#525a68", "#878e9a"]));
                disc(x, y, r * .54, "#16191e");
            }
            var dark = metal(0, -125, 0, 124, ["#565c66", "#1c2027", "#080a0e", "#292e36"]);
            for (var side of [-1, 1]) {
                c.save();
                c.scale(side, 1);
                rect(73, -85, 26, 117, 10, "#08090b");
                rect(74, -87, 24, 115, 9, dark, "#707682");
                rect(79, -75, 14, 89, 5, "#17191f");
                rect(82, -60, 8, 2, 1, "#d8dfeb");
                if (side === 1)
                    rect(85, -63, 2, 8, 1, "#d8dfeb");
                c.restore();
            }
            // Raised rim with a stitched inner seam, thumb grips and center stripe.
            disc(0, 3, 129, null, "#060709", 36);
            disc(0, 0, 129, null, metal(-40, -146, 30, 146, ["#939aa6", "#2a2e36", "#16191e", "#50555d"]), 35);
            disc(0, 0, 129, null, dark, 32);
            disc(0, 0, 128, null, metal(0, -140, 0, 130, ["#33363b", "#14161c", "#141518", "#24262d"]), 25);
            disc(0, 0, 114, null, "#090b0f", 3);
            for (var k = 0; k < 360; k += 3)
                arc(115.5, k, k + 1.8, "#71747a", .95);
            for (var a of [-36, 144]) {
                arc(129, a, a + 72, "#090b0f", 36);
                arc(129, a + 1, a + 71, dark, 35);
                arc(129, a + 1, a + 71, "#1b1e23", 27);
                for (k = 0; k < 6; k++) {
                    var r = 118 + k * 4.4;
                    for (var m = 0; m < 30; m++) {
                        var rad = (a + 2 + m * 2.29 + k % 2) * pi / 180;
                        disc(Math.cos(rad) * r, Math.sin(rad) * r, 1, "#080a0c");
                    }
                }
            }
            arc(129, 264, 276, "#06080b", 36);
            arc(129, 265, 275, accent, 35);
            arc(144, 265, 275, "#ffffff80", 2);
            // Milled face plate and cut-outs.
            function plate() {
                c.beginPath();
                c.moveTo(-103, -29);
                c.bezierCurveTo(-80, -33, -45, -21, -32, -32);
                c.quadraticCurveTo(0, -61, 32, -32);
                c.bezierCurveTo(45, -21, 80, -33, 103, -29);
                c.quadraticCurveTo(123, -25, 114, 17);
                c.bezierCurveTo(111, 33, 75, 24, 48, 43);
                c.bezierCurveTo(28, 58, 30, 109, 19, 115);
                c.quadraticCurveTo(0, 121, -19, 115);
                c.bezierCurveTo(-30, 109, -28, 58, -48, 43);
                c.bezierCurveTo(-75, 24, -111, 33, -114, 17);
                c.quadraticCurveTo(-123, -25, -103, -29);
                c.closePath();
            }
            c.save();
            c.translate(0, 4);
            plate();
            finish("#07080b", "#080a0e", 4);
            c.restore();
            plate();
            finish(metal(-18, -32, 12, 120, ["#5a616d", "#232832", "#414650", "#14171c", "#353942"]), "#838b98", 1.2);
            c.beginPath();
            c.moveTo(-13, 59);
            c.bezierCurveTo(-13, 48, 13, 48, 13, 59);
            c.lineTo(7, 99);
            c.bezierCurveTo(6, 105, -6, 105, -7, 99);
            c.closePath();
            finish("#090b10", "#616773", 1.4);
            for (side of [-1, 1]) {
                c.save();
                c.scale(side, 1);
                rect(45, -20, 62, 40, 13, "#0a0c10", "#737985");
                rect(47, -18, 58, 36, 12, "#1a1e25");
                for (var i = 0; i < 2; i++) {
                    var x = 62 + i * 27;
                    disc(x, 1, 11, "#07090c", "#464b53");
                    var col = i === 1 ? accent : (side === 1 ? "#58c5fe" : "#f4c65d");
                    disc(x, 0, 8.2, col);
                    disc(x, -1, 6, "#21252a");
                    rect(x - 3, -2, 6, 1.5, .5, "#e2e7ef");
                    if (i === 1)
                        rect(x - .75, -4, 1.5, 6, .5, "#e2e7ef");
                }
                bolt(101, 23, 2.7);
                bolt(16, 105, 2.7);
                c.restore();
            }
            disc(0, 1, 46, "#07090e");
            disc(0, 0, 44, metal(0, -43, 0, 43, ["#9299a2", "#282c32", "#575e68"]));
            disc(0, 0, 42, "#1b2027", "#0d1015", 2);
            for (i = 0; i < 6; i++)
                bolt(36 * Math.sin(i * pi / 3), 36 * Math.cos(i * pi / 3), 3.2);
            disc(0, 0, 29, "#050608", "#555d68", 1.5);
            disc(0, 0, 25, dark, "#12141a", 1.4);
            for (i = -1; i <= 1; i++) {
                x = i * 9;
                c.beginPath();
                c.moveTo(x, -9);
                c.lineTo(x + 6, -9);
                c.lineTo(x, 9);
                c.lineTo(x - 6, 9);
                c.closePath();
                finish(i === -1 ? "#f6f7fa" : accent);
            }
        }
    }
}
