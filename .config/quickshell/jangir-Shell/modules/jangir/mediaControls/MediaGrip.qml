import QtQuick

MouseArea {
    required property var placement
    required property Item deck
    property bool compact: false
    signal switchMode()
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: mouse => { if (mouse.button === Qt.RightButton) switchMode() }
    anchors.top: parent.top
    anchors.right: parent.right
    width: parent.width - (compact ? 104 : 0)
    height: compact ? parent.height : 28
    z: 10
    hoverEnabled: true
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    property point start
    onPressed: mouse => {
        const pos = mapToItem(deck.parent, mouse.x, mouse.y)
        start = Qt.point(pos.x - deck.x, pos.y - deck.y)
    }
    onPositionChanged: mouse => {
        if (!(pressedButtons & Qt.LeftButton)) return
        const pos = mapToItem(deck.parent, mouse.x, mouse.y)
        deck.place(pos.x - start.x, pos.y - start.y)
    }
    onReleased: placement.sync()
    onDoubleClicked: {
        placement.horizontal = -1
        placement.vertical = -1
        placement.sync()
    }
    Rectangle {
        visible: !parent.compact
        anchors.centerIn: parent
        radius: 3
        width: parent.containsMouse ? 68 : 44
        height: 5
        opacity: parent.containsMouse ? 1 : 0.65
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#b79cff" }
            GradientStop { position: 1; color: "#ffb5d4" }
        }
        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }
}
