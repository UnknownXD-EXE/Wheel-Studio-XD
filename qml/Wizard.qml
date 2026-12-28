import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: wiz
    parent: Overlay.overlay
    width: 494
    height: Math.max(370, body.implicitHeight + 48)
    x: (parent.width - width) / 2
    y: (parent.height - height) / 2
    padding: 24
    modal: true
    focus: true
    objectName: "wizard"
    closePolicy: Popup.NoAutoClose
    background: Panel {}
    property bool wheel: true
    property int slot: 0
    property var analog: slot ? win.p.pedals[slot - 1] : win.p.handbrake
    property int stage: 0
    property int sweep: win.s.angle
    property int first: 0
    property int second: 0
    property bool pot: wheel && win.s.source !== "encoder"
    property string input: wheel ? win.s.source : analog.input
    property int reading: wheel && !pot ? win.f.count || 0 : ((win.f.raw || {})[input] === undefined ? -1 : win.f.raw[input])
    property string warning: ""
    property int startIndex: 0
    function begin(isWheel, i) {
        stage = 0;
        sweep = win.s.angle;
        wheel = isWheel;
        slot = i;
        flip.checked = false;
        warning = "";
        startIndex = win.info.index;
        win.call("arm", false);
        win.call("calibrate", true);
        open();
    }
    onClosed: win.call("calibrate", false)
    function record() {
        if (!win.f.online || win.info.index !== startIndex) {
            warning = "Connection or profile changed. Restart calibration.";
            return;
        }
        if (stage === 0) {
            first = reading;
            stage = 1;
            return;
        }
        if (stage === 1) {
            if (Math.abs(reading - first) < (wheel ? 4 : 16)) {
                warning = "Travel too short. Move farther and retry.";
                return;
            }
            warning = "";
            second = reading;
            if (wheel) {
                stage = 2;
                return;
            }
            var a = Object.assign({}, analog);
            a.minimum = Math.min(first, second);
            a.maximum = Math.max(first, second);
            a.invert = (first > second) !== flip.checked;
            if (!win.setVal(slot ? "pedals." + (slot - 1) : "handbrake", a)) {
                warning = "Check the mapping before applying.";
                return;
            }
        } else {
            var span = Math.abs(second - first);
            if (Math.abs(reading - (first + second) / 2) > span * (pot ? .45 : .12)) {
                warning = pot ? "Center is too close to an end stop." : "Center is outside 12% of the midpoint.";
                return;
            }
            var s = Object.assign({}, win.s);
            s.angle = sweep;
            if (pot) {
                s.pot_min = Math.min(first, second);
                s.pot_mid = reading;
                s.pot_max = Math.max(first, second);
            } else
                s.counts_per_turn = 360 * span / s.angle;
            s.invert = first > second;
            if (s.counts_per_turn < 1 || s.counts_per_turn > 100000) {
                warning = "Invalid travel for the selected range.";
                return;
            }
            if (s.center_deadzone_counts >= span * .49)
                s.center_deadzone_counts = 0;
            if (!win.setVal("steering", s)) {
                warning = "Check steering settings and retry.";
                return;
            }
            win.act("recenter");
        }
        close();
        win.tell("Calibration applied. Save to keep the new limits.");
    }
    Column {
        id: body
        width: parent.width
        spacing: 12
        Heading {
            text: wiz.wheel ? "Calibrate steering" : "Calibrate " + wiz.analog.input
        }
        Txt {
            text: wiz.wheel ? ["Turn to full left.", "Turn to full right.", "Return to the straight-ahead position."][wiz.stage] : ["Move to the released position.", "Move to maximum travel."][wiz.stage]
            font.pixelSize: 18
        }
        Txt {
            text: "Live   " + wiz.reading + (wiz.stage ? "      First   " + wiz.first : "") + (wiz.stage === 2 ? "      Second   " + wiz.second : "")
            color: win.accent
        }
        Row {
            visible: wiz.wheel
            spacing: 12
            Txt {
                height: 36
                text: "Total travel (degrees)"
            }
            Pick {
                id: range
                hint: "Choose the full mechanical rotation from lock to lock. You can set it before recording."
                model: win.opt.angles
                chosen: wiz.sweep
                onPicked: function (v) {
                    wiz.sweep = Number(v);
                }
                enabled: wiz.stage === 0
            }
        }
        Toggle {
            id: flip
            hint: "Swap the released and fully engaged readings."
            visible: !wiz.wheel
            text: "Reverse calibrated direction"
        }
        Track {
            objectName: "wizardSlider"
            hint: "Drag to simulate the physical position before recording it."
            visible: !!win.f.sim
            width: parent.width
            property int channel: wiz.wheel && !wiz.pot ? 0 : Number(wiz.input.slice(1)) + 2
            from: wiz.wheel && !wiz.pot ? -Math.max(150, win.s.full_lock_counts) : 0
            to: wiz.wheel && !wiz.pot ? -from : 1023
            value: win.sim[channel]
            stepSize: 1
            onMoved: win.simVal(channel, value)
        }
        Note {
            visible: !!win.f.sim
            text: "Practice with the slider. Move to each requested position, then choose Record."
        }
        Txt {
            text: wiz.warning || "Real outputs stay disarmed after calibration."
            color: wiz.warning ? "#ff957b" : win.muted
            font.pixelSize: 13
        }
        Row {
            spacing: 12
            Act {
                text: "Cancel"
                onClicked: wiz.close()
            }
            Act {
                objectName: "record"
                hint: "Store the current reading for this calibration step."
                text: wiz.stage === (wiz.wheel ? 2 : 1) ? "Apply" : "Record"
                primary: true
                enabled: !!win.f.online && !win.f.live && ((wiz.wheel && !wiz.pot) || wiz.reading >= 0)
                onClicked: wiz.record()
            }
        }
    }
}
