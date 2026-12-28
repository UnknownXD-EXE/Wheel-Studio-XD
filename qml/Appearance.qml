import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Themes.js" as Themes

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
            text: "Choose your theme"
        }
        Note {
            text: "Changes apply to this profile. Save to keep them."
        }
        Grid {
            width: parent.width
            columns: width > 720 ? 4 : width > 585 ? 3 : 2
            spacing: 10
            Repeater {
                model: win.opt.themes
                AbstractButton {
                    id: preset
                    objectName: "theme" + index
                    property var colors: Themes.style(modelData)
                    property bool active: win.p.theme.preset === modelData
                    width: (parent.width - (parent.columns - 1) * parent.spacing) / parent.columns
                    height: win.compact ? 80 : 104
                    text: colors.name
                    hoverEnabled: true
                    padding: 0
                    scale: pressed ? .96 : hovered ? 1.017 : 1
                    Behavior on scale {
                        NumberAnimation {
                            duration: win.motion(150)
                            easing.type: Easing.OutQuad
                        }
                    }
                    background: Rectangle {
                        radius: 12
                        color: preset.colors.panel
                        border.width: preset.active ? 2 : 1
                        border.color: preset.active || preset.hovered || preset.visualFocus ? preset.colors.accent : win.line
                    }
                    contentItem: Item {
                        Canvas {
                            x: 5
                            y: 5
                            width: parent.width - 10
                            height: parent.height - 41
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onPaint: {
                                var c = getContext("2d"), w = width, h = height, p = preset.colors;
                                c.reset();
                                c.beginPath();
                                c.roundedRect(0, 0, w, h, 8, 8);
                                c.clip();
                                var sky = c.createLinearGradient(0, 0, 0, h * .86);
                                for (var j = 0; j < 5; j++)
                                    sky.addColorStop(j * .25, p.sky[j]);
                                c.fillStyle = sky;
                                c.fillRect(0, 0, w, h);
                                c.fillStyle = p.sun;
                                c.beginPath();
                                c.arc(w * .71, h * .47, h * .19, 0, Math.PI * 2);
                                c.fill();
                                for (j = 0; j < 3; j++) {
                                    c.fillStyle = p.ridge[j];
                                    c.beginPath();
                                    c.moveTo(0, h);
                                    for (var i = 0; i <= 50; i++) {
                                        var u = i / 50;
                                        c.lineTo(w * u, h * (.59 + .12 * j + .063 * Math.sin(u * 29 + j * 14) + .032 * Math.cos(u * 84 + j * .5) - Math.abs(u - .5) * .5));
                                    }
                                    c.lineTo(w, h);
                                    c.fill();
                                }
                            }
                        }
                        Rectangle {
                            x: 12
                            y: parent.height - 22
                            width: 9
                            height: 9
                            radius: 5
                            color: preset.colors.accent
                        }
                        Txt {
                            x: 29
                            y: parent.height - 35
                            height: 34
                            text: preset.text
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: modelData === "minimal" ? "#17263b" : "#f4f8ff"
                        }
                        Glyph {
                            visible: preset.active
                            name: "check"
                            tint: preset.colors.accent
                            x: parent.width - 29
                            y: parent.height - 26
                        }
                    }
                    onClicked: {
                        var t = Object.assign({}, win.p.theme);
                        t.preset = modelData;
                        t.accent = colors.accent;
                        win.setVal("theme", t);
                    }
                    Hint {
                        visible: preset.hovered
                        text: "Apply " + preset.text + " to the wheel, scenery and controls."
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
            text: "Select a switch to change how it looks on Drive."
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
            text: "Instrument layout"
        }
        Note {
            text: "Open Instruments on Drive to see these cards. Drag to swap positions."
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
