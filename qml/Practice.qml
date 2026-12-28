import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: drive
    objectName: "practice"
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 680
    height: 488
    modal: true
    focus: true
    padding: 22
    background: Panel {}
    property var keys: ({})
    property real steer: 0
    property var travel: [0, 0, 0, 0]
    readonly property var controls: [Qt.Key_A, Qt.Key_D, Qt.Key_W, Qt.Key_S, Qt.Key_C, Qt.Key_Space, Qt.Key_Q, Qt.Key_E, Qt.Key_H, Qt.Key_P]
    function held(k) {
        return keys[k] ? 1 : 0;
    }
    function approach(v, t, step) {
        return v + Math.min(step, Math.max(-step, t - v));
    }
    function reset() {
        keys = {};
        steer = 0;
        travel = [0, 0, 0, 0];
        if (win.sandbox)
            win.resetInputs();
    }
    function change(e, on) {
        if (controls.indexOf(e.key) < 0)
            return;
        e.accepted = true;
        if (e.isAutoRepeat)
            return;
        var next = Object.assign({}, keys);
        next[e.key] = on;
        keys = next;
    }
    onOpened: {
        reset();
        board.forceActiveFocus();
    }
    onClosed: reset()
    Connections {
        target: win
        function onActiveChanged() {
            if (!win.active)
                drive.close();
        }
        function onFChanged() {
            if (drive.opened && (!win.sandbox || win.f.paused))
                drive.close();
        }
    }
    Timer {
        interval: 16
        repeat: true
        running: drive.opened && win.sandbox && !win.f.paused
        onTriggered: {
            var k = drive.held, s = win.s;
            var direction = k(Qt.Key_D) - k(Qt.Key_A);
            drive.steer = drive.approach(drive.steer, direction, direction ? .032 : .055);
            var a = win.neutral();
            var slots = [win.p.handbrake].concat(win.p.pedals);
            var pedals = [Qt.Key_Space, Qt.Key_W, Qt.Key_S, Qt.Key_C];
            for (var i = 0; i < 4; i++) {
                var p = slots[i];
                var v = drive.travel[i] = drive.approach(drive.travel[i], k(pedals[i]), .058);
                a[2 + Number(p.input[1])] = Math.round(p.minimum + (p.maximum - p.minimum) * (p.invert ? 1 - v : v));
            }
            a[1] = k(Qt.Key_Q) + 2 * k(Qt.Key_E) + 4 * k(Qt.Key_H) + 8 * k(Qt.Key_P);
            if (s.mode === "paddles") {
                if (direction)
                    a[1] |= 1 << win.opt.pins.indexOf(direction < 0 ? s.left_pin : s.right_pin);
            } else if (s.source === "encoder")
                a[0] = Math.round(drive.steer * s.full_lock_counts);
            else
                a[2 + Number(s.source[1])] = win.potValue(drive.steer);
            if (a.some(function (v, i) {
                return v !== win.sim[i];
            }))
                win.sendSim(a);
        }
    }
    contentItem: FocusScope {
        id: board
        Keys.onPressed: function (e) {
            drive.change(e, true);
        }
        Keys.onReleased: function (e) {
            drive.change(e, false);
        }
        Column {
            width: parent.width
            spacing: 13
            RowLayout {
                width: parent.width
                Heading {
                    text: "Keyboard practice"
                    Layout.fillWidth: true
                    font.pixelSize: 21
                }
                Tag {
                    text: "PREVIEW ONLY"
                    color: win.green
                }
                Act {
                    text: "Close"
                    glyph: "close"
                    onClicked: drive.close()
                }
            }
            Note {
                text: "Hold the keys below to drive. Release to return to neutral. Esc exits practice."
            }
            Row {
                spacing: 24
                RaceWheel {
                    width: 202
                    height: 202
                    degrees: win.f.angle || 0
                }
                Column {
                    width: 398
                    Repeater {
                        model: [1, 2, 3, 0]
                        PedalBar {
                            slot: modelData
                            width: parent.width
                            height: 50
                            enabled: false
                        }
                    }
                }
            }
            Grid {
                columns: 5
                spacing: 8
                Repeater {
                    model: ["Left", "Right", "Throttle", "Brake", "Clutch", "Handbrake", "D5", "D6", "D7", "D8"]
                    Rectangle {
                        width: 120
                        height: 54
                        radius: 7
                        property bool lit: !!drive.held(drive.controls[index])
                        color: lit ? win.accent : win.raised
                        Behavior on color {
                            ColorAnimation {
                                duration: win.motion(70)
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Txt {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: ["A", "D", "W", "S", "C", "Space", "Q", "E", "H", "P"][index]
                                font.bold: true
                                color: parent.parent.lit ? win.contrast(win.accent) : win.ink
                            }
                            Txt {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData
                                font.pixelSize: 12
                                color: parent.parent.lit ? win.contrast(win.accent) : win.muted
                            }
                        }
                    }
                }
            }
            Txt {
                width: parent.width
                text: Math.round(win.f.angle || 0) + "°       /       " + win.friendly(win.s.mode) + "       /       Held    " + ((win.f.down || []).join(" + ") || "—")
                color: win.muted
                font.pixelSize: 13
            }
        }
    }
}
