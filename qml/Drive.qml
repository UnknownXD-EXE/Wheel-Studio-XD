import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

RowLayout {
    id: drive
    spacing: win.gap
    property bool shortView: height < 600
    property int edge: win.compact ? 14 : 22
    property bool extended: false
    Practice {
        id: practice
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: 0
        spacing: win.gap
        Rectangle {
            id: stage
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            radius: 19
            color: "#091424"
            Circuit {
                anchors.fill: parent
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: win.line
                radius: stage.radius
            }
            RowLayout {
                y: drive.edge - 3
                x: drive.edge
                width: parent.width - x * 2
                spacing: 8
                Rectangle {
                    radius: 16
                    color: "#bd0a1425"
                    height: 32
                    width: state.implicitWidth + 38
                    Rectangle {
                        x: 13
                        y: 12
                        width: 8
                        height: 8
                        radius: 4
                        color: win.statusColor
                        Rectangle {
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            radius: 9
                            color: parent.color
                            opacity: .18
                            SequentialAnimation on opacity {
                                running: !win.p.theme.reduced && win.visible
                                loops: Animation.Infinite
                                NumberAnimation {
                                    from: .08
                                    to: .27
                                    duration: 1050
                                }
                                NumberAnimation {
                                    from: .27
                                    to: .08
                                    duration: 1050
                                }
                            }
                        }
                    }
                    Txt {
                        id: state
                        x: 28
                        height: parent.height
                        text: win.f.paused ? "Paused" : win.f.replay ? "Replay" : win.f.sim ? "Simulator" : win.f.live ? win.status : win.f.online ? "Connected" : "Searching"
                        color: "#f0f7ff"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                Act {
                    objectName: "instruments"
                    text: win.compact ? "" : "Instruments"
                    glyph: "home"
                    height: 32
                    size: 12
                    inset: 10
                    hint: "Switch to the four instrument panels and live graph."
                    onClicked: win.detailed = true
                }
                Act {
                    objectName: "captureRun"
                    height: 32
                    size: 12
                    inset: 10
                    glyph: win.f.recording ? "stop" : "record"
                    danger: !!win.f.recording
                    enabled: !!win.f.online && !win.f.replay
                    text: win.f.recording ? "Stop" : "Record"
                    hint: "Record inputs. Replay and export from Telemetry."
                    onClicked: {
                        win.call("run", win.f.recording ? "stop" : "record");
                        if (win.f.recording)
                            win.tell("Recorded. Open Telemetry to replay or export.");
                    }
                }
            }
            Item {
                id: instrument
                width: parent.width
                height: parent.height
                anchors.centerIn: parent
                RaceWheel {
                    id: wheel
                    anchors.centerIn: parent
                    width: Math.min(parent.width * .58, parent.height * .77)
                    height: width
                    anchors.verticalCenterOffset: -height * (drive.shortView ? .075 : .040)
                }
                MouseArea {
                    objectName: "wheelDrag"
                    anchors.centerIn: parent
                    width: wheel.width
                    height: wheel.height * .88
                    enabled: win.sandbox && win.s.mode !== "paddles"
                    hoverEnabled: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real origin: 0
                    property real start: 0
                    onPressed: function (e) {
                        start = e.x;
                        origin = win.f.inputX || 0;
                    }
                    onPositionChanged: function (e) {
                        if (pressed)
                            win.steerSim(Math.max(-1, Math.min(1, origin + 2 * (e.x - start) / width)) * win.s.full_lock_counts);
                    }
                    onDoubleClicked: win.resetInputs()
                    onWheel: function (e) {
                        win.steerSim(Math.max(-1, Math.min(1, (win.f.inputX || 0) + e.angleDelta.y / 2400)) * win.s.full_lock_counts);
                    }
                    Hint {
                        visible: parent.containsMouse && !parent.pressed
                        text: "Drag left or right to turn. Double-click to reset."
                    }
                }
            }
            Column {
                x: drive.edge
                y: parent.height * .40
                spacing: 1
                Txt {
                    text: "ANGLE"
                    color: "#e1eeff"
                    font.pixelSize: 10
                    font.letterSpacing: 1.7
                    font.bold: true
                }
                Txt {
                    text: Math.round(win.f.angle || 0) + "°"
                    color: "white"
                    font.pixelSize: win.compact ? 24 : 34
                    font.weight: Font.Bold
                    font.letterSpacing: -.8
                }
            }
            Column {
                anchors.right: parent.right
                anchors.rightMargin: drive.edge
                y: parent.height * .40
                spacing: 1
                Txt {
                    anchors.right: parent.right
                    text: "OUTPUT"
                    color: "#e1eeff"
                    font.pixelSize: 10
                    font.letterSpacing: 1.7
                    font.bold: true
                }
                Txt {
                    anchors.right: parent.right
                    text: Math.round((win.f.value || 0) * 100) + "%"
                    color: "white"
                    font.pixelSize: win.compact ? 24 : 34
                    font.weight: Font.Bold
                    font.letterSpacing: -.8
                }
            }
            Row {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: drive.shortView ? 10 : 18
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Act {
                    objectName: "demo"
                    height: drive.shortView ? 32 : 39
                    visible: win.sandbox
                    enabled: !win.f.paused
                    glyph: win.demo ? "stop" : "play"
                    text: win.demo ? "Stop demo" : "Run demo"
                    primary: true
                    onClicked: if (win.demo)
                        win.stopDemo()
                    else
                        win.demo = true
                }
                Act {
                    objectName: "keyboardPractice"
                    visible: win.sandbox
                    enabled: !win.f.paused
                    height: drive.shortView ? 32 : 39
                    glyph: "key"
                    text: "Practice"
                    hint: "Drive with A, D, W and S."
                    onClicked: {
                        win.stopDemo();
                        practice.open();
                    }
                }
                Act {
                    visible: win.sandbox
                    height: drive.shortView ? 32 : 39
                    glyph: "reset"
                    hint: "Reset wheel, pedals and switches"
                    onClicked: win.resetInputs()
                }
                Act {
                    visible: !win.f.sim && !win.f.controller
                    enabled: !!win.f.online && win.s.mode !== "paddles"
                    text: "Calibrate wheel"
                    glyph: "center"
                    onClicked: win.calibrate(true, 0)
                }
                Act {
                    visible: !win.f.sim || !!win.f.replay
                    text: "Steering settings"
                    glyph: "settings"
                    onClicked: win.page = 2
                }
            }
        }
        Panel {
            id: dock
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(Math.max(177, Math.min(264, drive.height * .33)))
            property int head: drive.shortView ? 38 : 51
            property int col: Math.round(width * .47)
            Rectangle {
                width: 1
                height: parent.height - 34
                y: 17
                x: dock.col
                color: win.line
            }
            Item {
                x: drive.edge
                width: dock.col - x * 2
                height: parent.height
                RowLayout {
                    width: parent.width
                    height: dock.head
                    Txt {
                        text: "Pedals"
                        font.weight: Font.DemiBold
                        font.pixelSize: 16
                        Layout.fillWidth: true
                    }
                    Act {
                        text: "Edit"
                        hint: "Calibrate travel and change mappings"
                        size: 12
                        inset: 5
                        quiet: true
                        glyph: "settings"
                        height: 29
                        onClicked: win.page = 3
                    }
                }
                Column {
                    y: dock.head
                    width: parent.width
                    Repeater {
                        model: [1, 2, 3, 0]
                        PedalBar {
                            slot: modelData
                            width: parent.width
                            height: (dock.height - dock.head - 5) / 4
                            showPin: parent.width > 345
                        }
                    }
                }
            }
            Item {
                x: dock.col + drive.edge
                width: dock.width - x - drive.edge
                height: parent.height
                RowLayout {
                    width: parent.width
                    height: dock.head
                    Txt {
                        text: "Buttons"
                        font.weight: Font.DemiBold
                        font.pixelSize: 16
                        Layout.fillWidth: true
                    }
                    Act {
                        text: drive.extended ? "D5–12" : "B9–16"
                        size: 12
                        inset: 5
                        quiet: true
                        height: 29
                        hint: "Switch button bank"
                        onClicked: drive.extended = !drive.extended
                    }
                    Act {
                        text: "Edit"
                        hint: "Assign buttons"
                        size: 12
                        inset: 5
                        glyph: "settings"
                        quiet: true
                        height: 29
                        onClicked: win.page = 1
                    }
                }
                Grid {
                    width: parent.width
                    height: parent.height - dock.head - drive.edge
                    y: dock.head
                    columns: 4
                    spacing: win.compact ? 6 : 9
                    Repeater {
                        model: 8
                        PadKey {
                            bit: index + (drive.extended ? 8 : 0)
                            height: (parent.height - parent.spacing) / 2
                            width: (parent.width - 3 * parent.spacing) / 4
                        }
                    }
                }
            }
        }
    }
    DriveSetup {
        Layout.preferredWidth: Math.min(405, Math.max(307, drive.width * .307))
        Layout.fillHeight: true
    }
}
