import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Button {
    id: b
    property bool primary: false
    property bool dismissed: false
    onHoveredChanged: if (!hovered)
        dismissed = false
    onPressed: dismissed = true
    property bool quiet: false
    property bool danger: false
    property bool selected: false
    property bool leftAlign: false
    property color tint: danger ? win.red : win.accent
    property string glyph: ""
    property string hint: win.tip(text)
    property int size: 13
    property int inset: 13
    readonly property color fg: primary ? win.contrast(tint) : (selected || danger ? tint : (quiet && !hovered ? win.muted : win.ink))
    Accessible.description: hint
    Accessible.name: text || hint
    implicitHeight: 37
    scale: down ? .96 : 1
    Behavior on scale {
        NumberAnimation {
            duration: win.motion(160)
            easing.type: Easing.OutBack
        }
    }
    implicitWidth: Math.max(36, row.implicitWidth + 2 * inset)
    hoverEnabled: true
    opacity: enabled ? 1 : .48
    padding: 0
    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
    contentItem: Item {
        Row {
            id: row
            anchors.verticalCenter: parent.verticalCenter
            x: b.leftAlign ? b.inset : Math.round((parent.width - width) * .5)
            spacing: 9
            Glyph {
                visible: b.glyph !== ""
                name: b.glyph
                tint: b.fg
                width: 17
                height: 17
                anchors.verticalCenter: parent.verticalCenter
            }
            Txt {
                visible: !!b.text
                text: b.text
                font.pixelSize: b.size
                font.weight: Font.DemiBold
                color: b.fg
            }
        }
    }
    background: Rectangle {
        radius: 10
        color: b.primary ? (b.down ? Qt.darker(b.tint, 1.15) : b.hovered ? Qt.lighter(b.tint, 1.09) : b.tint) : b.down ? win.edge : b.selected ? Qt.alpha(b.tint, b.hovered ? .19 : .115) : b.hovered ? win.edge : b.quiet ? "transparent" : b.danger ? Qt.alpha(win.red, .09) : win.raised
        border.color: b.visualFocus ? b.tint : b.primary || b.quiet || b.selected ? "transparent" : b.danger ? Qt.alpha(win.red, .28) : win.line
        Behavior on color {
            ColorAnimation {
                duration: win.motion(125)
            }
        }
    }
    Hint {
        visible: b.hovered && !!b.hint && !b.down && !b.dismissed
        text: b.hint
    }
}
