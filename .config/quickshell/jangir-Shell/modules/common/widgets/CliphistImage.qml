import qs.modules.common
import qs.modules.common.widgets
import qs.services
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell
import Quickshell.Io

Rectangle {
    id: root
    property string entry
    property real maxWidth
    property real maxHeight
    property bool blur: false
    property string blurText: "Image hidden"

    property int entryNumber: {
        if (!root.entry)
            return 0;
        const match = root.entry.match(/^(\d+)\t/);
        return match ? parseInt(match[1]) : 0;
    }
    property int imageWidth: {
        if (!root.entry)
            return 0;
        const match = root.entry.match(/(\d+)x(\d+)/);
        return match ? parseInt(match[1]) : 0;
    }
    property int imageHeight: {
        if (!root.entry)
            return 0;
        const match = root.entry.match(/(\d+)x(\d+)/);
        return match ? parseInt(match[2]) : 0;
    }
    property real scale: {
        return imageWidth && imageHeight ? Math.min(root.maxWidth / imageWidth, root.maxHeight / imageHeight, 1) : 0;
    }

    color: Appearance.colors.colLayer1
    radius: Appearance.rounding.small
    implicitHeight: imageHeight * scale
    implicitWidth: imageWidth * scale

    // Keep a bounded thumbnail per delegate. A closing list or preview must
    // never delete another delegate's image while Qt is still decoding it.
    property string thumbnail: ""
    onEntryNumberChanged: refresh.restart()
    Component.onCompleted: refresh.restart()
    Timer {
        id: refresh
        interval: 30
        onTriggered: {
            root.thumbnail = ""
            if (decodeImageProcess.running) { restart(); return }
            if (root.entryNumber <= 0) return
            decodeImageProcess.requestId = root.entryNumber
            decodeImageProcess.running = true
        }
    }
    Process {
        id: decodeImageProcess
        property int requestId: 0
        command: ["bash", "-o", "pipefail", "-c",
            '"$1" decode "$2" | magick -limit thread 1 "-[0]" -thumbnail "800x600>" -strip png:- | base64 -w0',
            "preview", Cliphist.cliphistBinary, String(requestId)]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && root.entryNumber === decodeImageProcess.requestId)
                    root.thumbnail = "data:image/png;base64," + text
            }
        }
    }

    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: image.width
            height: image.height
            radius: root.radius
        }
    }

    StyledImage {
        id: image
        anchors.fill: parent

        source: root.thumbnail
        cache: false
        fillMode: Image.PreserveAspectFit
        antialiasing: true
        asynchronous: true

        width: root.imageWidth * root.scale
        height: root.imageHeight * root.scale
        sourceSize.width: width
        sourceSize.height: height
    }

    Loader {
        id: blurLoader
        active: root.blur
        anchors.fill: image
        sourceComponent: GaussianBlur {
            source: image
            radius: 35
            samples: radius * 2 + 1

            Rectangle {
                anchors.fill: parent
                color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.5)

                Column {
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    MaterialSymbol {
                        visible: width <= image.width
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "visibility_off"
                        font.pixelSize: 28
                    }
                    StyledText {
                        visible: width <= image.width
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.blurText
                        color: Appearance.colors.colOnSurface
                        font.pixelSize: Appearance.font.pixelSize.smallie
                    }
                }
            }
        }
    }
}
