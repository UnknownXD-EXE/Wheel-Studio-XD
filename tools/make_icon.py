"""Render the same geometric wheel mark used in the navigation rail at each icon size."""

import struct
from pathlib import Path

from PySide6.QtCore import QBuffer, QByteArray, QIODevice, QPointF, Qt
from PySide6.QtGui import QColor, QImage, QPainter, QPolygonF

sizes = (16, 24, 32, 48, 64, 128, 256)
head = struct.pack("<HHH", 0, 1, len(sizes))
images = b""
for side in sizes:
    image = QImage(side, side, QImage.Format_ARGB32)
    image.fill(Qt.transparent)
    p = QPainter(image)
    p.setRenderHint(QPainter.Antialiasing)
    p.scale(side / 64, side / 64)
    p.setBrush(QColor("#FF703D"))
    p.setPen(Qt.NoPen)
    p.drawRoundedRect(1, 1, 62, 62, 16, 16)
    p.setBrush(QColor("#101216"))
    for x in (8, 21, 34):
        p.drawPolygon(
            QPolygonF(
                [QPointF(x + 12, 16), QPointF(x + 22, 16), QPointF(x + 10, 48), QPointF(x, 48)]
            )
        )
    p.end()
    data = QByteArray()
    buffer = QBuffer(data)
    buffer.open(QIODevice.WriteOnly)
    assert image.save(buffer, "PNG")
    head += struct.pack(
        "<BBBBHHII",
        side % 256,
        side % 256,
        0,
        0,
        1,
        32,
        len(data),
        6 + 16 * len(sizes) + len(images),
    )
    images += bytes(data)
Path(__file__).resolve().parents[1].joinpath("WheelStudio.ico").write_bytes(head + images)
