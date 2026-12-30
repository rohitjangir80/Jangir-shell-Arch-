import QtQuick
import "../PanelStyles.js" as Styles
import qs.modules.common
import qs.modules.common.functions

Rectangle {
    id: root

    property color tint: Appearance.colors.colLayer1
    property real tintOpacity: 0.35
    readonly property var panelSkin: Styles.current(Config.options.settings.panelTheme)
    property real cardRadius: panelSkin.radius
    readonly property string motion: Config.options.settings.cardMotion
    property Item blurSource: null

    property Item pager: null
    property int animIndex: 0
    readonly property real speed: Math.max(0.5, Config.options.settings.animationSpeed ?? 1)
    property int staggerMs: 45
    property real travelX: 0
    property real travelY: 0

    property real animScale: 0.985
    property real animOpacity: 0
    property real offsetX: 0
    property real offsetY: 10

    readonly property bool glassDimmed: Config.options.background.widgets.glass.enable && Qt.colorEqual(tint, Appearance.colors.colLayer1)

    color: blurSource ? "transparent" : glassDimmed ? ColorUtils.applyAlpha(ColorUtils.mix(tint, "#000000", 0.5), 0.6) : tint
    radius: cardRadius
    border.width: 1
    border.color: Qt.alpha(panelSkin.a ?? Appearance.colors.colOnLayer0, hover.hovered ? 0.55 : 0.16)
    HoverHandler { id: hover; blocking: false }
    Behavior on border.color { ColorAnimation { duration: 170 } }

    transformOrigin: Item.Center
    scale: animScale
    opacity: animOpacity
    transform: Translate {
        x: root.offsetX
        y: root.offsetY
    }

    Loader {
        anchors.fill: parent
        anchors.margins: -1
        active: root.blurSource !== null

        sourceComponent: FastBlurred {
            blurSource: root.blurSource
            blurRadius: 32
            cardRadius: root.cardRadius + 1
            tint: root.tint
            tintOpacity: root.tintOpacity
            trackX: root.x + root.offsetX + root.animScale
            trackY: root.y + root.offsetY
        }
    }

    SequentialAnimation {
        id: enterAnim
        PauseAnimation { duration: root.animIndex * root.staggerMs }
        ParallelAnimation {
            NumberAnimation { target: root; property: "animScale"; to: 1; duration: (root.motion === "Bloom" ? 450 : 250) / root.speed; easing.type: root.motion === "Bloom" ? Easing.OutBack : Easing.OutQuint }
            NumberAnimation { target: root; property: "offsetX"; to: 0; duration: 250 / root.speed; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "offsetY"; to: 0; duration: 250 / root.speed; easing.type: Easing.OutQuint }
            NumberAnimation { target: root; property: "animOpacity"; to: 1; duration: 210 / root.speed; easing.type: Easing.OutCubic }
        }
    }

    SequentialAnimation {
        id: exitAnim
        PauseAnimation { duration: root.animIndex * (root.staggerMs - 4) }
        ParallelAnimation {
            NumberAnimation { target: root; property: "animScale"; to: 0.97; duration: 190 / root.speed; easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "offsetX"; to: Math.sign(root.travelX) * 10; duration: 190 / root.speed; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "offsetY"; to: Math.sign(root.travelY) * 12; duration: 190 / root.speed; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "animOpacity"; to: 0; duration: 170 / root.speed; easing.type: Easing.InQuad }
        }
    }

    Component.onCompleted: {
        offsetX = motion === "Glide" ? -32 : 0
        offsetY = motion === "Float" ? 36 : motion === "Rise" ? 12 : 0
        animScale = motion === "Bloom" ? 0.78 : motion === "Rise" ? 0.985 : 1
        if (motion === "Off") animOpacity = 1
        else enterAnim.start()
    }

    Connections {
        target: root.pager
        ignoreUnknownSignals: true
        function onPageExitRequested() { enterAnim.stop(); if (root.motion !== "Off") exitAnim.restart() }
    }
}
