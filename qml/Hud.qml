import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
Window {
    width:315;height:95;x:25;y:35
    transientParent:null
    color:"transparent"
    flags:Qt.Tool|Qt.FramelessWindowHint|Qt.WindowStaysOnTopHint|Qt.WindowDoesNotAcceptFocus|Qt.WindowTransparentForInput
    visible:!!win.f.overlay
    Rectangle {
        anchors.fill:parent;radius:16;color:"#e0111824";border.color:win.accent
        Wheel {x:12;y:11;width:73;height:73;degrees:win.f.angle||0}
        Column {
            x:100;y:15;spacing:4
            Txt {text:win.f.paused?"PAUSED":win.p.profile+"   /   "+win.friendly(win.s.mode);color:win.accent;width:204;font.bold:true}
            Txt {text:Math.round(win.f.angle||0)+"°     •     "+(win.f.status||"");color:"#ffffff";width:204}
            Txt {text:win.opt.pins.filter(function(k,i){return win.f.mask&(1<<i)}).join("  ")||"No switches";width:204;color:"#c7d1de"}
        }
    }
}
