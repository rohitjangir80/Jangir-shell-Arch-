pragma Singleton
import QtQuick
import qs.modules.common
import qs.services

QtObject {
    // Keep the original settings key so existing Wi-Fi choices carry over.
    readonly property string dialogStyle: Config.options.island.wifiStyle
    readonly property bool dialogCards: dialogStyle === "cards"
    readonly property bool dialogCompact: dialogStyle === "compact"
    readonly property real dialogRadius: dialogCards ? 26 : dialogCompact ? 14 : 8
    readonly property real dialogSpacing: dialogCards ? 8 : dialogCompact ? 2 : 6
    readonly property bool keycaps: Config.options.island.panelLayout === "keycaps"
    readonly property bool ribbon: Config.options.island.panelLayout === "ribbon"
    readonly property bool ink: Config.options.island.panelLayout === "console"
    readonly property bool styledPanel: keycaps || ribbon || ink
    readonly property real cardRadius: keycaps ? 22 : ribbon ? 30 : ink ? 12 : Math.min(30, (panelSkin?.radius ?? 18) + 6)
    readonly property real rowRadius: keycaps ? 16 : ribbon ? 22 : ink ? 0 : Math.min(22, panelSkin?.radius ?? 16)
    readonly property var preset: ({
        peach: { a:"#ffae88", b:"#ff8099", c:"#ffe99c", radius:22, badge:16 },
        bluehour: { a:"#97afff", b:"#82eff0", c:"#dda5ff", radius:14, badge:10 },
        orchid: { a:"#deb1ff", b:"#ff91bc", c:"#a9bcff", radius:32, badge:22, wash:0.23 },
        dune: { a:"#ffd493", b:"#ef9984", c:"#c6e8ac", radius:14, badge:10, wash:0.14 },
        polar: { a:"#a8efff", b:"#88aaff", c:"#e1e9ff", radius:5, badge:5, wash:0.21 },
        jade: { a:"#a6f4be", b:"#64dccd", c:"#e5f895", radius:23, badge:14, wash:0.12 },
        lagoon: { a: "#65e5cf", b: "#89b6ff", c: "#a7eaff", radius: 19, badge: 13, wash: 0.19 },
        rose: { a: "#ffacc7", b: "#ffc696", c: "#cbb4ff", radius: 28, badge: 24, wash: 0.16 },
        graphite: { a: "#e3e7ed", b: "#b7c1d1", c: "#f5f7fa", radius: 10, badge: 8, wash: 0.07 }
    })[Config.options.island.panelStyle] ?? null
    readonly property var wall: Config.options.island.panelStyle === "wallpaper" ? DesktopWidgets.wallpaperPalette : null
    readonly property var panelSkin: wall ? ({
        a: wall.primary, b: wall.secondary, c: wall.third,
        radius: preset?.radius ?? 21, badge: preset?.badge ?? 17, wash: preset?.wash ?? 0.16
    }) : preset
    readonly property color launcherAccent: preset?.a ?? edge
    readonly property color launcherEnd: preset?.b ?? tail
    readonly property color launcherInk: preset ? "#15202a" : on_primary
    readonly property color panelAccent: panelSkin ? panelSkin.a : edge
    readonly property color panelEnd: panelSkin ? panelSkin.b : tail
    readonly property color panelInk: "#15202a"
    readonly property color tile: alpha(panelAccent, 0.10)
    function controlAccent(i) {
        return panelSkin ? [panelSkin.a, panelSkin.b, panelSkin.c][Math.abs(i) % 3] : [edge, tail, mix(edge, tail, 0.5)][Math.abs(i) % 3]
    }
    readonly property string style: ["sonar", "sundial", "braid", "starfall", "resonance", "glacier", "sunset", "moonstone"].includes(Config.options.island.style) ? Config.options.island.style : "aurora_glass"
    readonly property var finish: ({
        braid: { layout: "braid", start: "#7ff1df", end: "#d2a4ff", radius: 22 },
        starfall: { layout: "starfall", start: "#ffe0a0", end: "#ff99ba", radius: 16 },
        resonance: { layout: "resonance", start: "#89caff", end: "#92f4c4", radius: 11 },
        sonar: { layout: "sonar", start: "#6af2dc", end: "#83baff", radius: 22 },
        sundial: { layout: "sundial", start: "#ffe199", end: "#ff9982", radius: 13 },
        glacier: { layout: "minimal_rail", start: "#74e7ff", end: "#9eafff", radius: 14, capsule: 9, inner: "resonance", glass: 0.82 },
        sunset: { layout: "minimal_rail", start: "#ffbf80", end: "#ff85b9", radius: 22, capsule: 14, inner: "starfall", glass: 0.86 },
        moonstone: { layout: "minimal_rail", start: "#b9a0ff", end: "#95f1e7", radius: 19, capsule: 12, inner: "braid", glass: 0.79 },
        aurora_glass: { layout: "minimal_rail", start: "#55dfcc", end: "#b596ff", radius: 22 }
    })[style]
    readonly property color edge: finish ? finish.start : primary
    readonly property color tail: finish ? finish.end : palette.m3tertiary
    readonly property QtObject palette: Appearance.m3colors
    readonly property color primary: palette.m3primary
    readonly property color accent: primary
    readonly property color secondary: palette.m3secondary
    readonly property color background: palette.m3background
    readonly property color surface: palette.m3surface
    readonly property color foreground: palette.m3onSurface
    readonly property color muted: palette.m3onSurfaceVariant
    readonly property color error: palette.m3error
    readonly property color on_primary: palette.m3onPrimary
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    function mix(c1, c2, ratio) {
        var t = Math.max(0.0, Math.min(1.0, ratio))
        return Qt.rgba(
            c1.r + (c2.r - c1.r) * t,
            c1.g + (c2.g - c1.g) * t,
            c1.b + (c2.b - c1.b) * t,
            c1.a + (c2.a - c1.a) * t
        )
    }
}
