import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H

ColumnLayout {
    id: settings
    property int tab: win.settingsTab
    spacing: win.gap
    Row {
        spacing: 7
        Repeater {
            model: ["Connection", "Shortcuts", "Application"]
            Act {
                objectName: "tab" + index
                text: modelData
                selected: settings.tab === index
                hint: ["Select USB or simulation, then choose your output.", "Map physical pins and global keyboard shortcuts to commands.", "Change Windows privileges or stop the application."][index]
                onClicked: win.settingsTab = index
            }
        }
    }
    RowLayout {
        visible: settings.tab === 0
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: win.gap
        Sheet {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Heading {
                text: "Input source"
            }
            Connection {}
            Tag {
                text: "FIRST CONNECTION"
            }
            Note {
                text: "Upload the WheelStudio sketch, close Arduino Serial Monitor and connect USB. Use the setup guide to calibrate before driving."
            }
            Act {
                text: "Setup guide"
                glyph: "arrow"
                onClicked: win.page = 8
            }
        }
        Sheet {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Heading {
                text: "Game output"
            }
            Note {
                text: win.p.focus_only ? "Target game   " + (win.p.match_exe || "Choose a game in Profiles") : "Focus protection is off."
                color: win.p.focus_only ? win.accent : win.amber
            }
            Act {
                text: "Choose game"
                hint: "Open Profiles to choose the game executable."
                onClicked: win.page = 4
            }
            OutputSetup {}
        }
    }
    Sheet {
        visible: settings.tab === 1
        Layout.fillWidth: true
        Layout.fillHeight: true
        Heading {
            text: "Global shortcuts"
        }
        Note {
            text: "Choose a key, a pin or both. Clear any old assignment first. SW is the encoder knob. Global shortcuts also work with Shift or Alt held."
        }
        Note {
            visible: !!win.f.hot
            text: "Unavailable shortcuts   " + (win.f.hot || "")
            color: win.amber
        }
        RowLayout {
            width: parent.width
            Tag {
                Layout.fillWidth: true
                text: "COMMAND"
            }
            Tag {
                Layout.preferredWidth: 139
                text: "HOTKEY"
            }
            Tag {
                Layout.preferredWidth: 130
                text: "PIN"
            }
            Item {
                Layout.preferredWidth: 63
            }
        }
        Repeater {
            model: win.opt.system
            RowLayout {
                id: shortcut
                width: parent.width
                property string actionName: modelData
                Txt {
                    Layout.fillWidth: true
                    text: H.system[shortcut.actionName][0]
                }
                Pick {
                    Layout.preferredWidth: 139
                    model: win.opt.hot
                    chosen: win.p.system[shortcut.actionName].hotkey
                    hint: H.system[shortcut.actionName][1]
                    onPicked: function (v) {
                        win.setVal("system." + shortcut.actionName + ".hotkey", v);
                    }
                }
                Pick {
                    Layout.preferredWidth: 130
                    model: ["", "SW"].concat(win.opt.pins)
                    chosen: win.p.system[shortcut.actionName].pin
                    hint: "This command overrides the pin’s normal action."
                    onPicked: function (v) {
                        win.setVal("system." + shortcut.actionName + ".pin", v);
                    }
                }
                Act {
                    Layout.preferredWidth: 63
                    objectName: "run_" + shortcut.actionName
                    text: "Run"
                    hint: H.system[shortcut.actionName][1]
                    onClicked: win.act(shortcut.actionName)
                }
            }
        }
    }
    Sheet {
        visible: settings.tab === 2
        Layout.fillWidth: true
        Layout.fillHeight: true
        Heading {
            text: "Wheel Studio  " + Qt.application.version
        }
        Row {
            spacing: 9
            Act {
                text: "Release notes"
                glyph: "arrow"
                onClicked: Qt.openUrlExternally("https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/tag/v" + Qt.application.version)
            }
            Act {
                text: "Setup guide"
                onClicked: win.page = 8
            }
        }
        Note {
            text: "Normally run the game and Wheel Studio without administrator rights. If an elevated game ignores input, use this option to request matching privileges."
        }
        Act {
            text: "Restart as admin"
            onClicked: win.call("admin")
        }
        Heading {
            text: "Closing Wheel Studio"
        }
        Note {
            text: win.trayReady ? "Closing the window keeps the controller active in the tray. Choose Exit to stop all inputs and close the app." : "No system tray was detected. Closing the main window stops the engine."
        }
        Act {
            text: "Exit Wheel Studio"
            danger: true
            onClicked: win.call("exit")
        }
    }
}
