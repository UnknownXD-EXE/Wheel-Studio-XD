import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Sheet {
    Note {text:"Watch the signal from the board. A high loop peak means the engine had a long gap between updates."}
    Heading {text:(win.f.firmware||win.f.status||"Starting")+"    /    "+(win.f.reason||"Streaming")}
    Row {
        spacing:14
        Repeater {
            model:["Raw count","Position","Reversals","Lost","Rejected","Bad lines"]
            Column {
                width:(parent.parent.width-72)/6; spacing:4
                Txt {text:modelData;color:win.muted}
                Txt {text:[win.f.word,win.f.count,win.f.jitter,win.f.lost,win.f.glitches,win.f.bad][index]||0;font.pixelSize:18;font.bold:true}
            }
        }
    }
    Txt {text:"Raw   "+JSON.stringify(win.f.raw||{})+"     •     Mask   0x"+("0000"+(win.f.mask||0).toString(16)).slice(-4).toUpperCase()}
    Txt {text:"Loop peak   "+(win.f.gap||0)+" ms     /     Process   "+(win.f.cost||0)+" ms     /     Data age   "+(win.f.age||0)+" ms";color:win.accent}
    Canvas {
        width:parent.width;height:115
        property var series:win.f.samples||[]
        onSeriesChanged:requestPaint()
        onPaint:{
            var ctx=getContext("2d")
            ctx.clearRect(0,0,width,height)
            var m=Math.max(5,Math.ceil(Math.max.apply(null,series)))
            ctx.strokeStyle=win.line;ctx.lineWidth=1;ctx.beginPath()
            for(var i=0;i<=4;i++){ctx.moveTo(0,height*i/4);ctx.lineTo(width,height*i/4)}
            ctx.stroke();ctx.fillStyle=win.muted;ctx.font="12px sans-serif";ctx.fillText("Loop peak   /   "+m+" ms",8,16)
            ctx.strokeStyle=win.accent;ctx.lineWidth=2;ctx.beginPath()
            for(i=0;i<series.length;i++)ctx.lineTo(i*width/150,height-series[i]*height/m)
            ctx.stroke()
        }
    }
    Row {
        spacing:8
        Heading {text:"Serial traffic"}
        Toggle {id:freeze;text:"Freeze";hint:"Pause the log display without stopping the engine."}
        Toggle {visible:!!win.f.sim;objectName:"drop";text:"Drop serial";checked:win.dropout;hint:"Simulate missing data. After one second all outputs clear. Turn off to restore the feed.";onClicked:{win.stopDemo();win.dropout=checked;win.call("silent",checked)}}
        Toggle {visible:!win.f.sim;text:"D13 LED";hint:"Test the Arduino onboard light. Requires the supplied firmware.";onClicked:win.call("led",checked)}
    }
    Rectangle {
        width:parent.width;height:215;radius:8;color:win.base
        Flickable {
            id:logview;anchors.fill:parent;anchors.margins:10;clip:true
            contentHeight:logtext.implicitHeight;contentWidth:width
            ScrollBar.vertical:ScrollBar {}
            Txt {
                id:logtext
                width:parent.width;wrapMode:Text.WrapAnywhere;font.family:"Consolas";font.pixelSize:13
                property string latest:win.f.log||""
                onLatestChanged:if(!freeze.checked){text=latest;logview.contentY=Math.max(0,implicitHeight-logview.height)}
                Component.onCompleted:text=latest
            }
        }
    }
    Txt {width:parent.width;wrapMode:Text.Wrap;text:"Reversals count opposite single steps within 25 ms. Lost counts invalid quadrature transitions. Rejected counts jumps over 400.";color:win.muted}
}
