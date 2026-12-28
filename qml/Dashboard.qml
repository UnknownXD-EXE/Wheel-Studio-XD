import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

ColumnLayout {
    id: dash
    spacing: win.gap
    property bool tight: height < 540
    property int margin: win.compact ? 14 : 21
    property int head: dash.tight ? 38 : win.compact ? 46 : 56
    property bool expanded: false
    Practice {
        id: practice
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Act {
            glyph: win.f.sim ? "gamepad" : win.f.controller ? "gamepad" : "usb"
            text: win.f.sim ? "Simulator" : win.f.status || "Connecting"
            Layout.maximumWidth: 210
            hint: "Choose your device"
            onClicked: win.connectPage()
        }
        Txt {
            visible: !win.compact
            Layout.minimumWidth: 0
            text: win.f.sim ? "Drag the wheel or pedals." : win.f.firmware || "XInput"
            color: win.muted
            font.pixelSize: 13
            Layout.fillWidth: true
        }
        Item {
            visible: win.compact
            Layout.fillWidth: true
        }
        Act {
            objectName: "keyboardPractice"
            visible: win.sandbox
            enabled: !win.f.paused
            glyph: "key"
            text: win.compact ? "" : "Practice"
            hint: "Drive with keyboard controls in the simulator."
            onClicked: {
                win.stopDemo();
                practice.open();
            }
        }
        Act {
            visible: win.sandbox
            glyph: "reset"
            hint: "Reset simulator inputs"
            onClicked: win.resetInputs()
        }
        Act {
            objectName: "demo"
            visible: win.sandbox
            enabled: !win.f.paused
            glyph: win.demo ? "stop" : "play"
            text: win.demo ? "Stop demo" : "Run demo"
            selected: win.demo
            hint: "Simulate a drive with the current mappings."
            onClicked: if (win.demo)
                win.stopDemo()
            else
                win.demo = true
        }
        Act {
            objectName: "captureRun"
            enabled: !!win.f.online && !win.f.replay
            glyph: win.f.recording ? "stop" : "record"
            danger: !!win.f.recording
            text: win.f.recording ? "Stop recording" : "Record"
            hint: "Capture up to two minutes. Replay or export in Diagnostics."
            onClicked: {
                win.call("run", win.f.recording ? "stop" : "record");
                if (win.f.recording)
                    win.tell("Run saved in memory. Open Diagnostics to replay or export.");
            }
        }
        Act {
            text: win.f.sim ? "Setup guide" : win.f.live ? "Disarm" : "Arm outputs"
            glyph: win.f.sim ? "arrow" : win.f.live ? "stop" : "play"
            primary: true
            enabled: !!win.f.sim || !!win.f.online
            onClicked: if (win.f.sim)
                win.page = 8
            else
                win.arm()
        }
    }
    Flickable {
        id: view
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, win.compact ? 415 : 500)
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        Repeater {
            model: win.p.theme.layout
            Panel {
                id: card
                property int split: Math.round((view.width - win.gap) * .535)
                property int high: Math.round((view.contentHeight - win.gap) * .565)
                x: index % 2 ? split + win.gap : 0
                y: index < 2 ? 0 : high + win.gap
                width: index % 2 ? view.width - split - win.gap : split
                height: index < 2 ? high : view.contentHeight - high - win.gap
                clip: true
                RowLayout {
                    x: dash.margin
                    width: parent.width - 2 * x
                    height: dash.head
                    spacing: 10
                    Glyph {
                        name: ({
                                Wheel: "wheel",
                                Switches: "pin",
                                Pedals: "pedals",
                                Output: "pulse"
                            })[modelData]
                        tint: win.accent
                        width: 20
                        height: 20
                    }
                    Heading {
                        text: ({
                                Wheel: "Steering",
                                Switches: "Switch panel",
                                Pedals: "Pedal travel",
                                Output: "Live telemetry"
                            })[modelData]
                        Layout.fillWidth: true
                        font.pixelSize: win.compact ? 15 : 17
                    }
                    Act {
                        visible: modelData === "Switches"
                        text: dash.expanded ? "D5 – D12" : "B9 – B16"
                        quiet: true
                        size: 12
                        inset: 5
                        height: 28
                        onClicked: dash.expanded = !dash.expanded
                    }
                    Act {
                        text: win.compact ? "" : ({
                                Wheel: "Tune",
                                Pedals: "Configure",
                                Switches: "Map buttons",
                                Output: "Diagnostics"
                            })[modelData]
                        glyph: "next"
                        size: 12
                        quiet: true
                        inset: 4
                        height: 28
                        hint: "Open settings"
                        onClicked: win.page = ({
                                Wheel: 2,
                                Switches: 1,
                                Pedals: 3,
                                Output: 6
                            })[modelData]
                    }
                }
                Rectangle {
                    x: 1
                    y: dash.head
                    width: parent.width - 2
                    height: 1
                    color: win.line
                }
                Loader {
                    x: dash.margin
                    y: dash.head + 1
                    width: parent.width - 2 * x
                    height: parent.height - y
                    sourceComponent: ({
                            Wheel: steering,
                            Pedals: travel,
                            Switches: switches,
                            Output: monitor
                        })[modelData]
                }
            }
        }
    }
    Component {
        id: steering
        Item {
            id: wheelArea
            property bool small: height < 215 || width < 425
            Item {
                id: gauge
                width: Math.min(parent.width * .64, parent.height - 6)
                height: width
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.left
                anchors.horizontalCenterOffset: parent.width * .305
                Canvas {
                    anchors.fill: parent
                    property color tone: win.accent
                    property color ticks: win.muted
                    onToneChanged: requestPaint()
                    onTicksChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d"), r = width / 2;
                        if (r <= 0)
                            return;
                        c.reset();
                        c.translate(r, r);
                        var g = c.createRadialGradient(0, 0, 0, 0, 0, r);
                        g.addColorStop(0, Qt.alpha(tone, .18));
                        g.addColorStop(1, Qt.alpha(tone, 0));
                        c.fillStyle = g;
                        c.fillRect(-r, -r, width, height);
                        for (var i = -50; i <= 50; i++) {
                            c.save();
                            c.rotate(i * Math.PI / 60);
                            c.fillStyle = i === 0 ? tone : Qt.alpha(ticks, i % 5 === 0 ? .85 : .4);
                            c.fillRect(i === 0 ? -1.5 : -.75, -r * .97, i === 0 ? 3 : 1.5, r * (i % 5 === 0 ? .07 : .03));
                            c.restore();
                        }
                    }
                }
                Wheel {
                    width: parent.width * .84
                    height: width
                    anchors.centerIn: parent
                    degrees: win.f.angle || 0
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: win.sandbox && win.s.mode !== "paddles"
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real startX
                    property real origin
                    onPressed: function (e) {
                        startX = e.x;
                        origin = win.f.inputX || 0;
                    }
                    onPositionChanged: function (e) {
                        if (pressed)
                            win.steerSim(Math.max(-1, Math.min(1, origin + 2 * (e.x - startX) / width)) * win.s.full_lock_counts);
                    }
                    onDoubleClicked: win.steerSim(0)
                    onWheel: function (e) {
                        win.steerSim(Math.max(-1, Math.min(1, (win.f.inputX || 0) + e.angleDelta.y / 2400)) * win.s.full_lock_counts);
                    }
                    Hint {
                        visible: parent.containsMouse && !parent.pressed
                        text: "Drag horizontally or scroll to turn. Double-click to return to zero."
                    }
                }
            }
            Column {
                x: parent.width * .645
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                spacing: wheelArea.small ? 3 : 9
                Tag {
                    text: "WHEEL ANGLE"
                    font.pixelSize: wheelArea.small ? 9 : 11
                }
                Txt {
                    width: parent.width
                    text: Math.round(win.f.angle || 0) + "°"
                    font.pixelSize: Math.min(parent.width * .34, wheelArea.small ? 36 : 60)
                    font.weight: Font.Bold
                    font.letterSpacing: -2
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 20
                }
                Txt {
                    width: parent.width
                    text: win.f.precision ? "Precision" : win.friendly(win.s.mode)
                    color: win.accent
                    font.weight: Font.DemiBold
                    font.pixelSize: win.compact ? 12 : 14
                }
                Txt {
                    width: parent.width
                    text: win.s.angle + "° range"
                    color: win.muted
                    font.pixelSize: 12
                }
                Item {
                    width: 1
                    height: wheelArea.small ? 0 : 2
                }
                Act {
                    visible: win.s.mode !== "paddles"
                    glyph: "center"
                    text: "Center"
                    height: wheelArea.small ? 29 : 35
                    size: 12
                    onClicked: win.act("recenter")
                }
                Row {
                    visible: win.s.mode === "paddles"
                    spacing: 4
                    Repeater {
                        model: [win.s.left_pin, win.s.right_pin]
                        Act {
                            text: modelData
                            inset: 6
                            height: 29
                            enabled: win.sandbox
                            onPressed: win.pinSim(win.opt.pins.indexOf(modelData), true)
                            onReleased: win.pinSim(win.opt.pins.indexOf(modelData), false)
                            onCanceled: win.pinSim(win.opt.pins.indexOf(modelData), false)
                        }
                    }
                }
            }
        }
    }
    Component {
        id: travel
        Column {
            topPadding: Math.min(20, height * .055)
            Repeater {
                model: [1, 2, 3, 0]
                PedalBar {
                    width: parent.width
                    height: (parent.height - parent.topPadding) / 4
                    slot: modelData
                }
            }
        }
    }
    Component {
        id: switches
        Grid {
            id: bank
            columns: 4
            spacing: win.compact ? 7 : 11
            topPadding: Math.min(dash.margin, height * .09)
            Repeater {
                model: 8
                AbstractButton {
                    id: sw
                    property int bit: index + (dash.expanded ? 8 : 0)
                    property string pin: win.opt.pins[bit]
                    property var skin: win.p.theme.skins[pin] || ({})
                    property color hue: skin.color || win.accent
                    property bool lit: !!(win.f.mask & (1 << bit)) || down
                    property string label: win.bindingFor(pin)
                    width: (bank.width - 3 * bank.spacing) / 4
                    height: (bank.height - 2 * bank.topPadding - bank.spacing) / 2
                    objectName: "pad" + pin
                    hoverEnabled: true
                    Accessible.name: pin + " " + label
                    onPressed: if (win.sandbox)
                        win.pinSim(bit, true)
                    onReleased: if (win.sandbox)
                        win.pinSim(bit, false)
                    onCanceled: if (win.sandbox)
                        win.pinSim(bit, false)
                    onClicked: if (!win.sandbox)
                        win.editPin(pin)
                    onPressAndHold: if (!win.sandbox)
                        win.editPin(pin)
                    background: Rectangle {
                        radius: sw.skin.shape === "square" ? 0 : sw.skin.shape === "circle" ? height / 2 : 8
                        color: sw.lit ? Qt.alpha(sw.hue, .19) : sw.hovered ? win.edge : win.raised
                        border.color: sw.lit || sw.visualFocus ? sw.hue : win.line
                        Behavior on color {
                            ColorAnimation {
                                duration: win.motion(85)
                            }
                        }
                    }
                    contentItem: Column {
                        spacing: sw.height < 58 ? 1 : 6
                        topPadding: Math.max(0, (sw.height - 34 - spacing) / 2)
                        Txt {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: (sw.skin.icon || "") + " " + (sw.skin.label || sw.pin)
                            font.family: "Consolas"
                            font.pixelSize: 12
                            color: sw.lit ? sw.hue : win.muted
                        }
                        Txt {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: sw.label === "Unassigned" ? "—" : sw.label
                            font.pixelSize: sw.width < 100 ? 12 : 14
                            font.weight: Font.DemiBold
                            color: sw.lit ? sw.hue : sw.label === "Unassigned" ? win.muted : win.ink
                        }
                    }
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: win.editPin(sw.pin)
                    }
                    Hint {
                        visible: sw.hovered && !sw.down
                        text: win.buttonHint(sw.pin) + " Right-click to edit."
                    }
                }
            }
        }
    }
    Component {
        id: monitor
        Scope {}
    }
}
