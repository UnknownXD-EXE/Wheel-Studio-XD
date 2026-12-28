import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Row {
    id: kp
    property string val
    property bool compact: false
    signal selected(string key)
    spacing: 7
    Act {
        objectName: "keyPick"
        text: win.friendly(kp.val)
        glyph: kp.compact ? "" : "key"
        width: kp.compact ? 112 : 144
        hint: "Select a key by name. Search for Ctrl, Shift or Alt to find a modifier."
        onClicked: {
            filter.clear();
            popup.open();
            filter.forceActiveFocus();
        }
    }
    Act {
        text: "Capture"
        visible: !kp.compact
        onClicked: {
            win.captureTarget = kp;
            win.captureOpen = true;
        }
    }
    Popup {
        id: popup
        width: 354
        height: Math.min(410, win.height - 70)
        padding: 18
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        focus: true
        background: Panel {}
        Column {
            spacing: 10
            width: parent.width
            RowLayout {
                width: parent.width
                Heading {
                    text: "Choose a key"
                    Layout.fillWidth: true
                }
                Act {
                    text: "Close"
                    height: 30
                    quiet: true
                    onClicked: popup.close()
                }
            }
            Entry {
                id: filter
                width: parent.width
                placeholderText: "Search keys and modifiers"
                hint: "Type a key name, such as Shift or Space. Press Enter to select the first match."
                onAccepted: if (keys.count) {
                    kp.selected(keys.model[0]);
                    popup.close();
                }
            }
            ListView {
                id: keys
                width: parent.width
                height: popup.height - 142
                clip: true
                model: win.opt.keys.filter(function (k) {
                    return (k + " " + win.friendly(k)).toLowerCase().indexOf(filter.text.toLowerCase()) >= 0;
                })
                delegate: Act {
                    width: keys.width - 10
                    height: 34
                    text: win.friendly(modelData)
                    leftAlign: true
                    selected: kp.val === modelData
                    quiet: true
                    hint: "Assign " + win.friendly(modelData) + " to this action."
                    onClicked: {
                        kp.selected(modelData);
                        popup.close();
                    }
                }
                ScrollBar.vertical: ScrollBar {}
                Txt {
                    visible: !keys.count
                    text: "No matching key"
                    color: win.muted
                }
            }
        }
    }
}
