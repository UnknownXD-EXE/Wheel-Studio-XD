import QtQuick
import QtQuick.Window

Window {
    width: 332
    height: 116
    x: win.p.theme.hud.includes("right") ? Screen.width - width - 24 : 24
    y: win.p.theme.hud.includes("bottom") ? Screen.height - height - 68 : 30
    transientParent: null
    color: "transparent"
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput
    visible: !!win.f.overlay
    opacity: win.p.theme.hud_opacity / 100
    Rectangle {
        anchors.fill: parent
        radius: 13
        color: "#f20c0e13"
        border.color: "#42464f"
        RaceWheel {
            x: 13
            y: 17
            width: 82
            height: 82
            degrees: win.f.angle || 0
        }
        Column {
            x: 109
            y: 13
            spacing: 6
            Txt {
                text: win.f.paused ? "PAUSED" : win.f.issue || (win.p.profile + "   ·   " + win.status)
                color: win.accent
                width: 204
                font.weight: Font.DemiBold
                font.pixelSize: 13
            }
            Txt {
                text: Math.round(win.f.angle || 0) + "°    " + (win.opt.pins.filter(function (k, i) {
                        return win.f.mask & (1 << i);
                    }).join("  ") || win.steeringName)
                color: "white"
                width: 204
                font.pixelSize: 15
            }
            Repeater {
                model: [1, 2, 3, 0]
                Rectangle {
                    width: 204
                    height: 7
                    radius: 2
                    color: "#292e39"
                    Rectangle {
                        width: parent.width * ((win.f.levels || [])[modelData] || 0)
                        height: parent.height
                        radius: 2
                        color: win.tones[modelData]
                    }
                }
            }
        }
    }
}
