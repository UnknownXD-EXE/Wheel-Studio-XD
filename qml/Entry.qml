import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

TextField {
    id: ctl
    property string hint: placeholderText || "Edit this value and press Enter to apply."
    implicitHeight: 39
    implicitWidth: 168
    color: win.ink
    placeholderTextColor: win.muted
    selectByMouse: true
    leftPadding: 12
    rightPadding: 10
    font.pixelSize: 14
    hoverEnabled: true
    Accessible.description: hint
    background: Rectangle {
        color: win.base
        radius: 8
        border.color: ctl.activeFocus ? win.accent : win.line
    }
    Hint {
        visible: ctl.hovered && !ctl.activeFocus && !!ctl.hint
        text: ctl.hint
    }
}
