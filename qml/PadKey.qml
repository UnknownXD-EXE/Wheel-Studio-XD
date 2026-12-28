import QtQuick
import QtQuick.Controls

AbstractButton {
    id: sw
    scale: lit ? .93 : 1
    Behavior on scale {
        NumberAnimation {
            duration: win.motion(140)
            easing.type: Easing.OutBack
        }
    }
    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
    property int bit: 0
    property string pin: win.opt.pins[bit]
    property var skin: win.p.theme.skins[pin] || ({})
    property color hue: skin.color || win.accent
    property bool lit: !!(win.f.mask & (1 << bit)) || down
    property string label: win.bindingFor(pin)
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
