import QtQuick
import QtMultimedia

Item {
    id: root

    property alias source: player.source
    property int fps: 60
    readonly property bool ready: player.hasVideo && player.playbackState === MediaPlayer.PlayingState
    visible: ready

    function sync() {
        if (root.source.toString().length > 0)
            player.play();
    }

    onSourceChanged: {
        player.stop();
        sync();
    }

    Component.onCompleted: sync()

    MediaPlayer {
        id: player
        autoPlay: false
        loops: MediaPlayer.Infinite
        videoOutput: output
        onErrorOccurred: (error, errorString) => console.warn("[lock] video:", errorString)
    }

    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }

    ShaderEffectSource {
        id: frame
        anchors.fill: parent
        sourceItem: output
        hideSource: true
        live: false
    }

    Timer {
        interval: Math.max(1, Math.round(1000 / Math.max(1, root.fps)))
        repeat: true
        running: root.ready
        onTriggered: frame.scheduleUpdate()
    }
}
