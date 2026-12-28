import QtQuick
import QtQuick.Layouts

Column {
    id: noise
    width: parent.width
    spacing: 8
    property int slot: -1
    property bool wheel: slot === -1
    property string path: wheel ? "steering.center_deadzone_counts" : slot ? "pedals." + (slot - 1) + ".deadzone" : "handbrake.deadzone"
    property var config: wheel ? win.s : slot ? win.p.pedals[slot - 1] : win.p.handbrake
    property real peak: 0
    property int ticks: 0
    property real result: -1
    property string reason: ""
    visible: !wheel || win.s.mode !== "paddles"
    onConfigChanged: if (measure)
        cancel()
    onVisibleChanged: if (measure)
        cancel()
    function cancel() {
        measure.stop();
        result = -1;
        reason = "";
    }
    function fail(msg) {
        cancel();
        reason = msg;
    }
    Timer {
        id: measure
        interval: 25
        repeat: true
        onTriggered: {
            var a = noise.config, raw = win.f.raw || {};
            if (!win.f.online || win.f.live || win.f.replay) {
                noise.fail("Use a connected source in preview.");
                return;
            }
            var value;
            if (noise.wheel) {
                if (!win.f.controller && a.source !== "encoder" && raw[a.source] === undefined) {
                    noise.fail("Waiting for the steering channel.");
                    return;
                }
                value = Math.abs(win.f.inputX || 0);
            } else {
                if (raw[a.input] === undefined) {
                    noise.fail("Waiting for " + a.input + ".");
                    return;
                }
                value = (raw[a.input] - a.minimum) / (a.maximum - a.minimum);
                if (a.invert)
                    value = 1 - value;
            }
            noise.peak = Math.max(noise.peak, value);
            if (noise.peak > .15) {
                noise.fail("Travel exceeds 15%. Check calibration and retry at rest.");
                return;
            }
            if (++noise.ticks >= 80) {
                stop();
                var scale = noise.wheel ? a.full_lock_counts : 100;
                noise.result = Math.ceil(noise.peak * scale * 1.15);
                if (noise.result > scale * .2 || (!noise.wheel && noise.result >= a.saturation))
                    noise.fail("Too much noise. Check calibration and wiring.");
            }
        }
    }
    Tag {
        text: "IDLE NOISE TEST"
    }
    Note {
        text: reason || (measure.running ? "Keep still…   " + Math.round(ticks * 1.25) + "%" : result >= 0 ? "Suggested deadzone   " + result + (wheel ? " counts" : "%") : wheel ? "Keep the wheel centered for two seconds to measure drift." : "Release the pedal for two seconds to measure the resting signal.")
        color: reason ? win.amber : win.muted
    }
    Row {
        spacing: 8
        Act {
            text: measure.running ? "Cancel" : "Measure"
            glyph: "pulse"
            enabled: !!win.f.online && !win.f.live && !win.f.replay
            onClicked: {
                if (measure.running)
                    noise.cancel();
                else {
                    noise.cancel();
                    noise.peak = 0;
                    noise.ticks = 0;
                    measure.start();
                }
            }
        }
        Act {
            visible: noise.result >= 0
            text: "Apply"
            primary: true
            onClicked: {
                win.setVal(noise.path, noise.result);
                noise.cancel();
            }
        }
    }
}
