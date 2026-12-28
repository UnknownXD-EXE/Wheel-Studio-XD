import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: library
    property int presetIndex: 0
    property string presetName: win.opt.presets[presetIndex]
    spacing: win.gap
    Sheet {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Heading {
            text: "Your profiles"
        }
        Note {
            text: "Select a profile to change its controls. Save keeps all profiles for your next session."
        }
        Pick {
            objectName: "profileLibrary"
            width: parent.width
            model: win.info.names
            labels: model
            chosen: win.p.profile
            onPicked: win.call("select", currentIndex)
        }
        Tag {
            text: "START FROM A PRESET"
        }
        Grid {
            width: parent.width
            columns: 4
            spacing: 7
            Repeater {
                model: win.opt.presets
                Act {
                    width: (parent.width - 21) / 4
                    height: win.compact ? 36 : 42
                    objectName: "preset" + index
                    size: win.compact ? 12 : 13
                    inset: 3
                    selected: library.presetIndex === index
                    text: modelData
                    hint: win.opt.descriptions[index]
                    onClicked: library.presetIndex = index
                }
            }
        }
        Note {
            text: win.opt.descriptions[library.presetIndex]
            color: win.ink
        }
        RowLayout {
            width: parent.width
            Toggle {
                id: keep
                text: "Keep calibration"
                checked: true
                enabled: library.presetName !== "Gamepad"
                hint: "Copy the wheel and pedal calibration for matching input channels. The preset supplies its own rotation range and actions."
            }
            Item {
                Layout.fillWidth: true
            }
            Act {
                objectName: "newPreset"
                text: "Create profile"
                glyph: "plus"
                primary: true
                onClicked: if (win.call("preset", [library.presetName, keep.checked]))
                    win.tell("Created " + win.p.profile + ". Choose its game and save.")
            }
        }
        Tag {
            text: "COPY CURRENT PROFILE"
        }
        RowLayout {
            width: parent.width
            Entry {
                id: name
                objectName: "cloneName"
                Layout.fillWidth: true
                implicitWidth: 110
                maximumLength: 60
                placeholderText: "New profile name"
                hint: "Choose a different name for this copy."
                onAccepted: copyButton.clicked()
            }
            Act {
                id: copyButton
                objectName: "duplicate"
                text: "Duplicate"
                glyph: "plus"
                onClicked: {
                    if (!name.text.trim()) {
                        win.tell("Enter a name for the copy first.");
                        name.forceActiveFocus();
                    } else if (win.call("clone", name.text.trim()))
                        name.clear();
                }
            }
        }
        Row {
            spacing: 7
            Act {
                text: "Import profile"
                onClicked: win.call("import")
            }
            Act {
                text: "Export profile"
                onClicked: win.call("export")
            }
        }
        Note {
            text: "Import accepts JSON profiles. Export includes all bindings and appearance settings."
        }
        Row {
            spacing: 8
            Act {
                text: "Delete"
                danger: true
                visible: win.info.names.length > 1
                onClicked: confirm.open()
            }
            Act {
                visible: win.info.dirty
                text: "Discard changes"
                hint: "Return all profiles to their last saved state."
                onClicked: undo.open()
            }
        }
        Dialog {
            id: confirm
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: 380
            title: "Delete " + win.p.profile + "?"
            modal: true
            standardButtons: Dialog.Yes | Dialog.No
            onAccepted: win.call("remove")
        }
        Dialog {
            id: undo
            parent: Overlay.overlay
            anchors.centerIn: parent
            width: 420
            title: "Discard all unsaved profile changes?"
            modal: true
            standardButtons: Dialog.Yes | Dialog.No
            onAccepted: win.call("revert")
        }
    }
    Sheet {
        Layout.preferredWidth: win.compact ? 355 : 440
        Layout.fillHeight: true
        Heading {
            width: parent.width
            text: win.p.profile
        }
        RowLayout {
            width: parent.width
            Entry {
                id: rename
                Layout.fillWidth: true
                implicitWidth: 80
                text: win.p.profile
                maximumLength: 60
                selectByMouse: true
            }
            Act {
                text: "Rename"
                enabled: rename.text.trim() !== win.p.profile && rename.text.trim().length > 0
                onClicked: win.setVal("profile", rename.text.trim())
            }
        }
        Note {
            text: win.steeringName + "    /    " + win.s.angle + "°    /    " + Object.keys(win.p.buttons).filter(function (k) {
                return win.p.buttons[k].type !== "none";
            }).length + " switches"
            color: win.accent
        }
        Note {
            text: "Match the game that uses this profile. A game match also protects other windows from unintended input."
        }
        GameTarget {}
        Tag {
            text: "PROFILE CHECK"
        }
        Note {
            color: win.info.warnings.length ? win.amber : win.green
            text: win.info.warnings.length ? win.info.warnings.join("\n") : "No shortcut or input conflicts detected."
        }
        Note {
            text: win.info.needsPad ? "Output driver    ·    " + win.friendly(win.p.backend) : "This profile works without a virtual driver."
        }
        Tag {
            text: "CURRENT WINDOW"
        }
        Txt {
            width: parent.width
            text: win.f.exe || "No active game"
            color: win.accent
        }
        Act {
            text: "Save changes"
            primary: true
            glyph: "save"
            onClicked: win.call("save")
        }
    }
}
