import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: pedals
    property int slot: win.pedalSlot
    onSlotChanged: if (assignment) {
        assignment.scrollHome();
        travel.scrollHome();
    }
    property string path: slot ? "pedals." + (slot - 1) + "." : "handbrake."
    property var cfg: slot ? win.p.pedals[slot - 1] : win.p.handbrake
    property bool digital: ["click", "hold", "pad"].includes(cfg.mode)
    property bool continuous: ["combined", "analog", "pwm"].includes(cfg.mode)
    spacing: win.gap
    RowLayout {
        spacing: win.gap
        Layout.fillWidth: true
        Repeater {
            model: [1, 2, 3, 0]
            AbstractButton {
                id: pedal
                property bool active: pedals.slot === modelData
                property color tone: win.tones[modelData]
                property real level: (win.f.levels || [])[modelData] || 0
                property var binding: modelData ? win.p.pedals[modelData - 1] : win.p.handbrake
                text: win.pedalNames[modelData]
                hoverEnabled: true
                Layout.preferredHeight: win.compact ? 62 : 79
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 140
                padding: 0
                objectName: "pedal" + modelData
                onClicked: win.pedalSlot = modelData
                background: Rectangle {
                    color: pedal.active ? Qt.alpha(pedal.tone, .13) : pedal.hovered ? win.raised : win.card
                    radius: 14
                    border.color: pedal.active || pedal.visualFocus ? pedal.tone : win.line
                    Behavior on color {
                        ColorAnimation {
                            duration: win.motion(145)
                        }
                    }
                }
                contentItem: Item {
                    RowLayout {
                        x: 15
                        y: win.compact ? 8 : 13
                        width: parent.width - 30
                        Txt {
                            text: pedal.text
                            font.pixelSize: win.compact ? 14 : 16
                            font.weight: Font.DemiBold
                            Layout.fillWidth: true
                        }
                        Txt {
                            text: Math.round(pedal.level * 100) + "%"
                            color: pedal.tone
                            font.weight: Font.DemiBold
                        }
                    }
                    Txt {
                        x: 15
                        y: win.compact ? 28 : 37
                        color: win.muted
                        font.pixelSize: 12
                        text: pedal.binding.input + "   ·   " + (pedal.binding.mode === "off" ? "Monitor" : win.friendly(pedal.binding.mode))
                    }
                    Rectangle {
                        x: 15
                        width: parent.width - 30
                        height: 4
                        radius: 2
                        color: win.line
                        y: parent.height - (win.compact ? 12 : 17)
                        Rectangle {
                            width: parent.width * pedal.level
                            height: parent.height
                            radius: 2
                            color: pedal.tone
                            Behavior on width {
                                NumberAnimation {
                                    duration: win.motion(64)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: win.gap
        Sheet {
            id: assignment
            Layout.fillWidth: true
            Layout.fillHeight: true
            Heading {
                text: win.pedalNames[pedals.slot] + " mapping"
            }
            Flow {
                width: parent.width
                spacing: 7
                Repeater {
                    model: ["analog", "hold", "off"]
                    Act {
                        objectName: "pedalPreset" + index
                        text: ["Use axis", "Hold " + ["Space", "W", "S", "Shift"][pedals.slot], "Monitor only"][index]
                        size: 12
                        inset: 10
                        height: 33
                        hint: ["Map to an available analog axis", "Hold the suggested key above 55% travel", "Read this pedal without sending an action"][index]
                        selected: pedals.cfg.mode === modelData && (index !== 1 || pedals.cfg.key === ["space", "w", "s", "shiftleft"][pedals.slot])
                        onClicked: if (index === 1)
                            win.setVal(pedals.path.slice(0, -1), Object.assign({}, pedals.cfg, {
                                mode: "hold",
                                key: ["space", "w", "s", "shiftleft"][pedals.slot],
                                engage_pct: 55,
                                release_pct: 40
                            }))
                        else
                            win.call("mapPedal", [pedals.slot, modelData])
                    }
                }
            }
            Tag {
                text: "INPUT PIN AND ACTION"
            }
            Row {
                spacing: 10
                Pick {
                    model: ["A0", "A1", "A2", "A3"]
                    width: 90
                    chosen: pedals.cfg.input
                    hint: "Choose the physical analog pin the potentiometer uses."
                    onPicked: function (v) {
                        win.setVal(pedals.path + "input", v);
                    }
                }
                Pick {
                    objectName: "leverMode"
                    model: ["off", "click", "hold", "analog", "pwm", "pad", "combined"]
                    labels: ["Monitor only", "Tap a key", "Hold a key", "Analog axis", "Proportional key", "Pad button", "Combined axis"]
                    chosen: pedals.cfg.mode
                    hint: "Choose how this lever controls your game."
                    onPicked: function (v) {
                        win.call("mapPedal", [pedals.slot, v]);
                    }
                }
            }
            Note {
                text: ({
                        off: "The bar shows movement. Pick an action to send input.",
                        click: "Tap once when the lever reaches Engage. Return below Release to re-arm.",
                        hold: "Hold the selected key above Engage. Let go when the lever drops below Release.",
                        combined: "Map two pedals to the same axis in opposite directions. Their values subtract.",
                        pad: "Hold a controller button above the engage threshold.",
                        pwm: "Hold a key for a fraction of each cycle based on pedal travel. Full travel holds continuously.",
                        analog: "Send continuous pedal travel to an available axis. Bind it by pressing the pedal in your game."
                    })[pedals.cfg.mode]
            }
            Note {
                visible: !win.f.controller && win.s.source === pedals.cfg.input
                text: "This channel is also steering the wheel."
                color: win.amber
            }
            Pick {
                visible: pedals.cfg.mode === "pad"
                model: win.opt.pad
                chosen: pedals.cfg.pad
                onPicked: function (v) {
                    win.setVal(pedals.path + "pad", v);
                }
            }
            Adjust {
                visible: pedals.cfg.mode === "pwm"
                title: "Cycle length (ms)"
                path: pedals.path + "period_ms"
                lo: 20
                hi: 250
            }
            KeyPick {
                visible: ["pwm", "hold", "click"].includes(pedals.cfg.mode)
                val: pedals.cfg.key
                onSelected: function (k) {
                    win.setVal(pedals.path + "key", k);
                }
            }
            Adjust {
                visible: pedals.digital
                title: "Engage (%)"
                path: pedals.path + "engage_pct"
                lo: 1
            }
            Adjust {
                visible: pedals.cfg.mode === "click" && pedals.cfg.both_ends
                title: "Bottom end (%)"
                path: pedals.path + "low_end_pct"
                hi: 99
            }
            Adjust {
                visible: pedals.digital && (pedals.cfg.mode !== "click" || !pedals.cfg.both_ends)
                title: "Release (%)"
                path: pedals.path + "release_pct"
                hi: 99
            }
            Adjust {
                visible: pedals.cfg.mode === "click"
                title: "Tap length (ms)"
                path: pedals.path + "tap_ms"
                lo: 1
                hi: 1000
            }
            Toggle {
                visible: pedals.cfg.mode === "click" && !pedals.cfg.both_ends
                text: "Also tap on release"
                hint: "Send one more tap when the lever drops to the release threshold."
                checked: pedals.cfg.tap_on_release
                onClicked: win.setVal(pedals.path + "tap_on_release", checked)
            }
            Toggle {
                visible: pedals.cfg.mode === "click"
                text: "Tap at both ends"
                hint: "For toggle-style handbrakes. Trigger once at the top and again only at the bottom."
                checked: pedals.cfg.both_ends
                onClicked: win.setVal(pedals.path + "both_ends", checked)
            }
            Pick {
                visible: ["analog", "combined"].includes(pedals.cfg.mode)
                model: pedals.cfg.mode === "combined" ? win.opt.sticks : win.opt.axes
                labels: model.map(function (v) {
                    return win.axisName(v);
                })
                chosen: pedals.cfg.axis
                hint: "Use a trigger for a pedal. Choose an unused axis for each control."
                onPicked: function (v) {
                    win.setVal(pedals.path + "axis", v);
                }
            }
            Toggle {
                visible: pedals.cfg.mode === "combined"
                text: "Negative direction"
                checked: pedals.cfg.negative
                onClicked: win.setVal(pedals.path + "negative", checked)
            }
            Tag {
                text: "TRAVEL RESPONSE"
            }
            Adjust {
                title: "Deadzone (%)"
                path: pedals.path + "deadzone"
                hi: 99
            }
            Adjust {
                title: "Full travel (%)"
                path: pedals.path + "saturation"
                lo: 1
            }
            Adjust {
                title: "Smoothing (ms)"
                path: pedals.path + "smoothing_ms"
                hi: 500
            }
            Adjust {
                visible: pedals.continuous
                title: "Output curve"
                path: pedals.path + "curve"
                lo: .1
                hi: 5
                step: .05
                detailed: true
            }
        }
        Sheet {
            id: travel
            Layout.preferredWidth: win.compact ? 352 : Math.min(pedals.width * .414, 540)
            Layout.fillHeight: true
            Heading {
                text: "Live travel"
            }
            PedalBar {
                width: parent.width
                slot: pedals.slot
                height: 44
            }
            Note {
                text: win.f.sim ? "Drag the bar to test pedal travel." : "Release the lever before your first test."
            }
            Txt {
                text: "Raw reading   " + ((win.f.raw || {})[pedals.cfg.input] === undefined ? "—" : win.f.raw[pedals.cfg.input])
                color: win.accent
            }
            Note {
                text: "Last action   " + ((win.f.events || []).slice(-1).join("") || "Waiting for input")
            }
            Txt {
                visible: pedals.continuous
                color: win.green
                text: "Mapped output   " + Math.round(100 * Math.pow((win.f.levels || [])[pedals.slot] || 0, pedals.cfg.curve)) + "%"
            }
            Heading {
                text: "Calibration"
            }
            Note {
                text: "Record the released and fully pressed positions."
            }
            Act {
                objectName: "calibratePedal"
                text: "Calibrate"
                glyph: "center"
                primary: true
                onClicked: win.calibrate(false, pedals.slot)
            }
            Toggle {
                text: "Invert travel"
                hint: "Reverse the reading if it decreases as you press."
                checked: pedals.cfg.invert
                onClicked: win.setVal(pedals.path + "invert", checked)
            }
            Adjust {
                title: "Raw min"
                path: pedals.path + "minimum"
                hi: 1022
            }
            Adjust {
                title: "Raw max"
                path: pedals.path + "maximum"
                lo: 1
                hi: 1023
            }
            NoiseTest {
                slot: pedals.slot
            }
        }
    }
}
