pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: face
    required property string label
    required property string reading
    required property color accent
    required property bool orbit
    property real fraction: Math.max(0, Math.min(1, (parseFloat(reading) || 0) / 100))
    Behavior on fraction { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
    Repeater {
        model: face.orbit ? 36 : 0
        Item {
            required property int index
            anchors.centerIn: parent
            width: 4; height: 100
            rotation: index*10
            Rectangle {
                width: 4; height: parent.index%3 ? 7 : 11; radius: 2
                color: parent.index < face.fraction*36 ? face.accent : "#35ffffff"
            }
        }
    }
    Canvas {
        visible: !face.orbit
        anchors.fill: parent
        anchors.margins: 10
        property real level: face.fraction
        property color ink: face.accent
        onLevelChanged: requestPaint()
        onInkChanged: requestPaint()
        onVisibleChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0,0,width,height)
            const y = height*(1-level)
            ctx.beginPath()
            ctx.moveTo(0,y)
            ctx.bezierCurveTo(width*0.3,y-15,width*0.7,y+15,width,y)
            ctx.strokeStyle = ink
            ctx.lineWidth = 2
            ctx.stroke()
            ctx.lineTo(width,height)
            ctx.lineTo(0,height)
            ctx.closePath()
            const wash = ctx.createLinearGradient(0,0,0,height)
            wash.addColorStop(0,Qt.alpha(ink,0.55))
            wash.addColorStop(1,Qt.alpha(ink,0.12))
            ctx.fillStyle = wash
            ctx.fill()
        }
    }
    Column {
        anchors.centerIn: parent
        width: parent.width - (face.orbit ? 60 : 22)
        spacing: 3
        Text {
            width: parent.width
            text: face.reading; font.pixelSize: face.orbit ? 22 : 31; font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit
            color: "white"
        }
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            text: face.label.toUpperCase()
            font { pixelSize: 10; weight: Font.Bold; letterSpacing: 1 }
            color: face.accent
        }
    }
}
