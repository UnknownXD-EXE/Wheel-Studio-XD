import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H
RowLayout {
    id:steer
    spacing:win.gap
    property var cfg:win.s
    property string mode:cfg.mode
    Sheet {
        Layout.fillWidth:true;Layout.fillHeight:true
        Heading {text:"Steering method"}
        Row {
            spacing:8
            Pick {objectName:"steeringMode";width:Math.min(245,parent.parent.width-116);hint:"Choose the control your game expects. The live preview updates immediately.";model:win.opt.modes; chosen:steer.mode;onPicked:function(value){win.setVal("steering.mode",value)}}
            Pick {width:104;labels:["270°","540°","900°"];hint:"Total rotation from full left to full right.";model:["270","540","900"];chosen:win.s.angle;onPicked:function(value){win.setVal("steering.angle",Number(value))}}
        }
        Note {text:H.modes[steer.mode][1]}
        Row {spacing:18
            Act {objectName:"calibrateSteering";text:"Calibrate";glyph:"center";onClicked:win.calibrate(true,0)}
            Toggle {text:"Invert wheel";hint:"Use if the on-screen wheel goes the wrong way.";checked:win.s.invert;onClicked:win.setVal("steering.invert",checked)}
        }
        Tag {text:"RESPONSE"}
        Adjust {title:"Counts per turn";path:"steering.counts_per_turn";lo:1;hi:2000;step:.1}
        Adjust {title:"Center deadzone";path:"steering.center_deadzone_counts";hi:Math.floor(win.s.full_lock_counts*.9)}
        Adjust {visible:steer.mode!=="keys_tap";title:"Smoothing (ms)";path:"steering.smoothing_ms";hi:250}
        Adjust {visible:steer.mode!=="keys_tap";title:"Curve exponent";path:"steering.curve";lo:.1;hi:5;step:.05}
        Adjust {visible:steer.mode!=="keys_tap";title:"Sensitivity";path:"steering.sensitivity";lo:.05;hi:5;step:.05}
        Tag {text:"MODE SETTINGS";visible:steer.mode!=="cursor"}
        Adjust {visible:["stick","rate"].indexOf(steer.mode)>=0;title:"Stick offset";detailed:true;path:"steering.offset";hi:32766}
        Adjust {visible:steer.mode==="rate";title:"Travel / second";path:"steering.rate";lo:.01;hi:10;step:.01}
        Adjust {visible:steer.mode==="mouse";title:"Pixels / count";path:"steering.pixels_per_count";lo:.1;hi:200;step:.1}
        Adjust {visible:steer.mode==="mouse";title:"Mouse lag (ms)";path:"steering.tau_ms";hi:250}
        Adjust {visible:steer.mode==="mouse";title:"Lock px (0 = off)";path:"steering.game_full_lock_px";hi:20000}
        Toggle {hint:"Send the opposite of the net pixels on Center. Turn off to reset only the tracker.";visible:steer.mode==="mouse";text:"Unwind on recenter";checked:win.s.unwind;onClicked:win.setVal("steering.unwind",checked)}
        Repeater {
            model:["left_key","right_key"]
            Row {visible:steer.mode.indexOf("keys_")===0;spacing:6
                Txt {text:index?"Right":"Left";width:65;height:36}
                KeyPick {val:win.s[modelData];onSelected:function(k){win.setVal("steering."+modelData,k)}}
            }
        }
        Pick {visible:["keys_hold","keys_tap"].indexOf(steer.mode)>=0;model:["counts","degrees"];chosen:win.s.units;onPicked:function(value){win.setVal("steering.units",value)}}
        Adjust {visible:["keys_hold","keys_tap"].indexOf(steer.mode)>=0;title:"Press threshold";path:"steering.press";lo:.1;hi:150;step:.1}
        Adjust {visible:steer.mode==="keys_hold";title:"Release threshold";path:"steering.release";hi:150;step:.1}
        Adjust {visible:steer.mode==="keys_pwm";title:"Period (ms)";path:"steering.pwm_period_ms";lo:20;hi:150}
        Adjust {visible:steer.mode==="keys_tap";title:"Counts per tap";path:"steering.every";lo:1;hi:50}
        Adjust {visible:["keys_tap","zones"].indexOf(steer.mode)>=0;title:"Tap (ms)";path:"steering.tap_ms";lo:1;hi:500}
        Toggle {hint:"Tap the opposite key when returning to center.";visible:steer.mode==="keys_tap";text:"Tap on return";checked:win.s.return_taps;onClicked:win.setVal("steering.return_taps",checked)}
        Repeater {
            model:3
            Column {
                property string path:"steering.zones."+index+"."
                visible:steer.mode==="zones";width:parent.width;spacing:5
                Heading {text:["Light","Medium","Full"][index]+"   /   Left, right"}
                KeyPick {val:win.s.zones[index].left;onSelected:function(k){win.setVal(parent.path+"left",k)}}
                KeyPick {val:win.s.zones[index].right;onSelected:function(k){win.setVal(parent.path+"right",k)}}
                Adjust {title:"Taps / sec";path:parent.path+"hz";lo:1;hi:40}
            }
        }
    }
    Sheet {
        Layout.preferredWidth:win.compact?300:385;
        Heading {text:"Live test"}
        Note {text:win.f.sim?"Drag to turn. The marker shows how far the wheel is from center.":"Turn your wheel to check the response."}
        Track {objectName:"turnTest";width:parent.width;visible:!!win.f.sim;from:-Math.ceil(win.s.full_lock_counts);to:-from;stepSize:1;centered:true;value:win.sim[0];hint:"Move the simulated encoder left or right.";onMoved:win.simVal(0,value)}
        Row {spacing:8
            Act {text:"Center";glyph:"center";onClicked:win.act("recenter")}
            Txt {height:38;text:Math.round(win.f.angle||0)+"°    "+(win.f.down||[]).join(" + ");color:win.accent;width:140}
        }
        Item {height:4;width:1}
        Layout.fillHeight:true
        Heading {text:"Response   /   "+Math.round((win.f.value||0)*100)+"%"}
        Canvas {
            id:curve
            width:parent.width;height:153
            property var settings:win.s
            property real angle:win.f.angle||0
            onSettingsChanged:requestPaint()
            onAngleChanged:requestPaint()
            onPaint:{
                var ctx=getContext("2d"), s=settings, w=width,h=height
                ctx.clearRect(0,0,w,h)
                ctx.strokeStyle=win.line;ctx.lineWidth=1;ctx.beginPath()
                for(var i=0;i<=4;i++){ctx.moveTo(0,i*h/4);ctx.lineTo(w,i*h/4);ctx.moveTo(i*w/4,0);ctx.lineTo(i*w/4,h)}
                ctx.stroke();ctx.beginPath();ctx.strokeStyle=win.accent;ctx.lineWidth=2
                var dz=s.center_deadzone_counts/s.full_lock_counts, off=(s.mode==="stick"||s.mode==="rate")?s.offset/32767:0
                for(i=0;i<=w;i++){
                    var u=Math.max(0,(i/w-dz)/(1-dz)), y=Math.pow(Math.min(1,u*s.sensitivity),s.curve)
                    ctx.lineTo(i,h-2-(h-4)*(y?off+(1-off)*y:0))
                }
                ctx.stroke();ctx.fillStyle=win.ink;ctx.fillRect(Math.min(w-3,Math.abs(angle)*2*w/s.angle),0,3,h)
            }
        }
        Txt {text:"0°                                     "+(win.s.angle/2)+"°  lock";color:win.muted}
        Row {spacing:8;visible:steer.mode==="rate"||steer.mode==="stick"
            Act {text:"− 250";hint:H.system.dz_down[1];onClicked:win.act("dz_down")}
            Txt {text:"Offset  "+win.s.offset;height:36}
            Act {objectName:"offsetUp";text:"+ 250";hint:H.system.dz_up[1];onClicked:win.act("dz_up")}
        }
        Heading {text:"Test lane"}
        Rectangle {
            width:parent.width;height:92;radius:10;color:win.base;clip:true
            Repeater {model:10;Rectangle {width:16;height:2;y:45;x:index*34;color:win.line}}
            Rectangle {
                width:28;height:50;radius:7;color:win.accent;y:20
                x:(parent.width-width)*(1+(win.f.value||0))/2
                rotation:(win.f.value||0)*22
                Behavior on x {NumberAnimation {duration:65/win.speed}}
                Rectangle {x:4;y:10;width:20;height:12;color:win.base;radius:4}
            }
        }
        Txt {text:"Stick X   "+Math.round(((win.f.axes||{}).LX||0)*32767)+"   •   Net px   "+(win.f.net||0);color:win.muted}
        Act {visible:!!win.f.live;text:"Disarm for sandbox";hint:"Stop real output and keep watching the wheel.";onClicked:win.call("arm",false)}
    }
}
