import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H
ApplicationWindow {
    id:win
    objectName:"studio"
    width:Math.min(1320,Screen.desktopAvailableWidth-30)
    height:Math.min(872,Screen.desktopAvailableHeight-54)
    minimumWidth:940; minimumHeight:600
    title:"Wheel Studio"
    property var initial:backend.initial()
    property var info:initial.info
    property var opt:initial.options
    property var p:info.profile
    property var s:p.steering
    property var f:({sim:true})
    property bool light:p.theme.preset==="minimal"
    property bool neon:p.theme.preset==="neon"
    property bool glass:p.theme.preset==="glass"
    property bool compact:width<1150||height<730
    property color accent:p.theme.accent
    property color ink:light?"#142136":"#f4f6fb"
    property color muted:light?"#475c73":"#a1abbd"
    property color base:light?"#edf1f5":neon?"#0b0816":"#0d1016"
    property color card:light?"#ffffff":neon?"#ef191529":glass?"#b41b2938":p.theme.background==="solid"?"#171b23":"#e4171b23"
    property color raised:light?"#edf2f7":neon?"#29203f":"#232936"
    property color line:light?"#d9e1eb":neon?"#3c3153":"#2b3240"
    property color edge:light?"#c9d5e0":neon?"#453960":"#343e50"
    property color red:light?"#c12938":"#ff8684"
    property color amber:light?"#955400":"#ffbd73"
    property color blue:light?"#226ac2":"#83b4ff"
    property real speed:p.theme.speed
    property var pages:H.titles
    property var sources:["Dashboard","Pins","Steering","Pedals","Profiles","Appearance","Diagnostics","Settings","Guide"]
    property var icons:["home","pin","wheel","pedals","profile","paint","pulse","settings","help"]
    property var pedalNames:["Handbrake","Throttle","Brake","Clutch"]
    property int page:0
    property int pedalSlot:0
    property int guideStep:0
    property string selectedPin:"D7"
    property var sim:[0,0,0,0,0,0]
    property bool dropout:false
    property bool demo:false
    property bool captureOpen:false
    property var captureTarget
    property bool trayReady:false
    property string notice:""
    property string fault:""
    property bool failed:false
    property string status:failed?"Engine stopped":f.paused?"Paused":f.sim?dropout?"Simulated dropout":"Simulator":!f.online?"Connecting…":!f.live?"USB preview":!f.gate?"Waiting for game":"Live output"
    property color statusColor:failed?red:f.paused||dropout?amber:f.sim?blue:accent
    property int pad:compact?16:26
    property int gap:compact?12:18
    onCaptureOpenChanged:call("capture",captureOpen)
    onActiveChanged:if(!active&&captureOpen)captureOpen=false
    onVisibleChanged:if(!visible&&demo)stopDemo()
    onClosing:function(close){if(trayReady){close.accepted=false;captureOpen=false;hide()}}
    onPageChanged:{if(page!==0)stopDemo();captureOpen=false}
    visible:!initial.smoke
    color:base
    font.family:"Segoe UI"
    palette.window:card;palette.base:base;palette.button:raised;palette.buttonText:ink;palette.text:ink;palette.windowText:ink;palette.highlight:accent;palette.highlightedText:contrast(accent)
    function contrast(c){return c.r*.3+c.g*.59+c.b*.11>.53?"#10160f":"#ffffff"}
    function tip(t){return H.tip(t)}
    function friendly(t){return H.name(t)}
    function explain(t){return H.explain(t)}
    function get(k){return k.split(".").reduce(function(o,part){return o[part]},p)}
    function setVal(k,v){return call("edit",[k,v])}
    function call(op,v){return backend.perform(op,JSON.stringify(v===undefined?null:v))}
    function key(a){var k=p.system[a].hotkey;return k?"  ·  "+k.toUpperCase():""}
    function act(a){if(a==="panic"||a==="pause"||a==="recenter")stopDemo();call("action",a)}
    function tell(t){notice=t;toast.restart()}
    function calibrate(w,i){stopDemo();wizard.begin(w,i)}
    function resetInputs(){
        stopDemo();dropout=false;call("silent",false)
        sendSim([0,0,0,0,0,0]);call("action","recenter")
    }
    function openPedal(i){pedalSlot=i;page=3}
    function editPin(k){selectedPin=k;page=1}
    function sendSim(a){sim=a;call("sim",a)}
    function simVal(i,v){if(!f.sim)return;demo=false;var a=sim.slice();a[i]=Math.round(v);sendSim(a)}
    function pinSim(i,on){if(f.sim)simVal(1,on?sim[1]|(1<<i):sim[1]&~(1<<i))}
    function stopDemo(){if(demo){demo=false;sendSim([0,0,0,0,0,0])}}
    function source(simulated,port){
        stopDemo();dropout=false;sim=[0,0,0,0,0,0]
        return call("source",[simulated,port||"Auto"])
    }
    function arm(){if(f.live)call("arm",false);else confirmArm.open()}
    function profileName(i){return info.names[i]}
    function bindingFor(k){
        for(var a of opt.system)if(p.system[a].pin===k)return H.system[a][0]
        var b=p.buttons[k]
        if(!b||b.type==="none")return "Unassigned"
        if(b.type==="pad")return "Pad "+b.pad
        if(b.type==="system")return H.system[b.action][0]
        return ["tap","hold","long","double","turbo","toggle"].indexOf(b.type)>=0?friendly(b.key):H.actions[b.type][0]
    }
    function buttonHint(k){return k+"  ·  "+bindingFor(k)+". "+(f.sim?"Hold to simulate. ":"")+"Edit on Pins & buttons."}
    Timer {
        running:win.demo&&win.visible&&win.f.sim&&!win.f.paused;repeat:true;interval:24
        property real time:0
        onTriggered:{
            time+=.024
            var a=win.s.full_lock_counts
            win.sendSim([Math.round(Math.sin(time*1.15)*a*.74),Math.cos(time*2)>.65?4:Math.sin(time*2)>.76?128:0,
                Math.round(1023*Math.pow(Math.max(0,Math.sin(time*1.45)),5)),Math.round(512+480*Math.sin(time*2)),Math.round(800*Math.max(0,Math.cos(time*2))),Math.round(750*Math.max(0,Math.sin(time*3.1)))])
        }
    }
    Timer {id:toast;interval:4300;onTriggered:win.notice=""}
    Connections {
        target:backend
        function onFrame(data){win.f=data}
        function onChanged(data){win.info=data}
        function onCaptured(name){if(win.captureTarget)win.captureTarget.selected(name);win.captureOpen=false}
        function onMessage(text){win.tell(text)}
        function onFailure(text){win.failed=true;win.fault=text}
    }
    Component.onCompleted:if(initial.notice)tell(initial.notice)
    Backdrop {anchors.fill:parent}
    Hud {}
    Wizard {id:wizard}
    Rectangle {
        id:nav
        width:win.compact?184:216
        height:parent.height
        color:win.light?"#fafbfc":Qt.darker(win.card,1.23)
        Rectangle {width:1;height:parent.height;anchors.right:parent.right;color:win.line}
        Column {
            anchors.fill:parent;anchors.margins:win.compact?12:16
            spacing:win.compact?3:5
            Row {
                height:win.compact?52:76;spacing:10;leftPadding:5;topPadding:8
                Rectangle {
                    width:34;height:34;radius:10;color:win.accent
                    Glyph {anchors.centerIn:parent;name:"logo";width:23;height:23;tint:win.contrast(win.accent)}
                }
                Txt {text:"Wheel Studio";height:34;font.pixelSize:win.compact?17:19;font.bold:true;font.letterSpacing:-.45}
            }
            Repeater {
                model:win.pages
                Column {
                    width:parent.width;spacing:4
                    Item {
                        width:parent.width;visible:index===0||index===4
                        height:index===0?22:win.compact?26:37
                        Tag {anchors.bottom:parent.bottom;anchors.bottomMargin:4;x:11;text:index===0?"CONTROLS":"STUDIO";font.pixelSize:10}
                    }
                    Act {
                        objectName:"page"+index
                        width:parent.width;height:win.compact?34:42
                        glyph:win.icons[index];text:modelData;leftAlign:true;inset:10
                        quiet:true;selected:win.page===index;size:win.compact?12:13
                        hint:H.descriptions[index]
                        onClicked:win.page=index
                    }
                }
            }
        }
        Column {
            width:parent.width-28;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:16;spacing:9
            Tag {text:"PROFILE";x:5}
            Pick {objectName:"profileSelect";width:parent.width;model:win.info.names;labels:win.info.names;chosen:win.p.profile;hint:"Switch controls and theme together. Edit profiles on the Profiles page.";onPicked:win.call("select",currentIndex)}
            Act {width:parent.width;text:"Release all"+win.key("panic");glyph:"stop";danger:true;hint:H.system.panic[1];onClicked:win.act("panic")}
        }
    }
    ColumnLayout {
        anchors {left:nav.right;right:parent.right;top:parent.top;bottom:parent.bottom;leftMargin:win.pad;rightMargin:win.pad;topMargin:win.compact?12:20;bottomMargin:12}
        spacing:win.compact?10:15
        RowLayout {
            Layout.fillWidth:true;spacing:8
            Txt {text:win.pages[win.page];font.pixelSize:win.compact?23:28;font.bold:true;font.letterSpacing:-.65;Layout.fillWidth:true}
            Act {text:win.status;glyph:win.f.sim?"play":"usb";selected:true;tint:win.statusColor;hint:"Open hardware settings. "+(win.f.live?"Real outputs are armed.":"You are testing without sending keys to Windows.");onClicked:win.page=7}
            Act {objectName:"pause";glyph:win.f.paused?"play":"pause";text:win.f.paused?"Resume":"Pause";hint:H.system.pause[1]+win.key("pause");onClicked:win.act("pause")}
            Act {glyph:"hud";selected:!!win.f.overlay;text:win.compact?"":"HUD";hint:H.system.overlay[1]+win.key("overlay");onClicked:win.act("overlay")}
            Act {objectName:"save";text:win.info.dirty?"Save changes":"Save";glyph:"save";primary:win.info.dirty;onClicked:win.call("save")}
        }
        Rectangle {
            property string label:win.fault||win.f.issue||(win.f.paused?"Outputs paused. Choose Resume to start again.":win.dropout?"Serial dropout is on. Restore it in Diagnostics.":"")
            visible:!!label;Layout.fillWidth:true;Layout.preferredHeight:38;radius:8;color:Qt.alpha(win.amber,.12)
            Txt {anchors.fill:parent;anchors.leftMargin:12;anchors.rightMargin:12;text:parent.label;color:win.amber;font.pixelSize:13}
        }
        Loader {id:content;objectName:"pageLoader";Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:0;source:win.sources[win.page]+".qml"}
        RowLayout {
            Layout.fillWidth:true;spacing:8
            Rectangle {width:7;height:7;radius:4;color:win.statusColor}
            Txt {text:win.f.live?(win.f.gate?"Sending to "+win.f.exe:"Waiting for "+win.p.match_exe):"Preview only";color:win.muted;font.pixelSize:12;Layout.maximumWidth:220}
            Txt {text:"  /  "+win.friendly(win.s.mode)+"   "+(win.f.down&&win.f.down.length?"•   "+win.f.down.join(" + "):"");font.pixelSize:12;color:win.muted;Layout.fillWidth:true}
            Act {glyph:"center";text:"Center"+win.key("recenter");quiet:true;height:27;hint:H.system.recenter[1];onClicked:win.act("recenter")}
            Act {glyph:"help";text:"Help";quiet:true;height:27;hint:"Read instructions for this page and see global shortcuts.";onClicked:help.open()}
        }
    }
    Popup {
        id:help;parent:Overlay.overlay;modal:true;focus:true;anchors.centerIn:parent;width:540;height:Math.min(560,win.height-40);padding:0
        background:Panel {}
        Sheet {
            anchors.fill:parent
            RowLayout {width:parent.width;Heading {text:win.pages[win.page];Layout.fillWidth:true}Act {text:"Close";onClicked:help.close()}}
            Note {text:H.descriptions[win.page];color:win.accent}
            Note {text:[
                "Drag the wheel left or right. Drag a pedal bar to test an analog reading. Hold a switch to test its action. Run the demo for automatic movement. Use Setup guide to connect real hardware.",
                "Choose a pin, choose an action, then select a key or capture one. Hold the test button in Simulator. A Studio shortcut assigned directly to a pin takes priority.",
                "Pick a mode that your game supports. Set the total wheel travel, then calibrate or use the test slider. Hover any setting to see an explanation. The test lane shows the mapped response.",
                "Choose the lever and its input. Calibrate by recording released and fully pressed. Click sends one tap. Hold stays down. Analog sends an axis to a virtual controller.",
                "Duplicate Road to start a game profile. Choose the game executable and save. Profiles that match the foreground game can switch automatically while USB is connected.",
                "Try a preset or choose a local background. Set switch labels, icons and colors. Drag the four dashboard cards into a different order. Save to keep your choices.",
                "Lost counts invalid encoder transitions. Rejected counts jumps over 400. Frequent reversals near rest suggest contact bounce. Drop serial lets you test the one-second safety timeout.",
                "Connect a board before arming outputs. Select the Xbox or vJoy driver only if your bindings need a gamepad. Keep focus protection on. Re-arm after reconnecting.",
                "Pick the simulator for a safe practice run or plug in your flashed board. You can leave the guide and return at any point."
            ][win.page]}
            Heading {text:"Global shortcuts"}
            Repeater {
                model:win.opt.system
                RowLayout {
                    width:parent.width;visible:!!win.p.system[modelData].hotkey
                    Txt {Layout.preferredWidth:58;text:win.p.system[modelData].hotkey.toUpperCase();color:win.accent;font.bold:true}
                    Txt {Layout.fillWidth:true;text:H.system[modelData][0]}
                }
            }
            Note {text:"Close the window to keep driving from the tray. To stop Wheel Studio, choose Exit in Settings or the tray menu."}
            Act {text:"Setup guide";glyph:"arrow";primary:true;onClicked:{help.close();win.page=8}}
        }
    }
    Popup {
        id:confirmArm;parent:Overlay.overlay;anchors.centerIn:parent;width:460;height:252;modal:true;focus:true;padding:23
        background:Panel {}
        Column {
            width:parent.width;spacing:14
            Heading {text:"Enable real game input?"}
            Note {text:win.p.focus_only?"Keys and motion will be sent while "+win.p.match_exe+" has focus. Center the wheel before driving.":"Focus protection is off. Any window, including this one, may receive input.";color:win.p.focus_only?win.ink:win.amber}
            Note {text:"Release all"+win.key("panic")+" stops inputs and pauses."}
            Row {spacing:9;Act {text:"Cancel";onClicked:confirmArm.close()}Act {text:"Arm outputs";primary:true;onClicked:{win.call("arm",true);confirmArm.close()}}}
        }
    }
    Rectangle {
        visible:win.captureOpen;anchors.fill:parent;color:"#e710131c";z:12
        Txt {anchors.centerIn:parent;text:"Press a key now    /    Click to cancel";font.pixelSize:22;color:"white"}
        MouseArea {anchors.fill:parent;onClicked:win.captureOpen=false}
    }
    Panel {
        parent:Overlay.overlay;visible:!!win.notice;width:Math.min(640,toastLabel.implicitWidth+48);height:Math.max(46,toastLabel.contentHeight+20);border.color:win.accent
        anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:46;z:150
        Txt {id:toastLabel;x:18;width:parent.width-36;anchors.verticalCenter:parent.verticalCenter;text:win.notice;wrapMode:Text.Wrap;elide:Text.ElideNone}
        MouseArea {anchors.fill:parent;onClicked:win.notice=""}
    }
    Timer {
        interval:260;running:win.initial.smoke;repeat:true
        onTriggered:{
            if(content.status!==Loader.Ready){win.call("smoke",4);stop();return}
            if(win.page===8){win.call("smoke",win.f.online?0:5);stop()}
            else win.page++
        }
    }
}
