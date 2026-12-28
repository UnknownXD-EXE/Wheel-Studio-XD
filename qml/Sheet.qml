import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Panel {
    id: sheet
    property int margin: 20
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
            policy: flick.contentHeight > flick.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }
        Column {
            id: column
            width: flick.width - sheet.margin + 7
            spacing: 13
        }
    }
}
