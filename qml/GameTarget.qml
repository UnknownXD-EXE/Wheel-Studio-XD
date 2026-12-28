import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: target
    width: parent.width
    spacing: 10
    Tag {
        text: "GAME EXECUTABLE"
    }
    RowLayout {
        width: parent.width
        spacing: 8
        Entry {
            id: game
            objectName: "gameName"
            Layout.fillWidth: true
            implicitWidth: 100
            text: win.p.match_exe
            placeholderText: "ExampleGame.exe"
            hint: "Enter the process filename with .exe, or click Browse."
            onAccepted: target.apply()
        }
        Act {
            text: "Browse"
            hint: "Choose the game’s .exe file. Only its filename is saved."
            onClicked: win.call("browseGame")
        }
        Act {
            text: "Apply"
            hint: "Use the game filename you entered."
            primary: game.text.trim() !== win.p.match_exe
            onClicked: target.apply()
        }
    }
    function apply() {
        if (win.setVal("match_exe", game.text.trim()))
            win.tell("Game target updated");
    }
    Note {
        text: win.p.match_exe ? "Current target   " + win.p.match_exe : "Choose the game’s actual .exe, not a shortcut or launcher."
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
