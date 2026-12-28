"""Render the same geometric wheel mark used in the navigation rail at each icon size."""
import struct
from pathlib import Path
from PySide6.QtGui import QPainter,QPen,QColor,QImage,QPolygonF
from PySide6.QtCore import QBuffer,QByteArray,QIODevice,Qt,QPointF

sizes=(16,24,32,48,64,128,256)
head=struct.pack("<HHH",0,1,len(sizes))
images=b""
for side in sizes:
    image=QImage(side,side,QImage.Format_ARGB32)
    image.fill(Qt.transparent)
    p=QPainter(image)
    p.setRenderHint(QPainter.Antialiasing)
    p.scale(side/64,side/64)
    p.setBrush(QColor("#B1EF70"))
    p.setPen(Qt.NoPen)
    p.drawRoundedRect(1,1,62,62,16,16)
    pen=QPen(QColor("#10160f"),7.0,Qt.SolidLine,Qt.RoundCap,Qt.RoundJoin)
    p.setPen(pen)
    p.drawPolyline(QPolygonF([QPointF(x,y) for x,y in [(11,18),(20,46),(32,18),(42,46),(53,18)]]))
    p.end()
    data=QByteArray()
    buffer=QBuffer(data)
    buffer.open(QIODevice.WriteOnly)
    assert image.save(buffer,"PNG")
    head+=struct.pack("<BBBBHHII",side%256,side%256,0,0,1,32,len(data),6+16*len(sizes)+len(images))
    images+=bytes(data)
Path(__file__).resolve().parents[1].joinpath("WheelStudio.ico").write_bytes(head+images)
