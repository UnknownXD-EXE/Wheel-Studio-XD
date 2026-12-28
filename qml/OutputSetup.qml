import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    width: parent.width
    spacing: 11
    Tag {
        text: "MAPPING CHECK"
    }
    Note {
        text: win.info.warnings.join("\n")
        color: win.amber
        visible: win.info.warnings.length > 0
    }
    Note {
        visible: !win.info.needsPad
        color: win.green
        text: "These mappings work without a virtual driver."
    }
    Tag {
        text: "GAME INPUT DRIVER"
        visible: win.info.needsPad
    }
    Note {
        visible: !!win.f.controller
        text: "XInput blocks virtual Xbox output to avoid feedback. Use keyboard, mouse or vJoy mappings."
        color: win.amber
    }
    Pick {
        visible: win.info.needsPad
        model: ["vjoy", "xbox"]
        width: parent.width
        labels: ["Wheel axis · vJoy", "Xbox 360 · ViGEmBus"]
        chosen: win.p.backend
        hint: "Choose which driver receives virtual button and axis bindings. Mouse and keyboard bindings work independently."
        onPicked: function (v) {
            win.setVal("backend", v);
        }
    }
    Note {
        visible: win.info.needsPad
        text: win.p.backend === "vjoy" ? win.f.wheelIssue || "vJoy device 1 detected. Use X for steering, Rz for throttle and Z for brake with the GT preset." : win.f.driver ? "ViGEmBus service detected. Verify your virtual controller in Windows Game Controllers." : "Xbox output requires ViGEmBus. Install the signed driver from the Nefarius release page and restart. For keyboard or mouse only, choose that mode in Steering."
    }
    Act {
        text: "Check driver again"
        visible: win.info.needsPad && !win.f.live
        glyph: "reset"
        onClicked: win.call("checkDriver")
    }
    Act {
        visible: win.info.needsPad && win.p.backend === "xbox" && !win.f.driver
        text: "Driver releases"
        hint: "Open the archived ViGEmBus release page in your browser. Check compatibility before installing."
        onClicked: Qt.openUrlExternally("https://github.com/nefarius/ViGEmBus/releases/latest")
    }
    Act {
        objectName: "arm"
        text: win.f.live ? "Disarm" : "Arm outputs"
        glyph: win.f.live ? "stop" : "play"
        primary: true
        onClicked: {
            if (!win.f.live && win.f.sim) {
                win.tell("Choose USB or a gamepad first.");
                return;
            }
            if (!win.f.live && !win.f.online) {
                win.tell("Wait for the board to connect before arming.");
                return;
            }
            if (!win.f.live && win.p.focus_only && !win.p.match_exe) {
                win.tell("Select the game executable in Profiles first.");
                win.page = 4;
                return;
            }
            win.arm();
        }
    }
    Note {
        text: win.f.live ? "Armed. Focus the game and center your wheel." : "Requires a connected input device. Arming asks for confirmation before sending input."
    }
}
