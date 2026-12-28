import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Switch {
    id: ctl
    property string hint: win.tip(text)
    hoverEnabled: true
    implicitHeight: 36
    implicitWidth: txt.implicitWidth + 54
    leftPadding: 0
    rightPadding: 0
    opacity: enabled ? 1 : .52
    indicator: Rectangle {
        x: 0
        y: (ctl.height - height) / 2
        width: 36
        height: 21
        radius: 11
        color: ctl.checked ? win.accent : win.edge
        border.color: ctl.visualFocus ? win.ink : "transparent"
        Rectangle {
            width: 15
            height: 15
            radius: 8
            y: 3
            x: ctl.checked ? 18 : 3
            color: ctl.checked ? win.contrast(win.accent) : win.muted
            Behavior on x {
                NumberAnimation {
                    duration: win.motion(130)
                }
            }
        }
    }
    contentItem: Txt {
        id: txt
        text: ctl.text
        leftPadding: 46
        font.pixelSize: 13
        font.weight: Font.Medium
    }
    Accessible.description: hint
    Hint {
        visible: ctl.hovered && !!ctl.hint
        text: ctl.hint
    }
}
