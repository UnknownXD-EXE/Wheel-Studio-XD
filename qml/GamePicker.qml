import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: targetPopup
    parent: Overlay.overlay
    anchors.centerIn: parent
    modal: true
    focus: true
    width: 482
    height: 424
    padding: 24
    background: Panel {}
    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: win.motion(155)
        }
        NumberAnimation {
            property: "scale"
            from: .95
            to: 1
            duration: win.motion(210)
            easing.type: Easing.OutCubic
        }
    }
    onAboutToShow: {
        executables.model = backend.games();
        typed.text = win.p.match_exe;
    }
    onClosed: executables.model = []
    function use(name) {
        if (!name.trim()) {
            typed.forceActiveFocus();
            return;
        }
        if (win.setVal("match_exe", name.trim())) {
            close();
            win.tell("Game selected. Save to remember it.");
        }
    }
    Column {
        width: parent.width
        spacing: 12
        RowLayout {
            width: parent.width
            Heading {
                text: "Choose a game"
                Layout.fillWidth: true
            }
            Act {
                text: "Close"
                quiet: true
                onClicked: targetPopup.close()
            }
        }
        Note {
            text: "Choose a running game or browse to its .exe. Select the game itself instead of a launcher."
        }
        RowLayout {
            width: parent.width
            Tag {
                text: "OPEN WINDOWS"
                Layout.fillWidth: true
            }
            Act {
                text: "Refresh"
                quiet: true
                glyph: "reset"
                height: 28
                onClicked: executables.model = backend.games()
            }
        }
        ListView {
            id: executables
            width: parent.width
            height: 135
            clip: true
            spacing: 4
            delegate: Act {
                width: executables.width - 12
                text: modelData.length > 46 ? modelData.slice(0, 24) + "…" + modelData.slice(-20) : modelData
                hint: modelData
                leftAlign: true
                selected: modelData === win.p.match_exe
                onClicked: targetPopup.use(modelData)
            }
            ScrollBar.vertical: ScrollBar {}
            Note {
                visible: !executables.count
                text: "No game windows found. Browse or enter the filename below."
            }
        }
        RowLayout {
            width: parent.width
            Entry {
                id: typed
                objectName: "quickExe"
                Layout.fillWidth: true
                placeholderText: "Game.exe"
                onAccepted: targetPopup.use(text)
            }
            Act {
                objectName: "applyExe"
                text: "Apply"
                enabled: !!typed.text.trim()
                primary: true
                onClicked: targetPopup.use(typed.text)
            }
        }
        Act {
            text: "Browse for game…"
            glyph: "profile"
            width: parent.width
            onClicked: if (win.call("browseGame"))
                targetPopup.close()
        }
    }
}
