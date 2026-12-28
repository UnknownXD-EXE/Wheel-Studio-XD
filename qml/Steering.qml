import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H

RowLayout {
    id: steer
    spacing: win.gap
    property var cfg: win.s
    property string mode: cfg.mode
    property bool pot: cfg.source !== "encoder" && !win.f.controller
    property bool switches: mode === "paddles"
    property bool custom: cfg.shape === "custom"
    property int tab: 0
    Sheet {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Row {
            spacing: 4
            Repeater {
                model: ["Setup", "Response", "Output"]
                Act {
                    objectName: "steerTab" + index
                    text: modelData
                    selected: steer.tab === index
                    onClicked: steer.tab = index
                }
            }
        }
        Column {
            visible: steer.tab === 0
            width: parent.width
            spacing: 13
            Heading {
                text: "Steering method"
            }
            Row {
                spacing: 8
                Pick {
                    objectName: "steeringMode"
                    width: Math.min(245, parent.parent.width - 116)
                    hint: "Choose the control your game expects. The live preview updates immediately."
                    model: win.steeringChoices
                    labels: model.map(function (v) {
                        return win.modeName(v);
                    })
                    chosen: steer.mode
                    onPicked: function (value) {
                        win.chooseMode(value);
                    }
                }
                Pick {
                    width: 104
                    labels: win.opt.angles.map(function (v) {
                        return v + "°";
                    })
                    hint: "Total rotation from full left to full right."
                    model: win.opt.angles
                    chosen: win.s.angle
                    onPicked: function (value) {
                        win.setVal("steering.angle", Number(value));
                    }
                }
            }
            Note {
                text: H.modes[steer.mode][1]
            }
            Tag {
                text: "STEERING INPUT"
            }
            Pick {
                visible: !win.f.controller && !steer.switches
                objectName: "steeringSource"
                width: parent.width
                model: ["encoder", "A0", "A1", "A2", "A3"]
                labels: ["Rotary encoder", "A0  •  Potentiometer", "A1  •  Potentiometer", "A2  •  Potentiometer", "A3  •  Potentiometer"]
                chosen: win.s.source
                onPicked: function (v) {
                    if (win.setVal("steering.source", v) && win.f.sim)
                        win.resetInputs();
                }
            }
            Note {
                visible: !!win.f.controller && !steer.switches
                text: "The left stick uses its physical center and a fixed inner deadzone."
            }
            Note {
                visible: steer.pot && !steer.switches
                text: "Calibrate full left, full right and center. Disable any pedal on " + win.s.source + " to avoid sending both actions."
            }
            Row {
                visible: steer.switches
                spacing: 8
                Repeater {
                    model: ["left_pin", "right_pin"]
                    Pick {
                        model: win.opt.pins
                        width: 135
                        chosen: win.s[modelData]
                        labels: win.opt.pins.map(function (v) {
                            return (index ? "Right  " : "Left  ") + v;
                        })
                        onPicked: function (v) {
                            win.setVal("steering." + modelData, v);
                        }
                    }
                }
            }
            Row {
                spacing: 18
                Act {
                    objectName: "calibrateSteering"
                    primary: true
                    visible: !steer.switches && !win.f.controller
                    text: "Calibrate"
                    glyph: "center"
                    onClicked: win.calibrate(true, 0)
                }
                Toggle {
                    text: "Invert wheel"
                    hint: "Use if the on-screen wheel goes the wrong way."
                    checked: win.s.invert
                    onClicked: win.setVal("steering.invert", checked)
                }
            }
            Adjust {
                visible: !steer.switches && !steer.pot && !win.f.controller
                title: "Counts per turn"
                path: "steering.counts_per_turn"
                lo: 1
                hi: Math.max(2000, win.s.counts_per_turn)
                step: .1
            }
            Note {
                visible: steer.pot && !steer.switches
                text: "Left limit   " + win.s.pot_min + "      Center   " + win.s.pot_mid + "      Right limit   " + win.s.pot_max
            }
            Tag {
                visible: win.padMode
                text: "STEERING AXIS"
            }
            Pick {
                objectName: "steerAxis"
                visible: win.padMode
                model: win.opt.sticks
                labels: model.map(function (v) {
                    return win.axisName(v);
                })
                chosen: win.s.axis
                onPicked: function (v) {
                    win.setVal("steering.axis", v);
                }
            }
            Note {
                text: "Use Response to shape travel and Output to adjust mode-specific settings."
            }
        }
        Column {
            visible: steer.tab === 1
            width: parent.width
            spacing: 13
            Heading {
                text: "Response curve"
            }
            Row {
                spacing: 6
                Repeater {
                    model: [1, 1.55, .76]
                    Act {
                        text: ["Linear", "Gentle", "Sharp"][index]
                        hint: ["Direct, even steering", "Finer control near center", "Quicker steering near center"][index]
                        objectName: "curvePreset" + index
                        selected: win.s.shape === "power" && win.s.curve === modelData && win.s.sensitivity === 1
                        onClicked: win.setVal("steering", Object.assign({}, win.s, {
                            shape: "power",
                            curve: modelData,
                            sensitivity: 1
                        }))
                    }
                }
            }
            Pick {
                objectName: "shape"
                model: ["power", "smoothstep", "custom"]
                labels: ["Power", "Smooth S-curve", "Custom points"]
                chosen: win.s.shape
                onPicked: function (v) {
                    win.setVal("steering.shape", v);
                }
            }
            Note {
                visible: steer.custom
                text: "Choose the output at each quarter of travel. Keep each point above the previous one."
            }
            Repeater {
                model: 3
                Adjust {
                    visible: steer.custom
                    title: (index + 1) * 25 + "% travel"
                    path: "steering.points." + index
                    hi: 1
                    step: .01
                }
            }

            Adjust {
                title: "Center deadzone"
                path: "steering.center_deadzone_counts"
                hi: Math.floor(win.s.full_lock_counts * .9)
            }
            Adjust {
                visible: steer.mode !== "keys_tap"
                title: "Smoothing (ms)"
                path: "steering.smoothing_ms"
                hi: 250
            }
            Adjust {
                visible: steer.mode !== "keys_tap" && win.s.shape === "power"
                title: "Curve exponent"
                path: "steering.curve"
                lo: .1
                hi: 5
                step: .05
            }
            Adjust {
                visible: steer.mode !== "keys_tap"
                title: "Sensitivity"
                path: "steering.sensitivity"
                lo: .05
                hi: 5
                step: .05
            }
            Adjust {
                visible: steer.mode !== "keys_tap"
                title: "Precision (%)"
                lo: 1
                path: "steering.precision_pct"
            }
            Note {
                text: steer.mode === "keys_tap" ? "Movement taps use raw counts and the center deadzone." : "Assign Precision steering to a button to reduce response while held."
            }
            NoiseTest {}
            Act {
                text: "Reset curve"
                glyph: "reset"
                onClicked: win.setVal("steering", Object.assign({}, win.s, {
                    shape: "power",
                    curve: 1,
                    points: [.15, .4, .7],
                    smoothing_ms: 0,
                    sensitivity: 1,
                    center_deadzone_counts: 0
                }))
            }
        }
        Column {
            visible: steer.tab === 2
            width: parent.width
            spacing: 13
            Heading {
                text: win.steeringName
            }
            Note {
                text: H.modes[steer.mode][1]
            }
            Note {
                visible: ["monitor", "split", "cursor"].includes(steer.mode)
                text: "No additional output settings. Adjust the response curve to tune this mode."
            }
            Adjust {
                visible: win.padMode
                title: "Axis offset"
                detailed: true
                path: "steering.offset"
                hi: 32766
            }
            Adjust {
                visible: ["rate", "spring", "paddles"].includes(steer.mode)
                title: "Travel / second"
                path: "steering.rate"
                lo: .01
                hi: 10
                step: .01
            }
            Adjust {
                visible: steer.switches || steer.mode === "spring"
                title: "Return / second"
                path: "steering.return_speed"
                lo: .1
                hi: 12
                step: .1
            }
            Adjust {
                visible: steer.mode === "mouse"
                title: "Pixels / count"
                path: "steering.pixels_per_count"
                lo: .1
                hi: 200
                step: .1
            }
            Adjust {
                visible: steer.mode === "mouse"
                title: "Mouse lag (ms)"
                path: "steering.tau_ms"
                hi: 250
            }
            Adjust {
                visible: steer.mode === "mouse"
                title: "Lock px (0 = off)"
                path: "steering.game_full_lock_px"
                hi: 20000
            }
            Toggle {
                hint: "Send the opposite of the net pixels on Center. Turn off to reset only the tracker."
                visible: steer.mode === "mouse"
                text: "Unwind on recenter"
                checked: win.s.unwind
                onClicked: win.setVal("steering.unwind", checked)
            }
            Repeater {
                model: ["left_key", "right_key"]
                Row {
                    visible: steer.mode.indexOf("keys_") === 0
                    spacing: 6
                    Txt {
                        text: index ? "Right" : "Left"
                        width: 65
                        height: 36
                    }
                    KeyPick {
                        val: win.s[modelData]
                        onSelected: function (k) {
                            win.setVal("steering." + modelData, k);
                        }
                    }
                }
            }
            Pick {
                visible: ["keys_hold", "keys_tap", "keys_repeat"].indexOf(steer.mode) >= 0
                model: ["counts", "degrees"]
                chosen: win.s.units
                onPicked: function (value) {
                    win.setVal("steering.units", value);
                }
            }
            Adjust {
                visible: ["keys_hold", "keys_tap", "keys_repeat"].indexOf(steer.mode) >= 0
                title: "Press threshold"
                path: "steering.press"
                lo: .1
                hi: 150
                step: .1
            }
            Adjust {
                visible: steer.mode === "keys_hold"
                title: "Release threshold"
                path: "steering.release"
                hi: 150
                step: .1
            }
            Adjust {
                visible: steer.mode === "keys_pwm"
                title: "Period (ms)"
                path: "steering.pwm_period_ms"
                lo: 20
                hi: 150
            }
            Adjust {
                visible: steer.mode === "keys_tap"
                title: "Counts per tap"
                path: "steering.every"
                lo: 1
                hi: 50
            }
            Adjust {
                visible: steer.mode === "keys_repeat"
                title: "Max taps / second"
                path: "steering.max_taps_hz"
                lo: 2
                hi: 25
                detailed: true
            }
            Adjust {
                visible: ["keys_tap", "keys_repeat", "zones"].indexOf(steer.mode) >= 0
                title: "Tap (ms)"
                path: "steering.tap_ms"
                lo: 1
                hi: 500
            }
            Toggle {
                hint: "Tap the opposite key when returning to center."
                visible: steer.mode === "keys_tap"
                text: "Tap on return"
                checked: win.s.return_taps
                onClicked: win.setVal("steering.return_taps", checked)
            }
            Repeater {
                model: 3
                Column {
                    property string path: "steering.zones." + index + "."
                    visible: steer.mode === "zones"
                    width: parent.width
                    spacing: 5
                    Heading {
                        text: ["Light", "Medium", "Full"][index] + "   /   Left, right"
                    }
                    KeyPick {
                        val: win.s.zones[index].left
                        onSelected: function (k) {
                            win.setVal(parent.path + "left", k);
                        }
                    }
                    KeyPick {
                        val: win.s.zones[index].right
                        onSelected: function (k) {
                            win.setVal(parent.path + "right", k);
                        }
                    }
                    Adjust {
                        title: "Taps / sec"
                        path: parent.path + "hz"
                        lo: 1
                        hi: 40
                    }
                }
            }
        }
    }
    Sheet {
        id: livePanel
        Layout.preferredWidth: win.compact ? 365 : Math.min(556, steer.width * .406)
        Layout.fillHeight: true
        gap: win.compact ? 7 : 10
        RowLayout {
            width: parent.width
            Heading {
                text: "Live steering"
                Layout.fillWidth: true
            }
            Act {
                text: "Center"
                height: 32
                glyph: "center"
                onClicked: win.act("recenter")
            }
        }
        Rectangle {
            width: parent.width
            height: win.compact ? 103 : Math.min(206, livePanel.height * .265)
            color: win.base
            radius: 12
            RaceWheel {
                anchors.verticalCenter: parent.verticalCenter
                x: 13
                width: parent.height - 15
                height: width
            }
            Column {
                x: parent.height + 15
                anchors.verticalCenter: parent.verticalCenter
                Tag {
                    text: "WHEEL ANGLE"
                }
                Txt {
                    text: Math.round(win.f.angle || 0) + "°"
                    font.pixelSize: win.compact ? 23 : 32
                    font.bold: true
                    color: win.accent
                }
                Txt {
                    text: win.s.angle + "° total travel"
                    color: win.muted
                    font.pixelSize: 12
                }
            }
        }
        Row {
            visible: steer.switches && win.sandbox
            spacing: 8
            Repeater {
                model: [win.s.left_pin, win.s.right_pin]
                Act {
                    text: (index ? "Right  " : "Left  ") + modelData
                    onPressed: win.pinSim(win.opt.pins.indexOf(modelData), true)
                    onReleased: win.pinSim(win.opt.pins.indexOf(modelData), false)
                    onCanceled: win.pinSim(win.opt.pins.indexOf(modelData), false)
                }
            }
        }
        Note {
            visible: !steer.switches
            text: win.f.sim ? "Drag the slider to test a turn." : "Turn your wheel to check the response."
        }
        Track {
            objectName: "turnTest"
            width: parent.width
            visible: win.sandbox && !steer.switches
            from: -Math.ceil(win.s.full_lock_counts)
            to: -from
            stepSize: 1
            centered: true
            value: steer.pot ? (win.f.inputX || 0) * to : win.sim[0]
            hint: "Move the simulated encoder left or right."
            onMoved: win.steerSim(value)
        }
        RowLayout {
            width: parent.width
            spacing: 6
            Txt {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                color: win.accent
                font.pixelSize: 13
                text: win.padMode ? win.axisName(win.s.axis) + "   " + Math.round(((win.f.axes || {})[win.s.axis] || 0) * 100) + "%" : win.s.mode === "mouse" ? "Mouse movement    " + (win.f.net || 0) + " px" : (win.f.down || []).join(" + ") || win.steeringName
            }
            Act {
                visible: win.padMode
                text: "− 250"
                height: 30
                inset: 9
                size: 12
                hint: H.system.dz_down[1]
                onClicked: win.act("dz_down")
            }
            Txt {
                visible: win.padMode
                text: "Offset  " + win.s.offset
                font.pixelSize: 12
            }
            Act {
                visible: win.padMode
                objectName: "offsetUp"
                text: "+ 250"
                height: 30
                inset: 9
                size: 12
                hint: H.system.dz_up[1]
                onClicked: win.act("dz_up")
            }
        }
        Heading {
            text: "Response   ·   " + Math.round((win.f.value || 0) * 100) + "%"
        }
        Canvas {
            id: curve
            width: parent.width
            height: win.compact ? 85 : Math.max(100, Math.min(156, livePanel.height * .21))
            property var settings: win.s
            property real angle: win.f.angle || 0
            onSettingsChanged: requestPaint()
            onAngleChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d"), s = settings, w = width, h = height;
                ctx.clearRect(0, 0, w, h);
                ctx.strokeStyle = win.line;
                ctx.lineWidth = 1;
                ctx.beginPath();
                for (var i = 0; i <= 4; i++) {
                    ctx.moveTo(0, i * h / 4);
                    ctx.lineTo(w, i * h / 4);
                    ctx.moveTo(i * w / 4, 0);
                    ctx.lineTo(i * w / 4, h);
                }
                ctx.stroke();
                ctx.beginPath();
                ctx.strokeStyle = win.accent;
                ctx.lineWidth = 2;
                var dz = s.center_deadzone_counts / s.full_lock_counts, off = win.padMode ? s.offset / 32767 : 0;
                for (i = 0; i <= w; i++) {
                    var u = Math.min(1, Math.max(0, (i / w - dz) / (1 - dz)) * s.sensitivity), y = Math.pow(u, s.curve);
                    if (s.shape === "smoothstep")
                        y = u * u * (3 - 2 * u);
                    if (s.shape === "custom") {
                        var pts = [0].concat(s.points, [1]), ix = Math.min(3, Math.floor(4 * u));
                        y = pts[ix] + (pts[ix + 1] - pts[ix]) * (4 * u - ix);
                    }
                    ctx.lineTo(i, h - 2 - (h - 4) * (y ? off + (1 - off) * y : 0));
                }
                ctx.stroke();
                ctx.fillStyle = win.ink;
                ctx.fillRect(Math.min(w - 3, Math.abs(angle) * 2 * w / s.angle), 0, 3, h);
            }
        }
        RowLayout {
            width: parent.width
            Txt {
                text: "Center"
                color: win.muted
                Layout.fillWidth: true
                font.pixelSize: 12
            }
            Txt {
                text: (win.s.angle / 2) + "° lock"
                color: win.muted
                font.pixelSize: 12
            }
        }
        Note {
            visible: win.padMode
            text: "Leave offset at zero for linear travel. Increase it only if your game ignores small movements."
        }
        Act {
            visible: !!win.f.live
            text: "Disarm for sandbox"
            hint: "Stop real output and keep watching the wheel."
            onClicked: win.call("arm", false)
        }
    }
}
