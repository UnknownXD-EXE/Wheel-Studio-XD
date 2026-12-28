import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: look
    spacing: win.gap
    property string pin: "D7"
    property var skin: win.p.theme.skins[pin] || ({
            color: win.accent.toString(),
            label: pin,
            shape: "rounded",
            icon: ""
        })
    function save(k, v) {
        var b = Object.assign({}, skin);
        b[k] = v;
        win.setVal("theme.skins." + pin, b);
    }
    function swap(i, j) {
        if (i === j || j < 0 || j > 3)
            return;
        var a = win.p.theme.layout.slice(), v = a[i];
        a[i] = a[j];
        a[j] = v;
        win.setVal("theme.layout", a);
    }
    Sheet {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Heading {
            text: "Theme"
        }
        Note {
            text: "Start with a preset, then adjust the colors and motion for this profile."
        }
        Grid {
            width: parent.width
            columns: 2
            spacing: 9
            Repeater {
                model: win.opt.themes
                Rectangle {
                    id: preset
                    objectName: "theme" + index
                    property color hue: ["#FF703D", "#c5ff48", "#67cfff", "#225eb6"][index]
                    width: (parent.width - 9) / 2
                    height: 78
                    radius: 10
                    color: ["#15181e", "#211638", "#223750", "#e9eff5"][index]
                    border.color: win.p.theme.preset === modelData ? hue : area.containsMouse ? win.muted : win.line
                    border.width: win.p.theme.preset === modelData ? 2 : 1
                    Row {
                        x: 13
                        y: 15
                        spacing: 5
                        Rectangle {
                            width: 20
                            height: 12
                            color: preset.hue
                            radius: 4
                        }
                        Rectangle {
                            width: 38
                            height: 12
                            color: Qt.alpha(preset.hue, .4)
                            radius: 4
                        }
                        Rectangle {
                            width: 16
                            height: 12
                            color: Qt.alpha(preset.hue, .17)
                            radius: 4
                        }
                    }
                    Txt {
                        text: win.friendly(modelData)
                        x: 13
                        y: 41
                        font.weight: Font.DemiBold
                        color: index === 3 ? "#182838" : "#f7f9ff"
                    }
                    Glyph {
                        visible: win.p.theme.preset === modelData
                        name: "check"
                        tint: preset.hue
                        x: parent.width - 32
                        y: 38
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var t = Object.assign({}, win.p.theme);
                            t.preset = modelData;
                            t.accent = preset.hue.toString();
                            win.setVal("theme", t);
                        }
                        Hint {
                            visible: area.containsMouse
                            text: "Apply " + modelData + " colors. Your background and dashboard order are kept."
                        }
                    }
                }
            }
        }
        Row {
            spacing: 9
            Act {
                text: "Accent color"
                primary: true
                onClicked: win.call("color", "theme.accent")
            }
            Txt {
                height: 38
                text: win.p.theme.accent
                color: win.muted
            }
        }
        Heading {
            text: "Background & motion"
        }
        Pick {
            objectName: "wallpaper"
            width: parent.width
            model: ["solid", "gradient", "particles", "image", "video"]
            chosen: win.p.theme.background
            hint: "Use a solid color, an animated gradient, particles or local media."
            onPicked: function (v) {
                if ((v === "image" || v === "video") && win.p.theme.background !== v)
                    win.call("media", v);
                else
                    win.setVal("theme.background", v);
            }
        }
        Act {
            text: "Choose local media"
            onClicked: win.call("media")
        }
        Note {
            visible: !!win.p.theme.media
            text: win.p.theme.media.split("/").pop() || ""
        }
        Adjust {
            title: "Animation speed"
            path: "theme.speed"
            lo: .1
            hi: 3
            step: .1
        }
        Toggle {
            text: "Reduce motion"
            hint: "Skip transitions and ambient animation. Input readings stay live."
            checked: win.p.theme.reduced
            onClicked: win.setVal("theme.reduced", checked)
        }
        Toggle {
            text: "Sound on press"
            hint: "Play the Windows notification sound on each new button press."
            checked: win.p.theme.sound
            onClicked: win.setVal("theme.sound", checked)
        }
        Row {
            spacing: 8
            Act {
                text: "Import theme"
                onClicked: win.call("importTheme")
            }
            Act {
                text: "Export theme"
                onClicked: win.call("exportTheme")
            }
        }
    }
    Sheet {
        Layout.preferredWidth: win.compact ? 334 : 414
        Layout.fillHeight: true
        Heading {
            text: "Button style"
        }
        Note {
            text: "Select a switch to change how it looks on the dashboard."
        }
        RowLayout {
            width: parent.width
            Pick {
                model: win.opt.pins
                Layout.fillWidth: true
                implicitWidth: 80
                chosen: look.pin
                hint: "Select a switch to style."
                onPicked: function (v) {
                    look.pin = v;
                }
            }
            Pick {
                model: ["square", "rounded", "circle"]
                Layout.fillWidth: true
                implicitWidth: 110
                chosen: look.skin.shape
                hint: "Choose the corner shape for this switch."
                onPicked: function (v) {
                    look.save("shape", v);
                }
            }
        }
        RowLayout {
            width: parent.width
            Entry {
                Layout.fillWidth: true
                implicitWidth: 80
                text: look.skin.label
                placeholderText: "Label"
                hint: "Type a short label and press Enter."
                maximumLength: 12
                onEditingFinished: if (look.skin.label !== text)
                    look.save("label", text)
            }
            Entry {
                Layout.preferredWidth: 68
                text: look.skin.icon
                placeholderText: "Icon"
                hint: "Type or paste a short symbol or emoji."
                maximumLength: 4
                onEditingFinished: if (look.skin.icon !== text)
                    look.save("icon", text)
            }
            Act {
                text: "Color"
                primary: true
                tint: look.skin.color
                hint: "Choose this switch’s pressed color."
                onClicked: win.call("skinColor", look.pin)
            }
        }
        Rectangle {
            width: parent.width
            height: 74
            radius: 10
            color: win.base
            Rectangle {
                width: 117
                height: 47
                anchors.centerIn: parent
                color: look.skin.color
                radius: look.skin.shape === "square" ? 0 : look.skin.shape === "circle" ? height / 2 : 9
                Txt {
                    anchors.centerIn: parent
                    width: parent.width - 14
                    horizontalAlignment: Text.AlignHCenter
                    text: (look.skin.icon || "") + " " + (look.skin.label || look.pin)
                    font.bold: true
                    color: win.contrast(parent.color)
                }
            }
        }
        Heading {
            text: "Floating HUD"
        }
        Row {
            spacing: 8
            Pick {
                model: ["top_left", "top_right", "bottom_left", "bottom_right"]
                chosen: win.p.theme.hud
                onPicked: function (v) {
                    win.setVal("theme.hud", v);
                }
            }
            Act {
                glyph: "hud"
                text: win.f.overlay ? "Hide" : "Show"
                onClicked: win.act("overlay")
            }
        }
        Adjust {
            title: "Opacity (%)"
            lo: 25
            path: "theme.hud_opacity"
        }
        Heading {
            text: "Dashboard order"
        }
        Note {
            text: "Drag one card onto another to swap their positions."
        }
        Grid {
            columns: 2
            spacing: 8
            width: parent.width
            Repeater {
                model: win.p.theme.layout
                Item {
                    width: (parent.width - 8) / 2
                    height: 62
                    Rectangle {
                        id: grip
                        width: parent.width
                        height: parent.height
                        radius: 9
                        color: dragArea.drag.active ? win.accent : win.raised
                        border.color: dragArea.containsMouse ? win.accent : win.line
                        Txt {
                            anchors.centerIn: parent
                            text: "⠿    " + modelData
                            color: dragArea.drag.active ? win.contrast(win.accent) : win.ink
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: dragArea
                            objectName: "layout" + index
                            anchors.fill: parent
                            drag.target: grip
                            hoverEnabled: true
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onPressed: grip.parent.z = 10
                            onReleased: {
                                var col = Math.round(grip.x / (grip.width + 8)) + index % 2;
                                var row = Math.round(grip.y / 70) + Math.floor(index / 2);
                                grip.x = 0;
                                grip.y = 0;
                                grip.parent.z = 0;
                                if (col >= 0 && col <= 1 && row >= 0 && row <= 1)
                                    look.swap(index, row * 2 + col);
                            }
                            onCanceled: {
                                grip.x = 0;
                                grip.y = 0;
                                grip.parent.z = 0;
                            }
                        }
                    }
                }
            }
        }
        Act {
            text: "Reset layout"
            hint: "Restore the original order of the four cards."
            onClicked: win.setVal("theme.layout", ["Wheel", "Pedals", "Switches", "Output"])
        }
    }
}
