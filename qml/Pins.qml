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
        id: buttonMap
        Layout.preferredWidth: win.compact ? 314 : 394
        Layout.fillHeight: true
        margin: win.compact ? 15 : 20
        RowLayout {
            width: parent.width
            Heading {
                text: "Button map"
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
        RowLayout {
            width: parent.width
            spacing: 6
            Repeater {
                model: ["D5 – D12", "B9 – B16"]
                Act {
                    objectName: "bank" + index
                    text: modelData
                    Layout.fillWidth: true
                    selected: Math.floor(editor.bit / 8) === index
                    onClicked: if (!selected)
                        win.selectedPin = win.opt.pins[index * 8]
                    hint: index ? "Extra switches on the optional expander" : "Eight standard wheel switches"
                }
            }
        }
        Note {
            visible: editor.learning
            text: "Press any switch on your wheel to edit its assignment."
            color: win.accent
        }
        Column {
            width: parent.width
            spacing: 6
            Repeater {
                model: 8
                AbstractButton {
                    id: channel
                    property int bit: index + (editor.bit < 8 ? 0 : 8)
                    property string pin: win.opt.pins[bit]
                    property var binding: win.p[editor.bank][pin]
                    property bool active: win.selectedPin === pin
                    property bool lit: !!(win.f.mask & (1 << bit))
                    property string actionName: binding ? H.actions[binding.type][0] : alt.checked ? "Inherit" : "Unassigned"
                    objectName: "pin" + pin
                    text: pin + " " + actionName
                    width: parent.width
                    height: Math.max(39, Math.min(63, (buttonMap.height - 183) / 8))
                    hoverEnabled: true
                    padding: 0
                    background: Rectangle {
                        color: channel.lit ? Qt.alpha(win.green, .21) : channel.active ? Qt.alpha(win.accent, .105) : channel.hovered ? win.edge : win.raised
                        radius: 10
                        border.width: 1
                        border.color: channel.active || channel.visualFocus ? win.accent : channel.lit ? win.green : "transparent"
                        Behavior on color {
                            ColorAnimation {
                                duration: win.motion(110)
                            }
                        }
                    }
                    contentItem: RowLayout {
                        spacing: 10
                        Item {
                            width: 3
                        }
                        Rectangle {
                            width: 7
                            height: 7
                            radius: 4
                            color: channel.lit ? win.green : channel.active ? win.accent : win.muted
                            opacity: channel.lit || channel.active ? 1 : .45
                        }
                        Txt {
                            text: channel.pin
                            font.bold: true
                            font.pixelSize: 14
                            color: channel.active ? win.accent : win.ink
                            Layout.preferredWidth: 33
                        }
                        Txt {
                            text: win.f.controller && channel.bit < 14 ? win.friendly(win.opt.pad[channel.bit].toLowerCase()) : channel.actionName
                            Layout.minimumWidth: 0
                            Layout.fillWidth: true
                            color: win.muted
                            font.pixelSize: 12
                        }
                        Txt {
                            text: win.bindingFor(channel.pin, alt.checked)
                            Layout.maximumWidth: channel.width * .34
                            font.weight: Font.DemiBold
                            color: channel.active ? win.accent : win.ink
                            font.pixelSize: 13
                        }
                        Item {
                            width: 5
                        }
                    }
                    onClicked: {
                        win.selectedPin = pin;
                        editor.learning = false;
                        inspector.scrollHome();
                    }
                    Hint {
                        text: channel.pin + " · " + channel.actionName
                        visible: channel.hovered
                    }
                }
            }
        }
        Note {
            visible: editor.bit >= 8 && !win.f.controller
            text: "B9–B16 require the optional switch expander and WHEEL_EXPANDER enabled in the sketch."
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
    }
    Sheet {
        id: inspector
        Layout.fillWidth: true
        Layout.fillHeight: true
        RowLayout {
            width: parent.width
            Heading {
                text: editor.pin + "    ·    " + (win.f.mask & (1 << editor.bit) ? "Pressed" : "Released")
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
            text: "QUICK ASSIGN"
        }
        Flow {
            width: parent.width
            spacing: 7
            Repeater {
                model: ["Shift down · Q", "Shift up · E", "Horn · H", "Lights · L", "Precision", "Clear"]
                Act {
                    objectName: "quickBind" + index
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
