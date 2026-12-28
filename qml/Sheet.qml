import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Panel {
    id: sheet
    property int margin: win.compact ? 16 : 25
    property alias gap: column.spacing
    default property alias contents: column.data
    function scrollHome() {
        flick.contentY = 0;
    }
    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: sheet.margin
        anchors.rightMargin: 7
        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight + 12
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            id: bar
            policy: flick.contentHeight > flick.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
            contentItem: Rectangle {
                implicitWidth: 5
                radius: 3
                color: bar.pressed ? win.accent : bar.hovered ? win.muted : win.edge
                opacity: bar.active || bar.hovered ? 1 : .7
                Behavior on opacity {
                    NumberAnimation {
                        duration: win.motion(160)
                    }
                }
            }
        }
        Column {
            id: column
            width: flick.width - sheet.margin + 7
            spacing: 13
        }
    }
}
