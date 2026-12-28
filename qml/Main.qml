import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H
import "Themes.js" as Themes

ApplicationWindow {
    id: win
    objectName: "studio"
    width: Math.min(1440, Screen.desktopAvailableWidth - 30)
    height: Math.min(920, Screen.desktopAvailableHeight - 54)
    minimumWidth: 960
    minimumHeight: 600
    title: "Wheel Studio"
    property var initial: backend.initial()
    property var info: initial.info
    property var opt: initial.options
    property var p: info.profile
    property var s: p.steering
    property var f: ({
            sim: true
        })
    property bool light: p.theme.preset === "minimal"
    property var styleSet: Themes.style(p.theme.preset)
    property bool glass: p.theme.preset === "glass"
    property bool compact: width < 1150 || height < 740
    property color accent: p.theme.accent
    property color ink: light ? "#142136" : "#f5f9ff"
    property color muted: light ? "#475c73" : "#a2b3c9"
    property color base: styleSet.base
    property color card: Qt.alpha(styleSet.panel, light ? 1 : glass ? .78 : p.theme.background === "solid" ? 1 : .92)
    property color raised: styleSet.raised
    property color line: styleSet.line
    property color edge: styleSet.edge
    Behavior on base {
        ColorAnimation {
            duration: win.motion(210)
        }
    }
    Behavior on accent {
        ColorAnimation {
            duration: win.motion(200)
        }
    }
    Behavior on card {
        ColorAnimation {
            duration: win.motion(210)
        }
    }
    property color red: light ? "#c12938" : "#ff626b"
    property color amber: light ? "#955400" : "#ffbd73"
    property color blue: light ? "#226ac2" : "#66b5ff"
    property color green: light ? "#00795b" : "#39dfa4"
    property color purple: light ? "#684bae" : "#ae93ff"
    property real speed: p.theme.speed
    function motion(ms) {
        return p.theme.reduced ? 0 : Math.round(ms / speed);
    }
    property bool padMode: ["stick", "paddles", "rate", "spring"].includes(s.mode)
    property var tones: [purple, green, red, blue]
    property bool sandbox: !!f.sim && !f.replay && !dropout
    property int settingsTab: 0
    function shortcuts() {
        settingsTab = 1;
        page = 7;
    }
    function connectPage() {
        settingsTab = 0;
        page = 7;
    }
    function potValue(x) {
        return Math.round(s.pot_mid + x * (x < 0 ? s.pot_mid - s.pot_min : s.pot_max - s.pot_mid));
    }
    function steerSim(v) {
        if (s.source === "encoder")
            simVal(0, v);
        else
            simVal(Number(s.source[1]) + 2, potValue(Math.max(-1, Math.min(1, v / s.full_lock_counts))));
    }
    function neutral() {
        var a = [0, 0, 0, 0, 0, 0];
        for (var slot of [p.handbrake].concat(p.pedals))
            a[2 + Number(slot.input[1])] = Math.round(slot.invert ? slot.maximum : slot.minimum);
        if (s.source !== "encoder")
            a[2 + Number(s.source[1])] = s.pot_mid;
        return a;
    }
    property var pages: H.titles
    property var sources: ["Dashboard", "Pins", "Steering", "Pedals", "Profiles", "Appearance", "Diagnostics", "Settings", "Guide"]
    property var icons: ["home", "pin", "wheel", "pedals", "profile", "paint", "pulse", "settings", "help"]
    property var pedalNames: ["Handbrake", "Throttle", "Brake", "Clutch"]
    property int page: 0
    property int pedalSlot: 1
    property int guideStep: 0
    property string selectedPin: "D7"
    property var sim: [0, 0, 0, 0, 0, 0]
    property bool dropout: false
    property bool demo: false
    property bool captureOpen: false
    property var captureTarget
    property bool trayReady: false
    property string notice: ""
    property string fault: ""
    property bool failed: false
    property string status: failed ? "Engine stopped" : f.paused ? "Paused" : f.replay ? "Replaying" : f.sim ? dropout ? "Dropout" : "Preview" : !f.online ? "Connecting…" : !f.live ? f.controller ? "Gamepad" : "USB preview" : !f.gate ? "Waiting for game" : "Live output"
    property color statusColor: failed ? red : f.paused || dropout ? amber : f.online ? green : amber
    property int pad: compact ? 14 : 26
    property int gap: compact ? 10 : 16
    onCaptureOpenChanged: call("capture", captureOpen)
    onActiveChanged: if (!active && captureOpen)
        captureOpen = false
    onVisibleChanged: if (!visible && demo)
        stopDemo()
    onClosing: function (close) {
        if (trayReady) {
            close.accepted = false;
            captureOpen = false;
            hide();
        }
    }
    onPageChanged: {
        if (page !== 0 && !(page === 6 && f.recording))
            stopDemo();
        captureOpen = false;
    }
    visible: !initial.smoke
    color: base
    font.family: "Segoe UI"
    palette.window: card
    palette.base: base
    palette.button: raised
    palette.buttonText: ink
    palette.text: ink
    palette.windowText: ink
    palette.highlight: accent
    palette.highlightedText: contrast(accent)
    function contrast(c) {
        return c.r * .3 + c.g * .59 + c.b * .11 > .53 ? "#10160f" : "#ffffff";
    }
    function tip(t) {
        return H.tip(t);
    }
    function friendly(t) {
        return H.name(t);
    }
    function explain(t) {
        return H.explain(t);
    }
    function get(k) {
        return k.split(".").reduce(function (o, part) {
            return o[part];
        }, p);
    }
    function setVal(k, v) {
        return call("edit", [k, v]);
    }
    function call(op, v) {
        return backend.perform(op, JSON.stringify(v === undefined ? null : v));
    }
    function key(a) {
        var k = p.system[a].hotkey;
        return k ? "  ·  " + k.toUpperCase() : "";
    }
    function act(a) {
        if (a === "panic" || a === "pause" || a === "recenter")
            stopDemo();
        call("action", a);
    }
    function tell(t) {
        notice = t;
        toast.restart();
    }
    function calibrate(w, i) {
        if (w && (f.controller || s.mode === "paddles")) {
            tell("This steering method uses a fixed center.");
            return;
        }
        stopDemo();
        wizard.begin(w, i);
    }
    function resetInputs() {
        if (!f.sim || f.replay)
            return;
        stopDemo();
        dropout = false;
        call("silent", false);
        sim = neutral();
        call("resetSim");
    }
    function openPedal(i) {
        pedalSlot = i;
        page = 3;
    }
    function editPin(k) {
        selectedPin = k;
        page = 1;
    }
    function sendSim(a) {
        sim = a;
        call("sim", a);
    }
    function simVal(i, v) {
        if (!sandbox)
            return;
        var a = demo ? neutral() : sim.slice();
        demo = false;
        a[i] = Math.round(v);
        sendSim(a);
    }
    function pinSim(i, on) {
        var mask = demo ? 0 : sim[1];
        if (f.sim)
            simVal(1, on ? mask | (1 << i) : mask & ~(1 << i));
    }
    function stopDemo() {
        if (demo) {
            demo = false;
            sim = neutral();
            call("resetSim");
        }
    }
    function source(simulated, port) {
        stopDemo();
        dropout = false;
        sim = neutral();
        return call("source", [simulated, port || "Auto"]);
    }
    function arm() {
        if (f.live)
            call("arm", false);
        else if (p.focus_only && !p.match_exe) {
            tell("Choose your game before arming.");
            page = 4;
        } else
            confirmArm.open();
    }
    function profileName(i) {
        return info.names[i];
    }
    function bindingFor(k, alternate) {
        if (s.mode === "paddles" && k === s.left_pin)
            return "Steer left";
        if (s.mode === "paddles" && k === s.right_pin)
            return "Steer right";
        for (var a of opt.system)
            if (p.system[a].pin === k)
                return H.system[a][0];
        var b = (alternate && p.alternate[k]) || p.buttons[k];
        if (!b || b.type === "none")
            return "Unassigned";
        if (b.type === "precision")
            return "Precision";
        if (b.type === "pad")
            return "Pad " + b.pad;
        if (b.type === "system")
            return H.system[b.action][0];
        return ["tap", "hold", "long", "double", "turbo", "toggle"].indexOf(b.type) >= 0 ? friendly(b.key) : H.actions[b.type][0];
    }
    function buttonHint(k) {
        return k + "  ·  " + bindingFor(k) + ". " + (f.sim ? "Hold to simulate. " : "") + "Edit in Buttons.";
    }
    Timer {
        running: win.demo && win.visible && win.f.sim && !win.f.paused
        repeat: true
        interval: 24
        property real time: 0
        onTriggered: {
            time += .024;
            var a = win.s.full_lock_counts;
            var x = Math.sin(time * 1.15) * .61 + Math.sin(time * 3.4) * .09;
            var mask = Math.cos(time * 2) > .65 ? 4 : Math.sin(time * 2) > .76 ? 128 : 0;
            if (win.s.mode === "paddles" && Math.abs(x) > .32)
                mask |= 1 << win.opt.pins.indexOf(x < 0 ? win.s.left_pin : win.s.right_pin);
            var sample = [Math.round(x * a), mask, Math.round(1023 * Math.pow(Math.max(0, Math.sin(time * 1.45)), 5)), Math.round(512 + 480 * Math.sin(time * 2)), Math.round(800 * Math.max(0, Math.cos(time * 2))), Math.round(750 * Math.max(0, Math.sin(time * 3.1)))];
            if (win.s.source !== "encoder")
                sample[2 + Number(win.s.source[1])] = win.potValue(x);
            win.sendSim(sample);
        }
    }
    Timer {
        id: toast
        interval: 4300
        onTriggered: win.notice = ""
    }
    Connections {
        target: backend
        function onFrame(data) {
            if (data.paused && win.demo)
                win.stopDemo();
            if (win.f.replay && !data.replay)
                win.sim = win.neutral();
            win.f = data;
        }
        function onChanged(data) {
            var reset = win.info.index !== data.index || win.p.profile !== data.profile.profile;
            win.info = data;
            if (reset && win.f.sim) {
                win.demo = false;
                win.sim = win.neutral();
            }
        }
        function onCaptured(name) {
            if (win.captureTarget)
                win.captureTarget.selected(name);
            win.captureOpen = false;
        }
        function onMessage(text) {
            win.tell(text);
        }
        function onFailure(text) {
            win.failed = true;
            win.fault = text;
        }
    }
    Component.onCompleted: {
        sim = neutral();
        if (initial.notice)
            tell(initial.notice);
    }
    Backdrop {
        anchors.fill: parent
    }
    Shortcut {
        sequence: "Ctrl+S"
        enabled: !win.captureOpen
        onActivated: win.call("save")
    }
    Shortcut {
        sequence: "Ctrl+Z"
        enabled: win.info.canUndo && !win.captureOpen && !(win.activeFocusItem instanceof TextInput)
        onActivated: win.call("undo")
    }
    Shortcut {
        sequence: "Ctrl+Y"
        enabled: win.info.canRedo && !win.captureOpen && !(win.activeFocusItem instanceof TextInput)
        onActivated: win.call("redo")
    }
    Hud {}
    Wizard {
        id: wizard
    }
    property bool detailed: false
    function axisName(key) {
        var axes = {
            LX: "X",
            LY: "Y",
            LT: "Z",
            RX: "Rx",
            RY: "Ry",
            RT: "Rz"
        };
        return p.backend === "vjoy" && axes[key] ? "vJoy " + axes[key] : H.name(key);
    }
    property var steeringChoices: p.backend === "xbox" ? opt.modes.map(function (k) {
        return k === "stick" ? "direct_wheel" : k;
    }).concat(["stick"]) : opt.modes
    function chooseMode(key) {
        if (key === "direct_wheel") {
            if (call("wheelAxis"))
                tell("Wheel axis selected. All virtual axes and buttons now use vJoy.");
        } else
            setVal("steering.mode", key);
    }
    function modeName(key) {
        if (key === "direct_wheel")
            return "Wheel axis · vJoy";
        return key === "stick" ? (p.backend === "xbox" ? "Xbox stick" : "Wheel axis · " + axisName(s.axis)) : H.name(key);
    }
    property string steeringName: modeName(s.mode)
    property string sourceName: f.sim ? "Simulator" : f.controller ? "Gamepad" : "USB wheel"
    property string stateLine: failed ? fault : f.paused ? "Paused • Resume to continue" : dropout ? "Test dropout • Restore in Telemetry" : f.issue || (f.replay ? "Replay • Preview only" : f.sim ? "Preview only" : !f.online ? f.status || "Connecting…" : !f.live ? sourceName + " connected • Preview only" : !f.gate ? "Waiting for " + p.match_exe : "Sending to " + f.exe)
    property int navHeight: compact ? 56 : 73
    property int footHeight: compact ? 52 : 66
    property bool narrow: width < 1190
    property int inset: compact ? 14 : Math.min(40, Math.round(width * .023))
    Rectangle {
        id: top
        height: win.navHeight
        width: parent.width
        color: win.light ? "#ffffff" : Qt.alpha(win.base, .96)
        Rectangle {
            height: 1
            anchors.bottom: parent.bottom
            width: parent.width
            color: win.line
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: win.inset
            anchors.rightMargin: win.inset
            spacing: win.narrow ? 6 : 14
            Row {
                spacing: 8
                Glyph {
                    name: "logo"
                    width: 32
                    height: 32
                    tint: win.accent
                }
                Txt {
                    text: "Wheel Studio"
                    font.pixelSize: 19
                    font.weight: Font.Bold
                    font.letterSpacing: -.6
                    height: 32
                    visible: !win.narrow
                }
            }
            Item {
                Layout.fillWidth: true
            }
            Row {
                id: nav
                height: top.height
                spacing: win.narrow ? 0 : 4
                Repeater {
                    model: [0, 2, 3, 1, 4, 6]
                    AbstractButton {
                        id: tab
                        objectName: "page" + modelData
                        height: win.navHeight
                        width: label.implicitWidth + (win.narrow ? 21 : 32)
                        hoverEnabled: true
                        text: win.pages[modelData]
                        Accessible.name: text
                        onClicked: {
                            if (modelData === 0)
                                win.detailed = false;
                            win.page = modelData;
                        }
                        background: Rectangle {
                            color: tab.hovered || tab.visualFocus ? Qt.alpha(win.accent, .06) : "transparent"
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                height: 3
                                radius: 2
                                color: win.accent
                                width: win.page === modelData ? parent.width - 16 : 0
                                Behavior on width {
                                    NumberAnimation {
                                        duration: win.motion(265)
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                            Behavior on color {
                                ColorAnimation {
                                    duration: win.motion(125)
                                }
                            }
                        }
                        contentItem: Txt {
                            id: label
                            text: tab.text
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: win.narrow ? 13 : 14
                            font.weight: Font.DemiBold
                            color: win.page === modelData ? win.accent : tab.hovered ? win.ink : win.muted
                            Behavior on color {
                                ColorAnimation {
                                    duration: win.motion(145)
                                }
                            }
                        }
                    }
                }
            }
            Item {
                Layout.fillWidth: true
            }
            Pick {
                objectName: "profileSelect"
                Layout.preferredWidth: win.narrow ? 115 : 156
                implicitWidth: 100
                implicitHeight: 36
                model: win.info.names
                labels: win.info.names
                chosen: win.p.profile
                hint: "Active profile. Create or edit one in Profiles."
                onPicked: win.call("select", currentIndex)
            }
            Row {
                spacing: 2
                Repeater {
                    model: [5, 7, 8]
                    Act {
                        objectName: "page" + modelData
                        inset: 8
                        glyph: win.icons[modelData]
                        quiet: true
                        text: modelData === 5 ? "Themes" : ""
                        selected: win.page === modelData
                        hint: win.pages[modelData]
                        onClicked: win.page = modelData
                    }
                }
            }
        }
    }
    ColumnLayout {
        anchors {
            top: top.bottom
            bottom: foot.top
            left: parent.left
            right: parent.right
            leftMargin: win.inset
            rightMargin: win.inset
            topMargin: win.compact ? 12 : 21
            bottomMargin: win.compact ? 12 : 21
        }
        spacing: win.compact ? 9 : 15
        RowLayout {
            visible: win.page !== 0 || win.detailed
            Layout.fillWidth: true
            spacing: 10
            Act {
                glyph: "back"
                hint: "Back to Drive"
                quiet: true
                onClicked: {
                    win.detailed = false;
                    win.page = 0;
                }
            }
            Txt {
                text: win.page === 0 ? "Instruments" : win.pages[win.page]
                font.pixelSize: win.compact ? 21 : 27
                font.bold: true
                font.letterSpacing: -.6
            }
            Txt {
                visible: !win.compact
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.leftMargin: 7
                text: H.descriptions[win.page]
                font.pixelSize: 13
                color: win.muted
            }
            Item {
                Layout.fillWidth: true
                visible: win.compact
            }
            Act {
                glyph: "help"
                text: "Help"
                quiet: true
                onClicked: help.open()
            }
        }
        Loader {
            id: content
            objectName: "pageLoader"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            source: win.page === 0 && !win.detailed ? "Drive.qml" : win.sources[win.page] + ".qml"
            transform: Translate {
                id: slide
            }
            onLoaded: entrance.restart()
            ParallelAnimation {
                id: entrance
                NumberAnimation {
                    target: content
                    property: "opacity"
                    from: .1
                    to: 1
                    duration: win.motion(190)
                }
                NumberAnimation {
                    target: slide
                    property: "y"
                    from: 13
                    to: 0
                    duration: win.motion(275)
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
    Rectangle {
        id: foot
        anchors.bottom: parent.bottom
        width: parent.width
        height: win.footHeight
        color: win.light ? "#ffffff" : Qt.alpha(win.base, .97)
        Rectangle {
            width: parent.width
            height: 1
            color: win.line
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: win.inset
            anchors.rightMargin: win.inset
            spacing: win.compact ? 5 : 9
            Rectangle {
                width: 8
                height: 8
                radius: 4
                color: win.statusColor
            }
            Txt {
                Layout.fillWidth: true
                Layout.minimumWidth: 35
                text: win.stateLine
                font.pixelSize: 13
                color: win.fault || win.f.issue ? win.amber : win.muted
                HoverHandler {
                    id: stateHover
                }
                Hint {
                    visible: stateHover.hovered
                    text: win.stateLine
                }
            }
            Act {
                visible: !!win.f.recording || !!win.f.replay
                danger: true
                glyph: "stop"
                text: ((win.f.recording ? win.f.duration : win.f.playhead) / 1000).toFixed(1) + "s"
                onClicked: win.call("run", "stop")
            }
            Act {
                objectName: "pause"
                glyph: win.f.paused ? "play" : "pause"
                text: win.f.paused ? "Resume" : "Pause"
                selected: !!win.f.paused
                hint: H.system.pause[1] + win.key("pause")
                onClicked: win.act("pause")
            }
            Act {
                glyph: "center"
                text: win.narrow ? "Center" : "Center" + win.key("recenter")
                hint: H.system.recenter[1]
                onClicked: win.act("recenter")
            }
            Act {
                glyph: "hud"
                text: win.narrow ? "" : "HUD"
                selected: !!win.f.overlay
                hint: H.system.overlay[1] + win.key("overlay")
                onClicked: win.act("overlay")
            }
            Rectangle {
                width: 1
                height: 21
                color: win.edge
                Layout.leftMargin: 4
                Layout.rightMargin: 4
            }
            Act {
                objectName: "undo"
                enabled: win.info.canUndo
                glyph: "undo"
                quiet: true
                inset: 6
                hint: "Undo profile edit   Ctrl+Z"
                onClicked: win.call("undo")
            }
            Act {
                objectName: "redo"
                enabled: win.info.canRedo
                glyph: "redo"
                quiet: true
                inset: 6
                hint: "Redo profile edit   Ctrl+Y"
                onClicked: win.call("redo")
            }
            Act {
                objectName: "save"
                text: win.info.dirty ? "Save changes" : "Save"
                glyph: "save"
                primary: win.info.dirty
                onClicked: win.call("save")
            }
            Act {
                visible: !!win.f.live
                danger: true
                text: "Disarm"
                onClicked: win.call("arm", false)
            }
            Act {
                text: "Release all" + win.key("panic")
                glyph: "stop"
                danger: true
                hint: H.system.panic[1]
                onClicked: win.act("panic")
            }
        }
    }
    Popup {
        id: help
        parent: Overlay.overlay
        modal: true
        focus: true
        anchors.centerIn: parent
        width: 540
        height: Math.min(560, win.height - 40)
        padding: 0
        background: Panel {}
        Sheet {
            anchors.fill: parent
            RowLayout {
                width: parent.width
                Heading {
                    text: win.pages[win.page]
                    Layout.fillWidth: true
                }
                Act {
                    text: "Close"
                    onClicked: help.close()
                }
            }
            Note {
                text: H.descriptions[win.page]
                color: win.accent
            }
            Note {
                text: ["Drag the wheel left or right. Drag a pedal bar to test an analog reading. Hold a switch to test its action. Run the demo for automatic movement. Use Setup guide to connect real hardware.", "Choose a pin, choose an action, then select a key or capture one. Hold the test button in Simulator. A Studio shortcut assigned directly to a pin takes priority.", "Pick a mode that your game supports. Set the total wheel travel, then calibrate or use the test slider. Hover any setting to see an explanation. The graph shows the mapped response.", "Choose the lever and its input. Calibrate by recording released and fully pressed. Click sends one tap. Hold stays down. Analog sends travel to a game axis.", "Duplicate Road to start a game profile. Choose the game executable and save. Profiles that match the foreground game can switch automatically while USB is connected.", "Try a preset or choose a local background. Set switch labels, icons and colors. Drag the four instrument panels into a different order. Save to keep your choices.", "Lost counts invalid encoder transitions. Rejected counts jumps over 400. Frequent reversals near rest suggest contact bounce. Drop serial lets you test the one-second safety timeout.", "Connect a board before arming outputs. Select vJoy for a wheel axis, or choose mouse or keyboard steering without a driver. Keep focus protection on. Re-arm after reconnecting.", "Pick the simulator for a safe practice run or plug in your flashed board. You can leave the guide and return at any point."][win.page]
            }
            Heading {
                text: "Global shortcuts"
            }
            Repeater {
                model: win.opt.system
                RowLayout {
                    width: parent.width
                    visible: !!win.p.system[modelData].hotkey
                    Txt {
                        Layout.preferredWidth: 58
                        text: win.p.system[modelData].hotkey.toUpperCase()
                        color: win.accent
                        font.bold: true
                    }
                    Txt {
                        Layout.fillWidth: true
                        text: H.system[modelData][0]
                    }
                }
            }
            Note {
                text: "Close the window to keep driving from the tray. To stop Wheel Studio, choose Exit in Settings or the tray menu."
            }
            Act {
                text: "Setup guide"
                glyph: "arrow"
                primary: true
                onClicked: {
                    help.close();
                    win.page = 8;
                }
            }
        }
    }
    Popup {
        id: confirmArm
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 500
        height: Math.min(win.height - 25, armBody.implicitHeight + 55)
        modal: true
        focus: true
        padding: 23
        background: Panel {}
        Column {
            id: armBody
            width: parent.width
            spacing: 14
            Heading {
                text: "Enable real game input?"
            }
            Note {
                visible: win.info.warnings.length > 0
                text: win.info.warnings.join("\n")
                color: win.amber
            }
            Note {
                text: win.p.focus_only ? "Keys and motion will be sent while " + win.p.match_exe + " has focus. Center the wheel before driving." : "Focus protection is off. Any window, including this one, may receive input."
                color: win.p.focus_only ? win.ink : win.amber
            }
            Note {
                text: "Release all" + win.key("panic") + " stops inputs and pauses."
            }
            Row {
                spacing: 9
                Act {
                    text: "Cancel"
                    onClicked: confirmArm.close()
                }
                Act {
                    text: "Arm outputs"
                    primary: true
                    onClicked: {
                        win.call("arm", true);
                        confirmArm.close();
                    }
                }
            }
        }
    }
    Rectangle {
        visible: win.captureOpen
        anchors.fill: parent
        color: "#e710131c"
        z: 12
        Txt {
            anchors.centerIn: parent
            text: "Press a key now    /    Click to cancel"
            font.pixelSize: 22
            color: "white"
        }
        MouseArea {
            anchors.fill: parent
            onClicked: win.captureOpen = false
        }
    }
    Panel {
        parent: Overlay.overlay
        visible: !!win.notice
        onVisibleChanged: if (visible)
            toastIn.restart()
        NumberAnimation on opacity {
            id: toastIn
            from: 0
            to: 1
            duration: win.motion(160)
            running: false
        }
        width: Math.min(640, toastLabel.implicitWidth + 48)
        height: Math.max(46, toastLabel.contentHeight + 20)
        border.color: win.accent
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: win.footHeight + 15
        z: 150
        Txt {
            id: toastLabel
            x: 18
            width: parent.width - 36
            anchors.verticalCenter: parent.verticalCenter
            text: win.notice
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }
        MouseArea {
            anchors.fill: parent
            onClicked: win.notice = ""
        }
    }
    Timer {
        interval: 260
        running: win.initial.smoke
        repeat: true
        onTriggered: {
            if (content.status !== Loader.Ready) {
                win.call("smoke", 4);
                stop();
                return;
            }
            if (win.page === 8) {
                win.call("smoke", win.f.online ? 0 : 5);
                stop();
            } else
                win.page++;
        }
    }
}
