import QtQuick
import qs.modules.common

Rectangle {
    id: root
    required property var widget
    property bool blurred: Config.options.background.widgets.blurWidgets
    property bool shadowed: Config.options.background.widgets.shadow
    property color tint: Appearance.colors.colLayer1
    property real tintOpacity: 0.55
    property bool glass: true
    readonly property real surfaceOpacity: 1 - Math.max(0, Math.min(100, Config.options.background.widgets.widgetTransparency)) / 100
    readonly property bool lens: glass && strength > 0 && Config.options.background.widgets.glass.enable
    readonly property bool backdrop: blurred && Config.options.background.widgets.blurRadius > 0 && !!widget?.wallpaperItem
    readonly property real strength: widget?.glassLevel ?? 0.2
    Rectangle {
        z: 4
        anchors.fill: parent
        radius: root.radius
        opacity: root.strength
        border.color: "#46ffffff"
        gradient: Gradient {
            GradientStop { position: 0; color: "#3cffffff" }
            GradientStop { position: 0.52; color: "transparent" }
        }
    }

    readonly property var paletteTints: widget?.wallPalette ?? null
    readonly property color cardAccent: paletteTints?.primary ?? auroraAccent
    readonly property bool aurora: widget?.auroraStyle ?? false
    property color auroraAccent: "#76c9ff"
    radius: aurora ? 24 : (Appearance.rounding?.verylarge ?? 30)
    color: backdrop || lens ? "transparent" : Qt.alpha(Appearance.colors.colPrimaryContainer, surfaceOpacity)

    StyledRectangularShadow {
        target: root
        z: -2
        visible: root.shadowed
    }

    Loader {
        anchors.fill: parent
        active: root.backdrop
        sourceComponent: FastBlurred {
            blurSource: root.widget.wallpaperItem
            cardRadius: root.radius
            tintOpacity: 0
            trackX: root.widget.x + root.x
            trackY: root.widget.y + root.y
        }
    }

    Loader {
        anchors.fill: parent
        active: root.lens && !!root.widget.wallpaperItem
        opacity: root.strength
        sourceComponent: FrostedGlass {
            blurSource: root.widget.wallpaperItem
            cardRadius: root.radius
            haze: root.backdrop ? Config.options.background.widgets.blurRadius : 0
            trackX: root.widget.x + root.x
            trackY: root.widget.y + root.y
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.backdrop || root.lens
        color: root.aurora ? Appearance.colors.colLayer0 : root.tint
        opacity: root.surfaceOpacity * Math.min(1,root.tintOpacity / 0.55)
    }

    Rectangle {
        anchors.fill: parent
        visible: root.aurora || root.paletteTints !== null
        opacity: root.surfaceOpacity
        radius: root.radius
        border.color: Qt.alpha(Appearance.colors.colOnLayer0, 0.22)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(root.cardAccent, 0.29) }
            GradientStop { position: 0.56; color: Qt.alpha(root.cardAccent, 0.06) }
            GradientStop { position: 1; color: root.paletteTints ? Qt.alpha(root.paletteTints.secondary, 0.15) : "#26a28aff" }
        }
    }
}
