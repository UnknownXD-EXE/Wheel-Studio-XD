import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia

VideoOutput {
    id: output
    opacity: .45
    fillMode: VideoOutput.PreserveAspectCrop
    MediaPlayer {
        id: player
        videoOutput: output
        source: win.p.theme.media
        loops: MediaPlayer.Infinite
        onSourceChanged: if (win.visible)
            play()
        Component.onCompleted: if (win.visible)
            play()
        onErrorOccurred: win.tell("Video unavailable: " + errorString)
    }
    Connections {
        target: win
        function onVisibleChanged() {
            if (win.visible)
                player.play();
            else
                player.pause();
        }
    }
}
