import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: g
    property string name
    property color tint: win.muted
    implicitWidth: 20
    implicitHeight: 20
    onNameChanged: art.requestPaint()
    onTintChanged: art.requestPaint()
    Canvas {
        id: art
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            var c = getContext("2d");
            c.reset();
            c.scale(width / 24, height / 24);
            c.strokeStyle = g.tint;
            c.fillStyle = g.tint;
            c.lineWidth = 1.75;
            c.lineCap = "round";
            c.lineJoin = "round";
            function path(points) {
                c.beginPath();
                c.moveTo(points[0], points[1]);
                for (var i = 2; i < points.length; i += 2)
                    c.lineTo(points[i], points[i + 1]);
                c.stroke();
            }
            function circle(x, y, r, fill) {
                c.beginPath();
                c.arc(x, y, r, 0, 2 * Math.PI);
                if (fill)
                    c.fill();
                else
                    c.stroke();
            }
            function box(x, y, w, h, r) {
                c.beginPath();
                c.roundedRect(x, y, w, h, r || 1.3, r || 1.3);
                c.stroke();
            }
            switch (g.name) {
            case "home":
                box(3, 3, 7, 9);
                box(14, 3, 7, 5);
                box(3, 16, 7, 5);
                box(14, 12, 7, 9);
                break;
            case "pin":
                box(5, 5, 14, 14, 3);
                box(9, 9, 6, 6);
                for (var j = 8; j < 18; j += 4) {
                    path([j, 2, j, 5]);
                    path([j, 19, j, 22]);
                    path([2, j, 5, j]);
                    path([19, j, 22, j]);
                }
                break;
            case "wheel":
                circle(12, 12, 9);
                circle(12, 12, 2);
                path([3, 11, 10, 12]);
                path([14, 12, 21, 11]);
                path([12, 14, 12, 21]);
                break;
            case "pedals":
                box(3, 7, 7, 12, 2);
                box(14, 3, 7, 16, 2);
                path([6.5, 10, 6.5, 15]);
                path([17.5, 6, 17.5, 15]);
                break;
            case "profile":
                path([2, 8, 2, 5, 9, 5, 11, 8, 22, 8, 21, 19, 3, 19, 2, 8, 8, 8]);
                break;
            case "paint":
                path([5, 18, 9, 18, 21, 6, 18, 3, 6, 15, 5, 18, 3, 21, 9, 20]);
                path([15, 6, 18, 9]);
                break;
            case "pulse":
                path([2, 12, 7, 12, 10, 4, 14, 20, 17, 12, 22, 12]);
                break;
            case "settings":
                for (var y = 5; y < 21; y += 7) {
                    var x = y === 12 ? 15 : 8;
                    path([3, y, x - 2.4, y]);
                    circle(x, y, 2.4);
                    path([x + 2.4, y, 21, y]);
                }
                break;
            case "help":
                circle(12, 12, 9);
                c.beginPath();
                c.arc(12, 9, 2.6, Math.PI * 1.15, Math.PI * 2.45);
                c.lineTo(12, 13);
                c.stroke();
                circle(12, 16.3, .95, true);
                break;
            case "save":
                path([4, 3, 16, 3, 21, 8, 21, 21, 4, 21, 4, 3]);
                box(8, 13, 9, 8);
                path([8, 3, 8, 8, 15, 8, 15, 3]);
                break;
            case "check":
                path([4, 12, 10, 18, 20, 6]);
                break;
            case "pause":
                c.lineWidth = 3.5;
                path([8, 5, 8, 19]);
                path([16, 5, 16, 19]);
                break;
            case "play":
                path([6, 4, 20, 12, 6, 20, 6, 4]);
                break;
            case "stop":
                box(4, 4, 16, 16, 4);
                c.fillRect(9, 9, 6, 6);
                break;
            case "center":
                circle(12, 12, 7);
                circle(12, 12, 2, true);
                path([12, 2, 12, 6]);
                path([12, 18, 12, 22]);
                path([2, 12, 6, 12]);
                path([18, 12, 22, 12]);
                break;
            case "hud":
                box(3, 4, 18, 13, 2);
                path([12, 17, 12, 21]);
                path([8, 21, 16, 21]);
                break;
            case "usb":
                path([8, 3, 8, 8, 16, 8, 16, 3]);
                path([5, 8, 5, 12, 9, 16, 15, 16, 19, 12, 19, 8, 5, 8]);
                path([12, 16, 12, 22]);
                break;
            case "close":
                path([6, 6, 18, 18]);
                path([18, 6, 6, 18]);
                break;
            case "arrow":
                path([4, 12, 20, 12]);
                path([14, 6, 20, 12, 14, 18]);
                break;
            case "down":
                path([6, 9, 12, 15, 18, 9]);
                break;
            case "back":
                path([20, 12, 4, 12]);
                path([11, 5, 4, 12, 11, 19]);
                break;
            case "next":
                path([9, 6, 15, 12, 9, 18]);
                break;
            case "plus":
                path([5, 12, 19, 12]);
                path([12, 5, 12, 19]);
                break;
            case "reset":
                path([3, 4, 3, 10, 9, 10]);
                c.beginPath();
                c.arc(12, 12, 8, 3.45, 8.8);
                c.stroke();
                break;
            case "key":
                box(2, 5, 20, 14, 2);
                path([8, 15, 16, 15]);
                for (j = 6; j < 20; j += 4) {
                    circle(j, 9, .8, true);
                    circle(j, 12, .8, true);
                }
                break;
            case "undo":
                path([9, 4, 3, 10, 9, 16]);
                c.beginPath();
                c.moveTo(3, 10);
                c.lineTo(14, 10);
                c.quadraticCurveTo(21, 10, 21, 19);
                c.stroke();
                break;
            case "redo":
                path([15, 4, 21, 10, 15, 16]);
                c.beginPath();
                c.moveTo(21, 10);
                c.lineTo(10, 10);
                c.quadraticCurveTo(3, 10, 3, 19);
                c.stroke();
                break;
            case "record":
                circle(12, 12, 9);
                circle(12, 12, 4, true);
                break;
            case "gamepad":
                box(2, 6, 20, 12, 5);
                path([5, 12, 10, 12]);
                path([7.5, 9.5, 7.5, 14.5]);
                circle(15, 13, 1, true);
                circle(18, 10, 1, true);
                break;
            case "logo":
                for (j = 0; j < 3; j++) {
                    var q = 1 + j * 6;
                    c.beginPath();
                    c.moveTo(q + 5, 5);
                    c.lineTo(q + 10, 5);
                    c.lineTo(q + 5, 19);
                    c.lineTo(q, 19);
                    c.closePath();
                    c.fill();
                }
                break;
            default:
                circle(12, 12, 3, true);
            }
        }
    }
}
