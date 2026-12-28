import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Help.js" as H
ColumnLayout {
    id:dash
    spacing:win.gap
    property bool tiny:height<520
    property bool expanded:false
    RowLayout {
        Layout.fillWidth:true;spacing:8
        Txt {Layout.fillWidth:true;wrapMode:Text.Wrap;maximumLineCount:2;font.pixelSize:win.compact?12:14;color:win.muted;text:win.f.sim?"Drag the wheel and pedal bars, or run a demo. No keys will be sent.":win.f.live?"Game output is armed. Release all stops every action.":"Check the live controls here before enabling game input."}
        Act {visible:!!win.f.sim;glyph:"reset";hint:"Stop the demo, restore serial data and reset all simulator inputs to zero.";onClicked:win.resetInputs()}
        Act {objectName:"demo";visible:!!win.f.sim;text:win.demo?"End demo":"Run demo";glyph:win.demo?"stop":"play";hint:"Animate a sample drive using the simulator. Stop to return all inputs to zero.";onClicked:{if(win.demo)win.stopDemo();else{if(win.dropout){win.dropout=false;win.call("silent",false)}if(win.f.paused)win.act("pause");win.demo=true}}}
        Act {objectName:"guide";primary:true;text:"Setup guide";glyph:"arrow";onClicked:win.page=8}
    }
    GridLayout {
        id:grid
        Layout.fillWidth:true;Layout.fillHeight:true;columns:2;columnSpacing:win.gap;rowSpacing:win.gap
        Repeater {
            model:win.p.theme.layout
            Panel {
                id:tile
                objectName:"card"+modelData
                Layout.fillWidth:true;Layout.fillHeight:true
                Layout.preferredWidth:index%2?46:54;Layout.preferredHeight:index<2?57:43
                property real space:dash.tiny?13:19
                RowLayout {
                    x:tile.space;y:dash.tiny?6:12;width:parent.width-tile.space*2;spacing:8
                    Glyph {name:({Wheel:"wheel",Pedals:"pedals",Switches:"pin",Output:"pulse"})[modelData];width:18;height:18;tint:win.accent}
                    Txt {Layout.fillWidth:true;text:({Wheel:"Steering",Pedals:"Pedal travel",Switches:"Buttons",Output:"Output monitor"})[modelData];font.weight:Font.DemiBold;font.pixelSize:dash.tiny?15:17}
                    Act {
                        height:28;inset:6;quiet:true;size:12
                        text:({Wheel:"Tune",Pedals:"Configure",Switches:"Map buttons",Output:"Diagnostics"})[modelData]
                        hint:({Wheel:"Set steering mode, calibration and response.",Pedals:"Calibrate each lever or assign its action.",Switches:"Change the action each physical switch triggers.",Output:"Inspect raw data, processing time and serial traffic."})[modelData]
                        onClicked:win.page=({Wheel:2,Pedals:3,Switches:1,Output:6})[modelData]
                    }
                    Glyph {name:"next";width:13;height:13
                        MouseArea {anchors.fill:parent;anchors.margins:-7;cursorShape:Qt.PointingHandCursor;onClicked:win.page=({Wheel:2,Pedals:3,Switches:1,Output:6})[modelData]}
                    }
                }
                Loader {
                    anchors.fill:parent;anchors.margins:tile.space;anchors.topMargin:dash.tiny?40:55
                    sourceComponent:modelData==="Wheel"?steering:modelData==="Pedals"?pedals:modelData==="Switches"?switches:output
                }
            }
        }
    }
    Component {
        id:steering
        RowLayout {
            spacing:win.compact?8:18
            Item {
                Layout.fillWidth:true;Layout.fillHeight:true
                Item {
                    anchors.centerIn:parent
                    width:Math.min(parent.width,parent.height);height:width
                    Canvas {
                        anchors.fill:parent
                        property color hue:win.accent
                        onHueChanged:requestPaint()
                        onPaint:{
                            var c=getContext("2d");c.reset();c.scale(width/260,height/260);c.translate(130,130)
                            var g=c.createRadialGradient(0,0,5,0,0,130)
                            g.addColorStop(0,Qt.alpha(hue,.19));g.addColorStop(1,Qt.alpha(hue,0))
                            c.fillStyle=g;c.fillRect(-130,-130,260,260)
                            for(var i=-24;i<=24;i++){
                                c.save();c.rotate(i*Math.PI/30)
                                c.strokeStyle=i===0?hue:i%6===0?"#8e9aae":"#566173";c.lineWidth=i%6===0?2.5:1.4
                                c.beginPath();c.moveTo(0,-128);c.lineTo(0,i%6===0?-117:-123);c.stroke();c.restore()
                            }
                        }
                    }
                    Wheel {width:parent.width*.86;height:width;anchors.centerIn:parent;degrees:win.f.angle||0}
                    MouseArea {
                        id:wheelMouse;objectName:"dragWheel";anchors.fill:parent;hoverEnabled:true;cursorShape:win.f.sim?Qt.SizeHorCursor:Qt.ArrowCursor
                        property real start:0
                        property real at:0
                        onPressed:function(e){if(win.f.sim){win.stopDemo();start=win.sim[0];at=e.x}}
                        onPositionChanged:function(e){if(pressed&&win.f.sim){var lock=win.s.full_lock_counts;win.simVal(0,Math.max(-lock,Math.min(lock,start+(e.x-at)*lock*2/width)))}}
                        onDoubleClicked:win.act("recenter")
                        Hint {visible:wheelMouse.containsMouse&&!wheelMouse.pressed;text:win.f.sim?"Drag left or right to steer. Double-click here to set straight ahead.":"The wheel follows the real encoder. Double-click to center."}
                    }
                }
            }
            Column {
                Layout.preferredWidth:Math.max(122,Math.min(180,parent.width*.40))
                spacing:parent.height>175?11:5
                Tag {text:"WHEEL ANGLE";visible:parent.parent.height>165}
                Txt {width:parent.width;text:Math.round(win.f.angle||0)+"°";font.pixelSize:parent.parent.height>180?50:32;font.bold:true;font.letterSpacing:-1.4}
                Txt {width:parent.width;text:win.friendly(win.s.mode);color:win.accent;font.pixelSize:13}
                Txt {width:parent.width;visible:parent.parent.height>142;text:win.s.angle+"° range    /    "+Math.round(win.f.count||0)+" ct";color:win.muted;font.pixelSize:12}
                Act {objectName:"centerWheel";text:"Center";glyph:"center";height:32;onClicked:win.act("recenter")}
            }
        }
    }
    Component {
        id:pedals
        Item {
            Repeater {model:4;PedalBar {slot:index;width:parent.width;height:parent.height/4;y:height*index+(parent.height>200?4:0)}}
        }
    }
    Component {
        id:switches
        ColumnLayout {
            spacing:8
            GridLayout {
                Layout.fillWidth:true;Layout.fillHeight:true;columns:4;columnSpacing:7;rowSpacing:7
                Repeater {
                    model:8
                    Rectangle {
                        id:keyTile
                        property int bit:index+(dash.expanded?8:0)
                        property string pin:win.opt.pins[bit]
                        property var skin:win.p.theme.skins[pin]||({})
                        property bool lit:!!(win.f.mask&(1<<bit))
                        property color active:skin.color||win.accent
                        Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredWidth:1;Layout.preferredHeight:1
                        objectName:"pad"+pin
                        radius:skin.shape==="square"?0:skin.shape==="circle"?height/2:9
                        color:lit?active:keyMouse.containsMouse?win.edge:win.raised
                        border.color:lit?active:win.line
                        Behavior on color {ColorAnimation {duration:80/win.speed}}
                        Column {
                            width:parent.width-6;anchors.centerIn:parent;spacing:2
                            Txt {width:parent.width;horizontalAlignment:Text.AlignHCenter;font.pixelSize:12;color:keyTile.lit?win.contrast(keyTile.active):keyTile.skin.color||win.muted;text:(keyTile.skin.icon||"")+(keyTile.skin.label||keyTile.pin)+(keyTile.height<42&&win.bindingFor(keyTile.pin)!=="Unassigned"?" · "+win.bindingFor(keyTile.pin):"")}
                            Txt {visible:keyTile.height>=42;width:parent.width;horizontalAlignment:Text.AlignHCenter;font.pixelSize:12;font.weight:Font.DemiBold;color:keyTile.lit?win.contrast(keyTile.active):win.ink;text:win.bindingFor(keyTile.pin)==="Unassigned"?"—":win.bindingFor(keyTile.pin)}
                        }
                        MouseArea {
                            id:keyMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                            onPressed:if(win.f.sim)win.pinSim(keyTile.bit,true);else win.editPin(keyTile.pin)
                            onReleased:win.pinSim(keyTile.bit,false)
                            onCanceled:win.pinSim(keyTile.bit,false)
                            Hint {visible:keyMouse.containsMouse&&!keyMouse.pressed;text:win.buttonHint(keyTile.pin)}
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth:true
                Txt {text:win.f.sim?"Hold to test":"Select to edit";Layout.fillWidth:true;color:win.muted;font.pixelSize:12}
                Act {height:26;size:12;quiet:true;text:dash.expanded?"Show D5–D12":"More buttons";hint:"Switch between the eight standard pins and extension bits 9–16.";onClicked:dash.expanded=!dash.expanded}
            }
        }
    }
    Component {
        id:output
        ColumnLayout {
            spacing:4
            Repeater {
                model:["Steering","Held keys","Last event","Loop peak","Lost transitions"]
                RowLayout {
                    Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredHeight:1
                    Txt {text:modelData;font.pixelSize:13;color:win.muted}
                    Txt {
                        Layout.fillWidth:true;horizontalAlignment:Text.AlignRight;font.pixelSize:13;color:index===0?win.accent:win.ink;font.weight:Font.DemiBold
                        text:[Math.round((win.f.value||0)*100)+"%",(win.f.down||[]).join(" + ")||"None",(win.f.events||[]).slice(-1).join("")||"Waiting for input",(win.f.gap||0).toFixed(1)+" ms",String(win.f.lost||0)][index]
                    }
                }
            }
        }
    }
}
