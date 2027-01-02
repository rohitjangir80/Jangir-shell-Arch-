import QtQuick
import qs.modules.common

// Store custom locations as screen fractions so the top edge stays put as results shrink.
MouseArea {
    id: grip
    required property Item panel
    required property string panelKey
    property color tint: Appearance.colors.colPrimary
    readonly property var settings: Config.options.search
    readonly property string mode: settings[panelKey + "Position"]
    readonly property bool locked: settings[panelKey + "Locked"]
    readonly property real roomX: Math.max(0, panel.parent.width - panel.width)
    readonly property real roomY: Math.max(0, panel.parent.height - panel.height)
    property real defaultX: roomX / 2
    property real defaultY: roomY / 2
    property point start
    property point offset
    property point destination
    property bool moving: false

    function bounded(value, span) {
        const edge = Math.min(12, span/2)
        return Math.round(Math.max(edge, Math.min(span-edge, value)))
    }
    readonly property real panelX: bounded(moving ? destination.x
        : mode === "custom" ? settings[panelKey + "X"] * panel.parent.width
        : mode === "auto" ? defaultX
        : mode.includes("left") ? 0 : mode.includes("right") ? roomX : roomX/2, roomX)
    readonly property real panelY: bounded(moving ? destination.y
        : mode === "custom" ? settings[panelKey + "Y"] * panel.parent.height
        : mode === "auto" ? defaultY
        : mode.includes("top") ? 0 : mode.includes("bottom") ? roomY : roomY/2, roomY)

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    width: Math.min(160, parent.width * 0.45)
    height: 16
    z: 20
    enabled: !locked
    hoverEnabled: true
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    onPressed: mouse => {
        start = mapToItem(panel.parent, mouse.x, mouse.y)
        offset = Qt.point(start.x-panel.x, start.y-panel.y)
    }
    onPositionChanged: mouse => {
        if (!pressed || locked) return
        const pt = mapToItem(panel.parent, mouse.x, mouse.y)
        if (!moving && Math.hypot(pt.x-start.x, pt.y-start.y) < 4) return
        destination = Qt.point(pt.x-offset.x, pt.y-offset.y)
        moving = true
    }
    onCanceled: moving = false
    onReleased: {
        if (moving && !locked) {
            settings[panelKey + "X"] = panelX / Math.max(1, panel.parent.width)
            settings[panelKey + "Y"] = panelY / Math.max(1, panel.parent.height)
            settings[panelKey + "Position"] = "custom"
        }
        moving = false
    }
    onDoubleClicked: settings[panelKey + "Position"] = "auto"
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 5
        width: grip.containsMouse ? 70 : 42
        height: 3
        radius: 2
        color: grip.tint
        opacity: grip.locked ? 0 : grip.containsMouse ? 1 : 0.55
        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
}
