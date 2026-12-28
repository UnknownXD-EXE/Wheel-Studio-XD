import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: target
    width: parent.width
    spacing: 10
    GamePicker {
        id: picker
    }
    Tag {
        text: "GAME EXECUTABLE"
    }
    RowLayout {
        width: parent.width
        Txt {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: win.p.match_exe || "No game selected"
            elide: Text.ElideMiddle
            color: win.p.match_exe ? win.ink : win.muted
        }
        Act {
            objectName: "gameName"
            text: win.p.match_exe ? "Change" : "Choose game"
            primary: true
            hint: "Select a running game, browse for its executable or enter the file name."
            onClicked: picker.open()
        }
        Act {
            visible: !!win.p.match_exe
            text: "Clear"
            quiet: true
            onClicked: win.setVal("match_exe", "")
        }
    }
    Toggle {
        text: "Only send while this game has focus"
        hint: "Block other windows from receiving game controls. Keep this on for everyday use."
        checked: win.p.focus_only
        onClicked: win.setVal("focus_only", checked)
    }
    Note {
        visible: !win.p.focus_only
        text: "Other windows may receive simulated keys and pointer input."
        color: win.amber
    }
    Toggle {
        text: "Switch to this profile automatically"
        hint: "Select this profile when the matching game gains focus and USB mode is active."
        checked: win.p.auto_switch
        onClicked: win.setVal("auto_switch", checked)
    }
}
