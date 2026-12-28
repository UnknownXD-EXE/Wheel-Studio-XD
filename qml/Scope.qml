import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: scope
    spacing: 0
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(43, scope.height * .24)
        spacing: 7
        Repeater {
            model: ["Steer", "Throttle", "Brake"]
            Row {
                spacing: 6
                Rectangle {
                    width: 11
                    height: 3
                    radius: 1.5
                    color: [win.accent, win.green, win.red][index]
                    y: 7
                }
                Txt {
                    text: modelData
                    font.pixelSize: 12
                    color: win.muted
                }
            }
        }
        Item {
            Layout.fillWidth: true
        }
        Txt {
            text: Math.round((win.f.value || 0) * 100) + "%"
            color: win.accent
            font.family: "Consolas"
            font.pixelSize: 14
            font.bold: true
        }
    }
    Canvas {
        id: graph
        Layout.fillHeight: true
        Layout.fillWidth: true
        property var history: []
        Timer {
            interval: 33
            repeat: true
            running: win.visible && scope.visible && !win.f.paused
            onTriggered: {
                var h = graph.history, l = win.f.levels || [];
                h.push([win.f.value || 0, l[1] || 0, l[2] || 0]);
                if (h.length > 150)
                    h.shift();
                graph.requestPaint();
            }
        }
        onPaint: {
            var c = getContext("2d"), w = width, h = height - 6;
            c.reset();
            c.translate(0, 3);
            c.strokeStyle = win.line;
            c.lineWidth = 1;
            c.beginPath();
            for (var i = 0; i <= 4; i++) {
                c.moveTo(0, h * i / 4);
                c.lineTo(w, h * i / 4);
            }
            for (i = 0; i <= 10; i++) {
                c.moveTo(w * i / 10, 0);
                c.lineTo(w * i / 10, h);
            }
            c.stroke();
            for (var j = 2; j >= 0; j--) {
                c.beginPath();
                var color = [win.accent, win.green, win.red][j];
                c.strokeStyle = color;
                c.lineWidth = 2;
                c.lineJoin = "round";
                var y = 0;
                for (i = 0; i < history.length; i++) {
                    var x = (150 - history.length + i) * w / 149;
                    y = h * (1 - (j === 0 ? (1 + history[i][j]) / 2 : history[i][j]));
                    if (i)
                        c.lineTo(x, y);
                    else
                        c.moveTo(x, y);
                }
                c.stroke();
                c.beginPath();
                c.arc(w - 3, y, 3, 0, Math.PI * 2);
                c.fillStyle = color;
                c.fill();
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(47, scope.height * .25)
        Txt {
            Layout.fillWidth: true
            text: "Held   " + ((win.f.down || []).join(" + ") || "—")
            font.pixelSize: 12
            color: win.muted
        }
        Txt {
            text: "Loop peak   " + (win.f.gap || 0).toFixed(1) + " ms"
            color: win.muted
            font.pixelSize: 12
        }
    }
}
