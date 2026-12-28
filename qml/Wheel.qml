import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Item {
    id:dial
    property real degrees:0
    property bool simple:width<105
    property color hue:win.accent
    Item {
        anchors.centerIn:parent;width:Math.min(parent.width,parent.height);height:width
        rotation:dial.degrees
        Behavior on rotation {SmoothedAnimation {velocity:-1;duration:48/win.speed;reversingMode:SmoothedAnimation.Immediate}}
        Canvas {
            anchors.fill:parent
            property color bright:dial.hue
            onBrightChanged:requestPaint()
            onPaint:{
                var c=getContext("2d")
                c.reset();c.scale(width/320,height/320);c.translate(160,160)
                function arc(r,tint,w,a,b){c.strokeStyle=tint;c.lineWidth=w;c.beginPath();c.arc(0,0,r,a===undefined?0:a,b===undefined?Math.PI*2:b);c.stroke()}
                function disk(r,tint){c.fillStyle=tint;c.beginPath();c.arc(0,0,r,0,Math.PI*2);c.fill()}
                function metal(a,b,d){
                    var grad=c.createLinearGradient(-40,-120,40,130)
                    grad.addColorStop(0,a);grad.addColorStop(.48,b);grad.addColorStop(1,d)
                    return grad
                }
                function bolt(x,y){c.save();c.translate(x,y);disk(4.4,"#0b0e14");arc(3.3,"#46505e",1);disk(1.9,"#8791a2");c.restore()}
                arc(137,"#080b10",40)
                arc(138,metal("#616a77","#242a33","#4d5765"),35)
                arc(137,metal("#3d4654","#1c222b","#252d39"),31)
                arc(149,"#646e7f",1.2,-2.85,-.32)
                arc(125,"#101319",3)
                for(var i=0;i<92;i++){var a=i*Math.PI*2/92;arc(129,"#777f8a",1.35,a,a+.036)}
                for(var side of [-1,1]){
                    c.save();c.scale(side,1)
                    arc(137,"#10141b",39,-.43,.42)
                    arc(137,metal("#343d4b","#1f2630","#111820"),35,-.42,.41)
                    for(i=0;i<9;i++)arc(138,"#47515d",13,-.36+i*.087,-.352+i*.087)
                    c.restore()
                }
                arc(138,bright,36,-1.618,-1.524)
                for(i=0;i<3;i++){
                    c.save();c.rotate([-.06,Math.PI+.06,Math.PI*.5][i])
                    c.beginPath();c.moveTo(16,-37);c.lineTo(112,-25);c.quadraticCurveTo(135,-25,135,0)
                    c.lineTo(127,27);c.lineTo(25,33);c.closePath()
                    c.fillStyle=metal("#657080","#333d4a","#12171d");c.fill()
                    c.lineWidth=1.6;c.strokeStyle="#525e70";c.stroke()
                    c.beginPath();c.roundedRect(56,-12,58,24,10,10);c.fillStyle="#10151e";c.fill()
                    if(i<2){
                        for(var j=0;j<3;j++){
                            c.beginPath();c.roundedRect(63+j*17,-7,12,14,3,3);c.fillStyle=j===1?bright:"#384451";c.fill()
                        }
                    }else{c.fillStyle="#414d59";c.fillRect(65,-1.5,38,3)}
                    c.restore()
                }
                disk(59,"#080c11");arc(56,"#53606d",2);disk(52,metal("#303947","#1a202a","#141820"))
                arc(39,"#0e1219",3);arc(34,"#49525f",1)
                for(i=0;i<6;i++){a=i*Math.PI/3+Math.PI/6;bolt(47*Math.cos(a),47*Math.sin(a))}
                c.beginPath();c.moveTo(-18,-9);c.lineTo(-10,10);c.lineTo(0,-9);c.lineTo(9,10);c.lineTo(18,-9)
                c.lineWidth=5.4;c.strokeStyle=bright;c.lineJoin="round";c.lineCap="round";c.stroke()
            }
        }
    }
}
