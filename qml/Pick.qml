import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ComboBox {
    id: ctl
    property var chosen
    property var labels: []
    property string hint: "Choose one option. Changes apply to the current profile."
    signal picked(string value)
    function nameFor(i) {
        if (!model || i < 0 || i >= model.length)
            return "Choose…";
        return labels[i] || win.friendly(String(model[i])) || "Unassigned";
    }
    currentIndex: model ? model.map(String).indexOf(String(chosen)) : -1
    onActivated: function (i) {
        picked(String(model[i]));
        currentIndex = Qt.binding(function () {
            return model ? model.map(String).indexOf(String(chosen)) : -1;
        });
    }
    implicitWidth: 182
    implicitHeight: 39
    hoverEnabled: true
    Accessible.description: hint
    leftPadding: 13
    rightPadding: 32
    contentItem: Txt {
        text: ctl.nameFor(ctl.currentIndex)
        font.weight: Font.DemiBold
        font.pixelSize: 13
    }
    indicator: Glyph {
        x: ctl.width - 28
        y: (ctl.height - height) / 2
        name: "down"
        tint: win.muted
        width: 16
        height: 16
    }
    background: Rectangle {
        color: ctl.hovered ? win.edge : win.raised
        border.color: ctl.activeFocus ? win.accent : win.line
        radius: 10
    }
    delegate: ItemDelegate {
        required property int index
        objectName: ctl.objectName + "_choice" + index
        width: ctl.popup.width - 12
        height: 36
        contentItem: Txt {
            text: ctl.nameFor(index)
            color: index === ctl.currentIndex ? win.accent : win.ink
            font.pixelSize: 13
        }
        background: Rectangle {
            radius: 6
            color: ctl.highlightedIndex === index ? win.edge : "transparent"
        }
        highlighted: ctl.highlightedIndex === index
    }
    popup: Popup {
        enter: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: win.motion(115)
            }
        }
        y: ctl.height + 4
        width: Math.max(ctl.width, 164)
        implicitHeight: Math.min(win.height - 70, 522, choices.contentHeight + 12)
        margins: 10
        padding: 6
        contentItem: ListView {
            id: choices
            clip: true
            model: ctl.popup.visible ? ctl.delegateModel : null
            currentIndex: ctl.highlightedIndex
            ScrollBar.vertical: ScrollBar {}
        }
        background: Panel {
            radius: 11
            border.color: win.edge
        }
    }
    Hint {
        visible: ctl.hovered && !ctl.popup.visible && !!ctl.hint
        text: ctl.hint
    }
}
