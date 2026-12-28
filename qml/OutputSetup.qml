import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Column {
    width:parent.width;spacing:11
    Tag {text:"VIRTUAL CONTROLLER"}
    Pick {model:["xbox","vjoy"];chosen:win.p.backend;hint:"Choose which driver receives virtual button and axis bindings. Mouse and keyboard bindings work independently.";onPicked:function(v){win.setVal("backend",v)}}
    Note {text:win.p.backend==="vjoy"?"Use vJoy device 1 with six axes and 14 buttons.":win.f.driver?"ViGEmBus service detected. Verify your virtual controller in Windows Game Controllers.":"Xbox output requires ViGEmBus. Install the signed driver from the Nefarius release page and restart. For keyboard or mouse only, choose that mode in Steering."}
    Act {visible:win.p.backend==="xbox"&&!win.f.driver;text:"Driver releases";hint:"Open the archived ViGEmBus release page in your browser. Check compatibility before installing.";onClicked:Qt.openUrlExternally("https://github.com/nefarius/ViGEmBus/releases/latest")}
    Act {
        objectName:"arm";text:win.f.live?"Disarm":"Arm outputs";glyph:win.f.live?"stop":"play";primary:true
        onClicked:{
            if(!win.f.live&&win.f.sim){win.tell("Select Connect USB and wait for a board first.");return}
            if(!win.f.live&&!win.f.online){win.tell("Wait for the board to connect before arming.");return}
            if(!win.f.live&&win.p.focus_only&&!win.p.match_exe){win.tell("Select the game executable in Profiles first.");win.page=4;return}
            win.arm()
        }
    }
    Note {text:win.f.live?"Armed. Focus the game and center your wheel.":"Requires a connected board. Arming asks for confirmation before sending input."}
}
