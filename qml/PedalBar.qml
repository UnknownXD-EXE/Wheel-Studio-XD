import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: bar
    property int slot: 0
    property var config: slot ? win.p.pedals[slot - 1] : win.p.handbrake
    property int channel: Number(config.input.slice(1))
    property real pct: (win.f.levels || [])[slot] || 0
    property color tone: win.tones[slot]
    property bool showPin: true
    implicitHeight: 48
    Row {
        spacing: 8
        Txt {
            text: win.pedalNames[bar.slot]
            font.pixelSize: win.compact ? 13 : 14
            font.weight: Font.DemiBold
        }
        Txt {
            visible: bar.showPin
            text: bar.config.input + "  /  " + (bar.config.mode === "off" ? "Monitor" : win.friendly(bar.config.mode))
            font.pixelSize: 12
            color: win.muted
        }
    }
    Txt {
        anchors.right: parent.right
        text: Math.round(bar.pct * 100) + "%"
        font.pixelSize: 13
        color: bar.tone
        font.bold: true
    }
    Rectangle {
        width: parent.width
        height: bar.height < 45 ? 7 : 12
        radius: 3
        y: bar.height < 45 ? 20 : 26
        color: win.raised
        Rectangle {
            width: parent.width * bar.pct
            height: parent.height
            radius: 3
            color: bar.tone
            Behavior on width {
                NumberAnimation {
                    duration: win.motion(55)
                }
            }
        }
        Repeater {
            model: 39
            Rectangle {
                x: Math.round((index + 1) * parent.width / 40)
                width: 2
                height: parent.height
                color: win.card
            }
        }
        Rectangle {
            visible: bar.config.mode === "hold" || bar.config.mode === "click"
            x: parent.width * bar.config.engage_pct / 100 - 1
            y: -3
            width: 2
            height: 14
            color: win.ink
            opacity: .68
            radius: 1
        }
        Rectangle {
            visible: win.sandbox && (drag.containsMouse || drag.pressed)
            x: (parent.width - 10) * bar.pct
            y: -2
            width: 12
            height: 12
            radius: 6
            color: win.ink
        }
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: win.sandbox ? Qt.SizeHorCursor : Qt.PointingHandCursor
        function setLevel(x) {
            var v = Math.min(1, Math.max(0, x / width));
            win.simVal(2 + bar.channel, bar.config.minimum + (bar.config.maximum - bar.config.minimum) * (bar.config.invert ? 1 - v : v));
        }
        onPressed: function (e) {
            if (win.sandbox)
                setLevel(e.x);
            else
                win.openPedal(bar.slot);
        }
        onPositionChanged: function (e) {
            if (pressed && win.sandbox)
                setLevel(e.x);
        }
        Hint {
            visible: drag.containsMouse && !drag.pressed
            text: win.sandbox ? "Drag to test " + win.pedalNames[bar.slot].toLowerCase() + " on " + bar.config.input + ". The white mark shows the engage point." : "Open calibration and mapping for this input."
        }
    }
}
