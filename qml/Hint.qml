import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ToolTip {
    id: tip
    delay: 670
    timeout: 6000
    padding: 12
    width: Math.min(306, words.implicitWidth + 24)
    contentItem: Txt {
        id: words
        text: tip.text
        font.pixelSize: 13
        wrapMode: Text.Wrap
        elide: Text.ElideNone
        lineHeight: 1.15
    }
    background: Rectangle {
        color: win.raised
        radius: 9
        border.color: win.edge
    }
}
