import QtQuick

// A procedural dusk landscape. The road is a second layer so the sky and
// mountains are not rasterized every frame.
Item {
    id: scene
    property real steering: win.f.value || 0
    property real power: (win.f.levels || [])[1] || 0
    property bool moving: !win.p.theme.reduced && win.visible && !win.f.paused && visible
    property real phase: 0
    clip: true
    Canvas {
        z: 5
        anchors.fill: parent
        property color base: win.base
        onBaseChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            c.fillStyle = base;
            for (var j = 0; j < 4; j++) {
                c.save();
                c.translate(j % 2 ? width : 0, j > 1 ? height : 0);
                c.scale(j % 2 ? -1 : 1, j > 1 ? -1 : 1);
                c.beginPath();
                c.moveTo(0, 0);
                c.lineTo(19, 0);
                c.arc(19, 19, 19, -Math.PI / 2, -Math.PI, true);
                c.closePath();
                c.fill();
                c.restore();
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: "#0b1426"
    }
    Canvas {
        id: sky
        property var styleSet: win.styleSet
        onStyleSetChanged: requestPaint()
        width: parent.width * 1.11
        height: parent.height
        x: -(width - parent.width) * .5 - scene.steering * parent.width * .048
        Behavior on x {
            NumberAnimation {
                duration: win.motion(175)
                easing.type: Easing.OutCubic
            }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"), w = width, h = height;
            if (w < 1 || h < 1)
                return;
            c.reset();
            var y = h * .62;
            var g = c.createLinearGradient(0, 0, 0, y);
            var colors = styleSet.sky;
            g.addColorStop(0, colors[0]);
            g.addColorStop(.38, colors[1]);
            g.addColorStop(.73, colors[2]);
            g.addColorStop(.94, colors[3]);
            g.addColorStop(1, colors[4]);
            c.fillStyle = g;
            c.fillRect(0, 0, w, h);
            var seed = 3571;
            function random() {
                seed = (seed * 16807) % 2147483647;
                return seed / 2147483647;
            }
            for (var i = 0; i < 160; i++) {
                c.fillStyle = "rgba(220,244,255," + (.1 + random() * .5) + ")";
                c.fillRect(random() * w, random() * y * .74, random() * 1.6 + .4, 1);
            }
            var px = w * .747, py = h * .414, r = Math.min(w * .045, h * .088);
            var sun = c.createRadialGradient(px, py, 0, px, py, r * 3.7);
            sun.addColorStop(0, "#ffd4aa");
            sun.addColorStop(.22, "#ffb187");
            sun.addColorStop(.45, "rgba(251,144,107,.24)");
            sun.addColorStop(1, "rgba(255,136,103,0)");
            c.fillStyle = sun;
            c.fillRect(px - 4 * r, py - 4 * r, r * 8, r * 8);
            c.fillStyle = styleSet.sun;
            c.beginPath();
            c.arc(px, py, r, 0, Math.PI * 2);
            c.fill();
            for (i = 0; i < 24; i++) {
                var xx = w * random(), yy = y * (.48 + random() * .49);
                c.fillStyle = "rgba(255,202,179,.13)";
                c.fillRect(xx, yy, random() * w * .18, random() * 1.9 + .3);
            }
            function ridge(col, base, variance, n, edge) {
                c.beginPath();
                c.moveTo(0, h);
                for (var j = 0; j <= n; j++) {
                    var k = j / n;
                    var d = Math.sin(k * 23 + base * 17) * .34 + Math.cos(k * 56 + base * 51) * .15 + random() * .23;
                    c.lineTo(w * k, h * (base - d * variance - edge * Math.pow(Math.abs(k - .50) * 2, 1.6)));
                }
                c.lineTo(w, h);
                c.fillStyle = col;
                c.fill();
            }
            ridge(styleSet.ridge[0], .526, .105, 185, .175);
            ridge(styleSet.ridge[1], .558, .115, 115, .155);
            ridge(styleSet.ridge[2], .585, .057, 148, .092);
            ridge(styleSet.ridge[3], .596, .037, 200, .048);
            for (i = 0; i < 250; i++) {
                xx = random() * w;
                yy = y - random() * h * .049;
                c.fillStyle = i % 4 ? "#7b99c8" : "#f4ad82";
                c.fillRect(xx, yy, random() * 2.7, .8);
            }
            var ground = c.createLinearGradient(0, y, 0, h);
            ground.addColorStop(0, "#263651");
            ground.addColorStop(1, "#080f1e");
            c.fillStyle = ground;
            c.fillRect(0, y, w, h - y);
            for (var side of [-1, 1]) {
                for (i = 0; i < 18; i++) {
                    var z = (i + 1) / 18, z2 = z * z;
                    var baseX = w * (.5 + side * (.11 + .52 * z2)), baseY = y + h * .14 * z2;
                    var post = 2 + h * .145 * z2;
                    c.fillStyle = "#091428";
                    c.fillRect(baseX, baseY - post, 1 + z * 2, post);
                    c.fillStyle = "#f3b98d";
                    c.fillRect(baseX - (side === 1 ? post * .25 : 0), baseY - post, post * .25, Math.max(1, post * .04));
                }
                c.beginPath();
                c.moveTo(w * .5, y);
                c.lineTo(w * (.5 + side * .5), h * .691);
                c.lineTo(w * (.5 + side * .5), h * .77);
                c.closePath();
                c.fillStyle = "#0e182d";
                c.fill();
                c.strokeStyle = "#7698d4";
                c.lineWidth = 1;
                c.beginPath();
                c.moveTo(w * .5, y);
                c.lineTo(w * (.5 + side * .5), h * .691);
                c.stroke();
            }
        }
    }
    Canvas {
        id: road
        anchors.fill: parent
        property color stripe: win.accent
        onStripeChanged: requestPaint()
        property real shift: scene.steering
        onShiftChanged: requestPaint()
        Timer {
            running: scene.moving && (scene.power > .01 || win.demo || !!win.f.replay)
            repeat: true
            interval: 32
            onTriggered: {
                scene.phase = (scene.phase + .009 + scene.power * .041) % 1;
                road.requestPaint();
            }
        }
        onPaint: {
            var c = getContext("2d"), w = width, h = height;
            if (!w || !h)
                return;
            c.reset();
            function x(k, z) {
                return w * (.5 + shift * .115 * (1 - z) + k * (.035 + .97 * z));
            }
            function y(z) {
                return h * (.619 + .381 * z);
            }
            function band(a, b, c1, d, tone) {
                c.fillStyle = tone;
                c.beginPath();
                c.moveTo(x(a, c1), y(c1));
                c.lineTo(x(b, c1), y(c1));
                c.lineTo(x(b, d), y(d));
                c.lineTo(x(a, d), y(d));
                c.closePath();
                c.fill();
            }
            var grad = c.createLinearGradient(0, h * .62, 0, h);
            grad.addColorStop(0, "#435578");
            grad.addColorStop(.2, "#263654");
            grad.addColorStop(1, "#0b1429");
            band(-1, 1, 0, 1, grad);
            for (var side of [-1, 1]) {
                band(.97 * side, 1 * side, 0, 1, "#607996");
                band(.88 * side, .89 * side, 0, 1, "#51719a");
                band(1.02 * side, 1.11 * side, 0, 1, "#233553");
                for (var j = 0; j < 14; j++) {
                    var a = (j + scene.phase) / 14, b = Math.min(1, a + .033);
                    band(.45 * side, .47 * side, a * a, b * b, "#8facd1");
                    band(1.02 * side, 1.11 * side, a * a, b * b, "#e47978");
                    band(1.23 * side, 1.25 * side, a * a, b * b, stripe);
                }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#ad071021"
            }
            GradientStop {
                position: .28
                color: "#00070d1c"
            }
            GradientStop {
                position: .68
                color: "#00070d1c"
            }
            GradientStop {
                position: 1
                color: "#ee07101f"
            }
        }
    }
}
