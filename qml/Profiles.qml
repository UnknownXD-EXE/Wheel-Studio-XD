import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
RowLayout {
    spacing:win.gap
    Sheet {
        Layout.fillWidth:true;Layout.fillHeight:true
        Heading {text:"Your profiles"}
        Note {text:"Select a profile to change its controls. Save keeps all profiles for your next session."}
        Repeater {
            model:win.info.names
            Act {
                width:parent.width;leftAlign:true;glyph:win.info.index===index?"check":"profile";selected:win.info.index===index
                text:modelData.length>31?modelData.slice(0,30)+"…":modelData
                hint:"Load "+modelData+" and release the previous controls."
                onClicked:win.call("select",index)
            }
        }
        Tag {text:"COPY CURRENT PROFILE"}
        RowLayout {
            width:parent.width
            Entry {id:name;objectName:"cloneName";Layout.fillWidth:true;implicitWidth:110;maximumLength:60;placeholderText:"New profile name";hint:"Choose a different name for this copy.";onAccepted:copyButton.clicked()}
            Act {id:copyButton;objectName:"duplicate";text:"Duplicate";glyph:"plus";onClicked:{if(!name.text.trim()){win.tell("Enter a name for the copy first.");name.forceActiveFocus()}else if(win.call("clone",name.text.trim()))name.clear()}}
        }
        Row {spacing:7
            Act {text:"Import profile";onClicked:win.call("import")}
            Act {text:"Export profile";onClicked:win.call("export")}
        }
        Note {text:"Import accepts JSON profiles. Export includes all bindings and appearance settings."}
        Row {spacing:8
            Act {text:"Delete";danger:true;visible:win.info.names.length>1;onClicked:confirm.open()}
            Act {visible:win.info.dirty;text:"Discard changes";hint:"Return all profiles to their last saved state.";onClicked:undo.open()}
        }
        Dialog {
            id:confirm;parent:Overlay.overlay;anchors.centerIn:parent;width:380;title:"Delete "+win.p.profile+"?";modal:true;standardButtons:Dialog.Yes|Dialog.No
            onAccepted:win.call("remove")
        }
        Dialog {
            id:undo;parent:Overlay.overlay;anchors.centerIn:parent;width:420;title:"Discard all unsaved profile changes?";modal:true;standardButtons:Dialog.Yes|Dialog.No
            onAccepted:win.call("revert")
        }
    }
    Sheet {
        Layout.preferredWidth:win.compact?355:440;Layout.fillHeight:true
        Heading {width:parent.width;text:win.p.profile}
        Note {text:"Match the game that uses this profile. A game match also protects other windows from unintended input."}
        GameTarget {}
        Tag {text:"CURRENT WINDOW"}
        Txt {width:parent.width;text:win.f.exe||"Unknown";color:win.accent}
        Act {text:"Save changes";primary:true;glyph:"save";onClicked:win.call("save")}
    }
}
