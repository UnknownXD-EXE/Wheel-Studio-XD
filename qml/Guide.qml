import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H

RowLayout {
    id: guide
    spacing: win.gap
    property var steps: ["Connect your wheel", "Set up steering", "Test the pedals", "Choose a game", "Save and drive"]
    property int stage: win.guideStep
    Sheet {
        Layout.preferredWidth: win.compact ? 244 : 300
        Layout.fillHeight: true
        Heading {
            text: "First drive"
        }
        Note {
            text: "Follow these five steps. You can leave the guide and return at any time."
        }
        Repeater {
            model: guide.steps
            Act {
                width: parent.width
                leftAlign: true
                quiet: true
                selected: guide.stage === index
                text: (index + 1) + "    " + modelData
                hint: "Go to step " + (index + 1) + " to " + modelData.toLowerCase() + "."
                onClicked: win.guideStep = index
            }
        }
        Tag {
            text: "QUICK STOP"
        }
        Note {
            text: "Release all" + win.key("panic") + " clears held controls and pauses output immediately."
        }
    }
    Sheet {
        id: details
        Layout.fillWidth: true
        Layout.fillHeight: true
        Rectangle {
            width: parent.width
            height: 5
            radius: 3
            color: win.raised
            Rectangle {
                height: 5
                radius: 3
                color: win.accent
                width: parent.width * (guide.stage + 1) / 5
                Behavior on width {
                    NumberAnimation {
                        duration: win.motion(250)
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
        Tag {
            text: "STEP " + (guide.stage + 1) + " OF 5"
            color: win.accent
        }
        Heading {
            text: guide.steps[guide.stage]
            font.pixelSize: 22
        }
        Column {
            visible: guide.stage === 0
            width: parent.width
            spacing: 12
            Note {
                text: "For a test run, stay in Simulator. For USB, upload the WheelStudio sketch to your board and close Serial Monitor."
            }
            Connection {
                showExtras: false
            }
        }
        Column {
            visible: guide.stage === 1
            width: parent.width
            spacing: 12
            Note {
                text: "Choose Wheel axis for games with wheel bindings. Mouse and keyboard steering also work without a driver."
            }
            Pick {
                width: parent.width
                model: win.steeringChoices
                labels: model.map(function (k) {
                    return win.modeName(k);
                })
                chosen: win.s.mode
                onPicked: function (v) {
                    win.chooseMode(v);
                }
            }
            Note {
                text: H.modes[win.s.mode][1]
            }
            Row {
                spacing: 12
                RaceWheel {
                    width: 105
                    height: 105
                    degrees: win.f.angle || 0
                }
                Column {
                    spacing: 6
                    Heading {
                        text: Math.round(win.f.angle || 0) + "°"
                    }
                    Txt {
                        text: win.s.angle + "° total travel"
                        color: win.muted
                    }
                    Act {
                        visible: !win.f.controller && win.s.mode !== "paddles"
                        text: "Calibrate"
                        glyph: "center"
                        onClicked: win.calibrate(true, 0)
                    }
                }
            }
            Note {
                visible: !win.f.controller && win.s.mode !== "paddles"
                text: "Select total travel, then record full left, full right and straight. Press Center" + win.key("recenter") + " whenever the physical center drifts."
            }
        }
        Column {
            visible: guide.stage === 2
            width: parent.width
            spacing: 10
            Note {
                text: "Select a lever. Record its released and fully pressed positions, then assign its action in Pedals."
            }
            Pick {
                model: win.pedalNames
                labels: win.pedalNames
                chosen: win.pedalNames[win.pedalSlot]
                onPicked: win.pedalSlot = currentIndex
            }
            PedalBar {
                width: parent.width
                slot: win.pedalSlot
                height: 42
            }
            Row {
                spacing: 8
                Act {
                    text: "Calibrate"
                    onClicked: win.calibrate(false, win.pedalSlot)
                }
                Act {
                    text: "Edit action"
                    hint: "Open the selected lever’s mapping and thresholds."
                    onClicked: win.page = 3
                }
            }
            Note {
                text: "Unused pedals start in monitor mode. A newly connected lever must cross its threshold before a key is sent."
            }
        }
        Column {
            visible: guide.stage === 3
            width: parent.width
            spacing: 13
            Note {
                text: "Skip this step for a simulator test. For real driving, select the game that should receive input."
            }
            GameTarget {}
        }
        Column {
            visible: guide.stage === 4
            width: parent.width
            spacing: 12
            Note {
                text: win.f.sim ? "Save this profile and try the demo on Drive. To play, connect a board in the first step." : "Save first. Arm only when you’re ready, focus the game and press Center. Test that switching away releases any held key."
            }
            Row {
                spacing: 9
                Act {
                    text: "Save changes"
                    glyph: "save"
                    onClicked: win.call("save")
                }
                Act {
                    text: "Drive"
                    hint: "Open the live monitors and simulator controls."
                    onClicked: win.page = 0
                }
            }
            OutputSetup {
                visible: !win.f.sim
            }
        }
        Row {
            spacing: 9
            Act {
                visible: guide.stage > 0
                text: "Back"
                hint: "Return to the previous setup step."
                onClicked: win.guideStep--
            }
            Act {
                objectName: "guideNext"
                visible: guide.stage < 4
                text: "Next"
                primary: true
                glyph: "arrow"
                hint: "Continue to the next step. You can revisit this one later."
                onClicked: win.guideStep++
            }
        }
        Connections {
            target: win
            function onGuideStepChanged() {
                details.scrollHome();
            }
        }
    }
}
