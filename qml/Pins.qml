import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H

RowLayout {
    id: editor
    spacing: win.gap
    property string pin: win.selectedPin
    property int bit: win.opt.pins.indexOf(pin)
    property string bank: alt.checked ? "alternate" : "buttons"
    property var b: win.p[bank][pin] || win.opt.blank
    property string kind: b.type
    property var systemAction: win.opt.system.find(function (k) {
        return win.p.system[k].pin === editor.pin;
    }) || ""
    property int testBit: -1
    property int previous: 0
    property bool learning: false
    Connections {
        target: win
        function onFChanged() {
            var mask = win.f.mask || 0, diff = mask & ~editor.previous;
            if (editor.learning && diff) {
                win.selectedPin = win.opt.pins[Math.floor(Math.log2(diff & -diff))];
                editor.learning = false;
                win.tell("Selected " + win.selectedPin);
            }
            editor.previous = mask;
        }
    }
    function save(k, v) {
        var a = Object.assign({}, b);
        a[k] = v;
        return win.setVal(bank + "." + pin, a);
    }
    function changeStep(i, col, v) {
        var steps = JSON.parse(JSON.stringify(b.macro));
        steps[i][col] = v;
        save("macro", steps);
    }
    function releaseTest() {
        if (testBit >= 0) {
            win.pinSim(testBit, false);
            testBit = -1;
        }
    }
    Component.onDestruction: releaseTest()
    Sheet {
        Layout.preferredWidth: win.compact ? 298 : 348
        Layout.fillHeight: true
        margin: win.compact ? 15 : 20
        RowLayout {
            width: parent.width
            Heading {
                text: "Switches"
                Layout.fillWidth: true
            }
            Act {
                objectName: "learnPin"
                text: editor.learning ? "Listening…" : "Detect pin"
                selected: editor.learning
                glyph: "pulse"
                size: 12
                hint: "Select the next switch you press."
                onClicked: editor.learning = !editor.learning
            }
        }
        Note {
            text: "Select a pin below or use Detect pin and press its switch."
        }
        Rectangle {
            visible: !win.f.controller
            width: parent.width
            height: 314
            radius: 12
            color: "#132e33"
            border.color: "#28646b"
            Rectangle {
                x: 0
                y: 29
                width: 46
                height: 39
                color: "#b8cdd0"
                radius: 3
                Rectangle {
                    width: 27
                    height: 21
                    color: "#375765"
                    x: 3
                    y: 8
                    radius: 2
                }
            }
            Rectangle {
                x: 13
                y: 244
                width: 54
                height: 46
                color: "#101720"
                radius: 6
            }
            Rectangle {
                x: 80
                y: 132
                width: 49
                height: 155
                color: "#0b1720"
                radius: 4
                Repeater {
                    model: 13
                    Row {
                        y: 6 + index * 11
                        x: -4
                        spacing: 41
                        Rectangle {
                            width: 8
                            height: 4
                            color: "#80969e"
                        }
                        Rectangle {
                            width: 8
                            height: 4
                            color: "#80969e"
                        }
                    }
                }
                Txt {
                    anchors.centerIn: parent
                    rotation: -90
                    text: "ATmega328P"
                    font.pixelSize: 12
                    color: "#bfcdd1"
                }
            }
            Txt {
                x: 61
                y: 32
                text: "UNO"
                font.bold: true
                color: "#d1fbfa"
                font.pixelSize: 20
            }
            Txt {
                x: 15
                y: 88
                text: "DIGITAL     5 – 12"
                font.pixelSize: 11
                color: "#81c8c9"
            }
            Column {
                anchors.right: parent.right
                anchors.rightMargin: 12
                y: 11
                spacing: 4
                Repeater {
                    model: win.opt.pins.slice(0, 8).reverse()
                    Act {
                        objectName: "pin" + modelData
                        width: 92
                        height: 33
                        text: modelData
                        glyph: "dot"
                        primary: !!(win.f.mask & (1 << (7 - index))) || editor.pin === modelData
                        tint: win.f.mask & (1 << (7 - index)) ? "#fbb464" : win.accent
                        hint: "Edit " + modelData + " • " + win.bindingFor(modelData)
                        onClicked: win.selectedPin = modelData
                    }
                }
            }
        }
        Column {
            width: parent.width
            spacing: 5
            visible: !!win.f.controller
            Repeater {
                model: win.opt.pad
                Act {
                    width: parent.width
                    text: win.opt.pins[index] + "    " + win.friendly(modelData.toLowerCase())
                    leftAlign: true
                    selected: editor.pin === win.opt.pins[index]
                    primary: !!(win.f.mask & (1 << index))
                    onClicked: win.selectedPin = win.opt.pins[index]
                }
            }
        }
        Tag {
            text: "ENCODER AND ANALOG"
        }
        Note {
            text: "D2 reads CLK, D3 reads DT and D4 is the knob switch."
        }
        Row {
            spacing: 4
            Repeater {
                model: 4
                Act {
                    text: "A" + index
                    inset: 8
                    hint: "Configure the lever on A" + index
                    onClicked: {
                        var slots = [win.p.handbrake].concat(win.p.pedals);
                        var n = slots.findIndex(function (c) {
                            return c.input === "A" + index;
                        });
                        win.openPedal(n < 0 ? index : n);
                    }
                }
            }
            Act {
                text: "SW"
                hint: "Assign the encoder knob in Settings."
                onClicked: win.shortcuts()
            }
        }
        Act {
            text: "Test knob press"
            objectName: "knobTest"
            visible: !!win.f.sim
            hint: "Simulate a press on D4. The default is Center."
            onClicked: win.call("knob")
        }
        Tag {
            text: "EXTENDED BUTTONS"
        }
        Grid {
            columns: 4
            spacing: 5
            Repeater {
                model: win.opt.pins.slice(8)
                Act {
                    text: modelData
                    width: 54
                    primary: editor.pin === modelData || !!(win.f.mask & (1 << (8 + index)))
                    hint: "Configure extension bit " + (index + 9) + ". Enable WHEEL_EXPANDER in the sketch for eight extra switches."
                    onClicked: win.selectedPin = modelData
                }
            }
        }
    }
    Sheet {
        id: inspector
        Layout.fillWidth: true
        Layout.fillHeight: true
        RowLayout {
            width: parent.width
            Heading {
                text: editor.pin + "  /  " + (win.f.mask & (1 << editor.bit) ? "Pressed" : "Released")
                Layout.fillWidth: true
            }
            Act {
                objectName: "testSwitch"
                visible: !!win.f.sim
                text: "Hold to test"
                glyph: "play"
                primary: true
                hint: "Press and hold to try this switch in the simulator. Watch the output below."
                onPressed: {
                    editor.testBit = editor.bit;
                    win.pinSim(editor.bit, true);
                }
                onReleased: editor.releaseTest()
                onCanceled: editor.releaseTest()
            }
        }
        Note {
            text: "Output   " + ((win.f.down || []).join(" + ") || "No keys held") + "     •     Last event   " + ((win.f.events || []).slice(-1).join("") || "—")
            color: win.accent
        }
        Toggle {
            id: alt
            text: "Edit alternate layer"
            hint: "Hold a different switch assigned to Layer shift to use this binding."
        }
        Note {
            visible: alt.checked
            text: "A layer shift button activates this set while held. Unassigned alternate pins inherit the main mapping."
        }
        Note {
            visible: !!editor.systemAction
            text: editor.systemAction ? "This pin runs " + H.system[editor.systemAction][0] + ". Remove the shortcut in Settings before assigning another action." : ""
            color: win.amber
        }
        Act {
            visible: !!editor.systemAction
            text: "Open shortcuts"
            hint: "Edit which pin triggers a Studio command."
            onClicked: win.shortcuts()
        }
        Note {
            visible: win.s.mode === "paddles" && [win.s.left_pin, win.s.right_pin].includes(editor.pin)
            text: "This switch also steers. Leave it unassigned for steering only."
            color: win.amber
        }
        Tag {
            text: "BUTTON ACTION"
        }
        Pick {
            objectName: "actionPick"
            width: parent.width
            model: win.opt.actions.filter(function (a) {
                return !alt.checked || a !== "layer";
            })
            labels: model.map(function (v) {
                return H.actions[v][0];
            })
            chosen: editor.kind
            hint: "Choose what happens when you press this switch."
            onPicked: function (v) {
                editor.save("type", v);
            }
        }
        Note {
            text: H.actions[editor.kind][1]
        }
        KeyPick {
            visible: ["hold", "tap", "toggle", "long", "double", "turbo", "release", "alternate"].indexOf(editor.kind) >= 0
            val: editor.b.key
            onSelected: function (k) {
                editor.save("key", k);
            }
        }
        Tag {
            visible: second.visible
            text: "ALTERNATE KEY"
        }
        KeyPick {
            id: second
            visible: ["long", "double", "alternate"].indexOf(editor.kind) >= 0
            val: editor.b.second
            onSelected: function (k) {
                editor.save("second", k);
            }
        }
        Repeater {
            model: ["tap_ms", "double_ms", "long_ms", "hz", "scroll"]
            RowLayout {
                width: parent.width
                visible: [["tap", "long", "double", "turbo", "mouse", "release", "alternate"], ["double"], ["long"], ["turbo"], ["scroll"]][index].indexOf(editor.kind) >= 0
                Txt {
                    Layout.fillWidth: true
                    text: ["Tap length (ms)", "Double-tap window (ms)", "Long press (ms)", "Taps per second", "Scroll steps"][index]
                }
                Entry {
                    implicitWidth: 96
                    text: editor.b[modelData]
                    hint: ["How long to keep each tap down.", "Maximum time between two presses.", "Hold for this long for the alternate key.", "Choose 1 to 40 repeats per second.", "Enter a value between −12 and 12."][index]
                    onEditingFinished: if (text !== String(editor.b[modelData]))
                        editor.save(modelData, Number(text))
                }
            }
        }
        Column {
            width: parent.width
            spacing: 9
            visible: editor.kind === "combo"
            Repeater {
                model: editor.b.combo.split("+")
                Row {
                    spacing: 7
                    KeyPick {
                        val: modelData
                        onSelected: function (k) {
                            var a = editor.b.combo.split("+");
                            a[index] = k;
                            editor.save("combo", a.join("+"));
                        }
                    }
                    Act {
                        text: "Remove"
                        visible: editor.b.combo.includes("+")
                        hint: "Remove this key from the chord."
                        onClicked: {
                            var a = editor.b.combo.split("+");
                            a.splice(index, 1);
                            editor.save("combo", a.join("+"));
                        }
                    }
                }
            }
            Act {
                text: "Add key"
                glyph: "plus"
                hint: "Add a key that will be held at the same time."
                onClicked: editor.save("combo", editor.b.combo + "+a")
            }
        }
        Column {
            width: parent.width
            spacing: 8
            visible: editor.kind === "macro"
            Note {
                text: "Each row plays in order. Times are in milliseconds."
            }
            Row {
                spacing: 6
                Txt {
                    width: 112
                    text: "Key"
                }
                Txt {
                    width: 76
                    text: "Hold"
                }
                Txt {
                    width: 76
                    text: "Wait"
                }
            }
            Repeater {
                model: editor.b.macro.length
                Row {
                    spacing: 6
                    KeyPick {
                        compact: true
                        val: editor.b.macro[index][0]
                        onSelected: function (k) {
                            editor.changeStep(index, 0, k);
                        }
                    }
                    Entry {
                        width: 76
                        text: editor.b.macro[index][1]
                        hint: "Keep this key down for 1–5000 ms."
                        onEditingFinished: if (text !== String(editor.b.macro[index][1]))
                            editor.changeStep(index, 1, Number(text))
                    }
                    Entry {
                        width: 76
                        text: editor.b.macro[index][2]
                        hint: "Wait 0–10000 ms after the key is released."
                        onEditingFinished: if (text !== String(editor.b.macro[index][2]))
                            editor.changeStep(index, 2, Number(text))
                    }
                    Act {
                        glyph: "close"
                        visible: editor.b.macro.length > 1
                        hint: "Remove this step."
                        onClicked: {
                            var a = editor.b.macro.slice();
                            a.splice(index, 1);
                            editor.save("macro", a);
                        }
                    }
                }
            }
            Act {
                objectName: "addStep"
                text: "Add step"
                glyph: "plus"
                hint: "Append a tap and delay."
                onClicked: editor.save("macro", editor.b.macro.concat([["a", 40, 100]]))
            }
        }
        Pick {
            visible: editor.kind === "mouse" || editor.kind === "mouse_hold"
            model: ["left", "right", "middle"]
            chosen: editor.b.mouse
            hint: "Choose the mouse button to click."
            onPicked: function (v) {
                editor.save("mouse", v);
            }
        }
        Pick {
            visible: editor.kind === "pad" || editor.kind === "pad_toggle"
            model: win.opt.pad
            chosen: editor.b.pad
            hint: "Select a controller button. Requires a compatible virtual device."
            onPicked: function (v) {
                editor.save("pad", v);
            }
        }
        Pick {
            visible: editor.kind === "system"
            width: parent.width
            model: win.opt.system
            chosen: editor.b.action
            onPicked: function (v) {
                editor.save("action", v);
            }
        }
        Note {
            visible: editor.kind === "system"
            text: H.system[editor.b.action][1]
        }
        Adjust {
            visible: editor.kind === "precision"
            title: "Steer strength (%)"
            path: "steering.precision_pct"
            lo: 1
        }
        Tag {
            text: "QUICK ASSIGN"
        }
        Flow {
            width: parent.width
            spacing: 7
            Repeater {
                model: ["Shift down", "Shift up", "Horn", "Lights", "Precision", "Clear"]
                Act {
                    text: modelData
                    size: 12
                    inset: 10
                    height: 32
                    onClicked: win.setVal(editor.bank + "." + editor.pin, [
                        {
                            type: "tap",
                            key: "q"
                        },
                        {
                            type: "tap",
                            key: "e"
                        },
                        {
                            type: "hold",
                            key: "h"
                        },
                        {
                            type: "toggle",
                            key: "l"
                        },
                        {
                            type: "precision"
                        },
                        {
                            type: "none"
                        }
                    ][index])
                }
            }
        }
        Note {
            text: "Shift uses Q / E, horn holds H and lights toggle L. Change the key above to match your game."
        }
        Act {
            visible: alt.checked && !!win.p.alternate[editor.pin]
            text: "Use main binding"
            hint: "Remove the alternate mapping for this switch."
            onClicked: {
                var bank = Object.assign({}, win.p.alternate);
                delete bank[editor.pin];
                win.setVal("alternate", bank);
            }
        }
    }
}
