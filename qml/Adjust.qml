import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: adj
    property string title
    property string path
    property string hint: win.explain(path.split(".").pop())
    property real lo: 0
    property real hi: 100
    property real step: 1
    property real current: path ? Number(win.get(path)) : 0
    property int digits: step < .1 ? 2 : step < 1 ? 1 : 0
    property bool detailed: false
    width: parent.width
    RowLayout {
        width: parent.width
        spacing: 9
        Txt {
            text: adj.title
            Layout.preferredWidth: Math.min(152, adj.width * .37)
            font.pixelSize: 13
            HoverHandler {
                id: infoHover
            }
            Hint {
                visible: infoHover.hovered
                text: adj.hint
            }
        }
        Track {
            id: slider
            Layout.fillWidth: true
            Layout.minimumWidth: 50
            Layout.preferredWidth: 115
            from: adj.lo
            to: adj.hi
            stepSize: adj.step
            hint: adj.hint
            value: adj.current
            onMoved: if (!throttle.running)
                throttle.start()
            Timer {
                id: throttle
                interval: 36
                onTriggered: if (Math.abs(adj.current - slider.value) > .00001)
                    win.setVal(adj.path, Number(slider.value.toFixed(adj.digits)))
            }
        }
        Entry {
            id: num
            Layout.preferredWidth: 78
            implicitHeight: 34
            horizontalAlignment: TextInput.AlignHCenter
            hint: adj.hint + "  Range " + adj.lo + " to " + (adj.path === "steering.counts_per_turn" ? 100000 : adj.hi) + "."
            text: (slider.pressed ? slider.value : adj.current).toFixed(adj.digits)
            onEditingFinished: {
                if (!text.trim() || !isFinite(Number(text)))
                    win.tell("Enter a number for " + adj.title + ".");
                else if (Number(text) !== Number(adj.current.toFixed(adj.digits)))
                    win.setVal(adj.path, Number(text));
                text = Qt.binding(function () {
                    return (slider.pressed ? slider.value : adj.current).toFixed(adj.digits);
                });
            }
        }
    }
    Note {
        visible: adj.detailed
        text: adj.hint
        font.pixelSize: 12
    }
}
