import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: con
    property var ports: backend.ports()
    property string requested: "Auto"
    property bool manual: false
    property bool showExtras: true
    width: parent.width
    spacing: 12
    Row {
        spacing: 9
        Act {
            text: "Simulator"
            glyph: "play"
            selected: !!win.f.sim
            onClicked: win.source(true, "Auto")
        }
        Act {
            text: "Connect USB"
            objectName: "connect"
            glyph: "usb"
            primary: !win.f.sim && !win.f.controller
            onClicked: win.source(false, con.manual ? manualPort.text : con.requested)
        }
    }
    Note {
        text: "Auto checks USB serial ports for a Wheel Studio board. Choose a port first if other devices are connected."
    }
    RowLayout {
        width: parent.width
        spacing: 7
        Pick {
            Layout.fillWidth: true
            implicitWidth: 100
            visible: !con.manual
            model: con.ports
            chosen: con.requested
            hint: "Choose the Arduino port, then press Connect USB."
            onPicked: function (v) {
                con.requested = v;
            }
        }
        Entry {
            id: manualPort
            visible: con.manual
            Layout.fillWidth: true
            implicitWidth: 100
            placeholderText: "COM3"
            hint: "Enter a Windows COM port number, then Connect USB."
        }
        Act {
            text: con.manual ? "List" : "Manual"
            hint: "Switch between detected ports and manual entry."
            onClicked: con.manual = !con.manual
        }
        Act {
            glyph: "reset"
            hint: "Refresh the list of serial ports."
            onClicked: {
                con.ports = backend.ports();
                con.requested = "Auto";
                con.manual = false;
                win.tell((con.ports.length - 1) + " serial ports detected.");
            }
        }
    }
    Tag {
        visible: con.showExtras
        text: "OPTIONAL GAMEPAD INPUT"
    }
    RowLayout {
        visible: con.showExtras
        width: parent.width
        spacing: 8
        Pick {
            id: port
            Layout.fillWidth: true
            implicitWidth: 110
            model: ["1", "2", "3", "4"]
            labels: ["Slot 1", "Slot 2", "Slot 3", "Slot 4"]
            chosen: "1"
            onPicked: function (v) {
                chosen = v;
            }
        }
        Act {
            objectName: "gamepadSource"
            text: "Use gamepad"
            glyph: "gamepad"
            selected: !!win.f.controller
            onClicked: win.source(false, "XINPUT" + port.chosen)
        }
    }
    Note {
        visible: con.showExtras
        text: "Left stick steers. RT accelerates and LT brakes. Push the right stick down for handbrake or up for clutch. Try the Gamepad preset in Profiles."
    }
    Note {
        text: win.f.sim ? "Simulator is active. Real output stays off." : (win.f.status || "Searching") + "    " + (win.f.controller ? "" : win.f.firmware || "Waiting for a compatible board.")
        color: win.f.online ? win.accent : win.amber
    }
}
