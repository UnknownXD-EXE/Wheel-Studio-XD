import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Slider {
    id: ctl
    property color tint: win.accent
    property bool centered: false
    property string hint: "Drag the handle or focus it and use the arrow keys."
    implicitHeight: 30
    hoverEnabled: true
    leftPadding: 8
    rightPadding: 8
    background: Rectangle {
        x: ctl.leftPadding
        y: Math.round(ctl.height / 2) - 3
        width: ctl.availableWidth
        height: 6
        radius: 3
        color: win.edge
        Rectangle {
            x: ctl.centered ? Math.min(.5, ctl.visualPosition) * parent.width : 0
            width: Math.abs(ctl.visualPosition - (ctl.centered ? .5 : 0)) * parent.width
            height: parent.height
            radius: 3
            color: ctl.tint
        }
    }
    handle: Rectangle {
        x: ctl.leftPadding + ctl.visualPosition * (ctl.availableWidth - width)
        y: Math.round((ctl.height - height) / 2)
        width: 16
        height: 16
        radius: 8
        color: ctl.pressed ? ctl.tint : win.ink
        border.color: ctl.visualFocus ? ctl.tint : win.base
        border.width: 2
    }
    Accessible.description: hint
    Hint {
        visible: ctl.hovered && !ctl.pressed && !!ctl.hint
        text: ctl.hint
    }
}
