import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
ColumnLayout {
    id:pedals
    property int slot:win.pedalSlot
    property string path:slot?"pedals."+(slot-1)+".":"handbrake."
    property var cfg:slot?win.p.pedals[slot-1]:win.p.handbrake
    property bool digital:cfg.mode==="click"||cfg.mode==="hold"
    spacing:win.gap
    Row {
        spacing:7
        Repeater {model:win.pedalNames;Act {objectName:"pedal"+index;text:modelData;primary:index===pedals.slot;hint:"View and change the "+modelData.toLowerCase()+" input.";onClicked:win.pedalSlot=index}}
    }
    RowLayout {
        Layout.fillWidth:true;Layout.fillHeight:true;spacing:win.gap
        Sheet {
            Layout.fillWidth:true;Layout.fillHeight:true
            Heading {text:win.pedalNames[pedals.slot]+" mapping"}
            Tag {text:"INPUT PIN AND ACTION"}
            Row {
                spacing:10
                Pick {model:["A0","A1","A2","A3"];width:90;chosen:pedals.cfg.input;hint:"Choose the physical analog pin the potentiometer uses.";onPicked:function(v){win.setVal(pedals.path+"input",v)}}
                Pick {objectName:"leverMode";model:["off","click","hold","analog"];labels:["Monitor only","Tap a key","Hold a key","Analog axis"];chosen:pedals.cfg.mode;hint:"Choose how this lever controls your game.";onPicked:function(v){win.setVal(pedals.path+"mode",v)}}
            }
            Note {text:({off:"The bar shows movement. Pick an action to send input.",click:"Tap once when the lever reaches Engage. Return below Release to re-arm.",hold:"Hold the selected key above Engage. Let go when the lever drops below Release.",analog:"Send continuous travel to a controller axis. Choose an unused axis."})[pedals.cfg.mode]}
            KeyPick {visible:pedals.digital;val:pedals.cfg.key;onSelected:function(k){win.setVal(pedals.path+"key",k)}}
            Adjust {visible:pedals.digital;title:"Engage (%)";path:pedals.path+"engage_pct";lo:1}
            Adjust {visible:pedals.cfg.mode==="click"&&pedals.cfg.both_ends;title:"Bottom end (%)";path:pedals.path+"low_end_pct";hi:99}
            Adjust {visible:pedals.digital&&(pedals.cfg.mode!=="click"||!pedals.cfg.both_ends);title:"Release (%)";path:pedals.path+"release_pct";hi:99}
            Adjust {visible:pedals.cfg.mode==="click";title:"Tap length (ms)";path:pedals.path+"tap_ms";lo:1;hi:1000}
            Toggle {visible:pedals.cfg.mode==="click"&&!pedals.cfg.both_ends;text:"Also tap on release";hint:"Send one more tap when the lever drops to the release threshold.";checked:pedals.cfg.tap_on_release;onClicked:win.setVal(pedals.path+"tap_on_release",checked)}
            Toggle {visible:pedals.cfg.mode==="click";text:"Tap at both ends";hint:"For toggle-style handbrakes. Trigger once at the top and again only at the bottom.";checked:pedals.cfg.both_ends;onClicked:win.setVal(pedals.path+"both_ends",checked)}
            Pick {visible:pedals.cfg.mode==="analog";model:win.opt.axes;chosen:pedals.cfg.axis;hint:"Use a trigger for a pedal. Choose an unused axis for each control.";onPicked:function(v){win.setVal(pedals.path+"axis",v)}}
            Adjust {visible:pedals.cfg.mode==="analog";title:"Axis curve";path:pedals.path+"curve";lo:.1;hi:5;step:.05;detailed:true}
        }
        Sheet {
            Layout.preferredWidth:win.compact?322:390;Layout.fillHeight:true
            Heading {text:"Live travel"}
            PedalBar {width:parent.width;slot:pedals.slot;height:44}
            Note {text:win.f.sim?"Drag the bar to test this input. Start at zero, then move past the white mark.":"Release the lever before your first test."}
            Txt {text:"Raw reading   "+((win.f.raw||{})[pedals.cfg.input]===undefined?"—":win.f.raw[pedals.cfg.input]);color:win.accent}
            Note {text:"Last action   "+((win.f.events||[]).slice(-1).join("")||"Waiting for input")}
            Heading {text:"Calibration"}
            Note {text:"Record the released and pressed positions. Use the limits below for fine adjustments."}
            Act {objectName:"calibratePedal";text:"Calibrate";glyph:"center";primary:true;onClicked:win.calibrate(false,pedals.slot)}
            Toggle {text:"Invert travel";hint:"Reverse the reading if it decreases as you press.";checked:pedals.cfg.invert;onClicked:win.setVal(pedals.path+"invert",checked)}
            Adjust {title:"Raw min";path:pedals.path+"minimum";hi:1022}
            Adjust {title:"Raw max";path:pedals.path+"maximum";lo:1;hi:1023}
        }
    }
}
