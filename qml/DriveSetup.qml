import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H

Panel {
    id: setup
    property bool tiny: height < 530
    property bool slim: height < 680
    property int padding: tiny ? 14 : slim ? 18 : 24
    property bool missing: win.p.focus_only && !win.p.match_exe
    property bool device: !win.f.sim && !!win.f.online
    property bool loop: !!win.f.controller && win.info.needsPad && win.p.backend === "xbox"
    property bool noDriver: win.info.needsPad && (win.p.backend === "xbox" ? !win.f.driver : !!win.f.wheelIssue)
    property string target: win.p.match_exe || "Choose game"
    property string port: win.f.requested || "Auto"
    property string notice: {
        if (win.failed)
            return win.fault;
        if (win.f.paused)
            return "Press Resume to continue.";
        if (win.dropout)
            return "Simulated connection loss. Restore the signal to continue.";
        if (win.f.replay)
            return "Replaying in the simulator. No game input.";
        if (win.f.sim)
            return win.demo ? "Demo running. Drag the wheel to take over." : "Drag the wheel to test, or connect USB to drive.";
        if (!win.f.online)
            return win.f.controller ? "Waiting for " + port + ". Check your controller slot." : "Waiting for the wheel. Check USB and close Serial Monitor.";
        if (win.f.live)
            return win.f.gate ? win.f.issue || "Sending inputs to " + win.f.exe : "Switch to " + win.p.match_exe + " to start driving.";
        if (missing)
            return "Choose the game that should receive your inputs.";
        if (loop)
            return "Xbox input and output would conflict. Choose a keyboard mode or vJoy.";
        if (noDriver)
            return win.p.backend === "vjoy" ? win.f.wheelIssue : "Xbox driver not detected. Choose a keyboard or mouse mode, or check Settings.";
        if (win.info.warnings.length)
            return win.info.warnings[0];
        if (win.s.mode === "monitor")
            return "Steering is off. Choose another mode to steer.";
        return win.f.issue || "Ready. Confirm the controls, then focus your game.";
    }
    function advance() {
        if (win.f.live) {
            win.arm();
            return;
        }
        if (win.f.paused) {
            win.act("pause");
            return;
        }
        if (win.dropout) {
            win.resetInputs();
            return;
        }
        if (win.f.replay) {
            win.call("run", "stop");
            return;
        }
        if (win.f.sim) {
            win.source(false, "Auto");
            return;
        }
        if (!win.f.online) {
            devicePopup.open();
            return;
        }
        if (missing) {
            targetPopup.open();
            return;
        }
        if (loop || noDriver) {
            win.connectPage();
            return;
        }
        win.arm();
    }
    component Step: RowLayout {
        property string number
        property string title
        property bool ready: false
        property string detail
        property string note
        signal action
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            width: setup.tiny ? 21 : 25
            height: width
            radius: width / 2
            color: parent.ready ? Qt.alpha(win.accent, .16) : win.raised
            Txt {
                text: parent.parent.ready ? "✓" : parent.parent.number
                anchors.centerIn: parent
                color: parent.parent.ready ? win.accent : win.muted
                font.pixelSize: 12
                font.bold: true
            }
        }
        Txt {
            text: parent.title
            font.pixelSize: setup.slim ? 14 : 16
            font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        Act {
            text: parent.detail
            visible: !!text
            hint: parent.note
            quiet: true
            size: 12
            height: setup.tiny ? 23 : 29
            inset: 3
            onClicked: parent.action()
        }
    }
    component Rule: Rectangle {
        Layout.fillWidth: true
        height: 1
        color: win.line
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: setup.padding
        spacing: setup.tiny ? 5 : setup.slim ? 8 : 11
        RowLayout {
            Layout.fillWidth: true
            Txt {
                text: "Drive setup"
                font.pixelSize: setup.slim ? 20 : 24
                font.bold: true
                Layout.fillWidth: true
                font.letterSpacing: -.6
            }
            Act {
                objectName: "helpSetup"
                text: "Guide"
                glyph: "help"
                size: 12
                inset: 4
                quiet: true
                height: 29
                onClicked: win.page = 8
            }
        }
        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 16
        }
        Step {
            number: "1"
            title: "Steering wheel"
            ready: setup.device
            detail: "Options"
            note: "Choose a serial port or controller slot"
            onAction: devicePopup.open()
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 5
            Repeater {
                model: ["Simulator", "USB wheel"]
                Act {
                    objectName: "input" + index
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 60
                    height: setup.slim ? 35 : 41
                    text: modelData
                    inset: 3
                    size: setup.width < 340 ? 12 : 13
                    selected: index === (win.f.sim ? 0 : win.f.controller ? 2 : 1)
                    hint: index ? "Look for a Wheel Studio board on USB" : "Try the wheel without hardware"
                    glyph: index ? "usb" : "wheel"
                    onClicked: win.source(index === 0, "Auto")
                }
            }
        }
        Txt {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            visible: !setup.tiny
            text: win.f.sim ? "Simulator • No game input" : win.f.status || "Searching…"
            color: win.f.online ? win.muted : win.amber
            font.pixelSize: 12
        }
        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 20
        }
        Rule {}
        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 14
        }
        Step {
            number: "2"
            title: "Steering method"
            ready: win.s.mode !== "monitor"
            detail: "Tune"
            note: "Open all steering controls"
            onAction: win.page = 2
        }
        Pick {
            objectName: "driveMode"
            Layout.fillWidth: true
            implicitHeight: setup.slim ? 36 : 43
            model: win.steeringChoices
            chosen: win.s.mode
            labels: model.map(function (m) {
                return win.modeName(m);
            })
            onPicked: function (v) {
                win.chooseMode(v);
            }
            hint: "Choose what your game reads. For keyboard steering try Hold left or right."
        }
        RowLayout {
            Layout.fillWidth: true
            Txt {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: win.s.angle + "°   ·   " + (win.f.controller ? "Left stick" : win.s.mode === "paddles" ? "Switches" : win.s.source === "encoder" ? "Encoder" : win.s.source)
                color: win.muted
                font.pixelSize: 12
            }
            Act {
                objectName: "quickCalibrate"
                text: "Calibrate"
                size: 12
                inset: 6
                height: setup.tiny ? 24 : 30
                quiet: true
                glyph: "center"
                visible: !win.f.controller && win.s.mode !== "paddles"
                enabled: !!win.f.online && !win.f.replay
                onClicked: win.calibrate(true, 0)
            }
        }
        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 21
        }
        Rule {}
        Item {
            Layout.fillHeight: true
            Layout.maximumHeight: 14
        }
        Step {
            number: "3"
            title: "Game"
            ready: !!win.p.match_exe
            detail: "Profiles"
            note: "Set up a profile per game"
            onAction: win.page = 4
        }
        Button {
            id: gameChoice
            objectName: "quickGame"
            Layout.fillWidth: true
            Layout.preferredHeight: setup.slim ? 36 : 43
            hoverEnabled: true
            leftPadding: 12
            rightPadding: 32
            text: setup.target
            onClicked: targetPopup.open()
            background: Rectangle {
                radius: 10
                color: gameChoice.hovered ? win.edge : win.raised
                border.color: gameChoice.visualFocus ? win.accent : win.line
            }
            contentItem: Txt {
                text: gameChoice.text
                font.weight: Font.DemiBold
                font.pixelSize: 13
                elide: Text.ElideMiddle
            }
            Glyph {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                name: "next"
                width: 15
                height: 15
            }
        }
        Txt {
            visible: !setup.slim
            Layout.fillWidth: true
            text: win.p.focus_only ? "Only when the selected game has focus" : "Any window can receive controls"
            color: win.p.focus_only ? win.muted : win.amber
            font.pixelSize: 12
        }
        Item {
            Layout.fillHeight: true
        }
        Note {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: setup.notice
            font.pixelSize: setup.tiny ? 12 : 13
            color: win.failed || setup.loop || win.f.issue ? win.amber : win.muted
            maximumLineCount: setup.tiny ? 2 : 3
            elide: Text.ElideRight
        }
        Act {
            objectName: "nextDrive"
            Layout.fillWidth: true
            Layout.preferredHeight: setup.tiny ? 38 : setup.slim ? 43 : 50
            primary: true
            enabled: !win.failed
            tint: win.f.live ? win.red : win.accent
            glyph: win.f.live ? "stop" : win.f.sim ? "usb" : "arrow"
            text: win.f.live ? "Disarm controls" : win.f.paused ? "Resume" : win.dropout ? "Restore signal" : win.f.replay ? "Stop replay" : win.f.sim ? "Connect USB wheel" : !win.f.online ? "Check connection" : setup.missing ? "Choose game" : setup.loop || setup.noDriver ? "Output settings" : "Enable game input"
            size: 14
            onClicked: setup.advance()
        }
    }
    Popup {
        id: devicePopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        focus: true
        width: 460
        height: 366
        padding: 24
        background: Panel {}
        onAboutToShow: ports.model = backend.ports()
        Column {
            spacing: 14
            width: parent.width
            RowLayout {
                width: parent.width
                Heading {
                    text: "Connect a device"
                    Layout.fillWidth: true
                }
                Act {
                    text: "Close"
                    quiet: true
                    onClicked: devicePopup.close()
                }
            }
            Tag {
                text: "ARDUINO WHEEL"
            }
            RowLayout {
                width: parent.width
                Pick {
                    id: ports
                    objectName: "quickPort"
                    Layout.fillWidth: true
                    implicitWidth: 120
                    model: ["Auto"]
                    chosen: model.includes(setup.port) ? setup.port : "Auto"
                    onPicked: function (v) {
                        chosen = v;
                    }
                }
                Act {
                    glyph: "reset"
                    hint: "Refresh serial ports"
                    onClicked: {
                        ports.model = backend.ports();
                        ports.chosen = "Auto";
                    }
                }
                Act {
                    text: "Connect USB"
                    onClicked: {
                        win.source(false, ports.chosen);
                        devicePopup.close();
                    }
                }
            }
            Note {
                text: "Auto looks for Wheel Studio firmware on USB serial ports. Pick the exact port if other devices are connected."
            }
            Tag {
                text: "XINPUT GAMEPAD"
            }
            RowLayout {
                width: parent.width
                Pick {
                    id: slot
                    objectName: "quickSlot"
                    Layout.fillWidth: true
                    model: ["1", "2", "3", "4"]
                    labels: ["Slot 1", "Slot 2", "Slot 3", "Slot 4"]
                    chosen: win.f.controller ? setup.port.slice(-1) : "1"
                    onPicked: function (v) {
                        chosen = v;
                    }
                }
                Act {
                    text: "Use gamepad"
                    onClicked: {
                        win.source(false, "XINPUT" + slot.chosen);
                        devicePopup.close();
                    }
                }
            }
            Note {
                text: "Left stick steers. Choose the Gamepad preset in Profiles for keyboard output."
            }
        }
    }
    GamePicker {
        id: targetPopup
    }
}
