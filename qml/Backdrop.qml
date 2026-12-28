import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: bg
    property string kind: win.p.theme.background
    property string file: win.p.theme.media
    Image {
        anchors.fill: parent
        asynchronous: true
        cache: false
        opacity: .48
        fillMode: Image.PreserveAspectCrop
        source: bg.kind === "image" ? bg.file : ""
        onStatusChanged: if (status === Image.Error)
            win.tell("Cannot open background image")
    }
    Loader {
        anchors.fill: parent
        active: bg.kind === "video" && !!bg.file
        source: "Movie.qml"
    }
    Rectangle {
        visible: bg.kind === "gradient" || bg.kind === "particles"
        width: Math.max(parent.width, parent.height) * 1.8
        height: width
        anchors.centerIn: parent
        opacity: .46
        gradient: Gradient {
            GradientStop {
                position: 0.1
                color: win.accent
            }
            GradientStop {
                position: .52
                color: win.base
            }
            GradientStop {
                position: .95
                color: win.raised
            }
        }
        RotationAnimation on rotation {
            from: 0
            to: 360
            duration: 32000 / win.speed
            loops: Animation.Infinite
            running: (bg.kind === "gradient" || bg.kind === "particles") && win.visible && !win.p.theme.reduced
        }
    }
    Repeater {
        model: bg.kind === "particles" ? 44 : 0
        Rectangle {
            x: ((index * 137) % 101) * bg.width / 101
            width: 2 + index % 4
            height: width
            radius: width / 2
            color: win.accent
            opacity: .15 + (index % 8) / 18
            NumberAnimation on y {
                from: bg.height + 20
                to: -20
                duration: (5200 + index * 193) / win.speed
                loops: Animation.Infinite
                running: win.visible && !win.p.theme.reduced
            }
        }
    }
}
