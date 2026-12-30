pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets as Widgets
import "."

PanelWindow {
    id: win
    readonly property bool opened: GlobalStates.appsOpen
    readonly property string motion: Config.options.search.launcherMotion
    readonly property string layoutMode: Config.options.search.launcherStyle
    readonly property bool grid: layoutMode === "grid"
    readonly property bool spotlight: layoutMode === "spotlight" && width > 640
    readonly property bool compact: layoutMode === "compact"
    property real reveal: opened ? 1 : 0
    Behavior on reveal {
        NumberAnimation { duration: win.motion === "instant" ? 0 : win.opened ? 340 : 185; easing.type: win.opened ? Easing.OutQuart : Easing.InCubic }
    }
    visible: opened || reveal > 0
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "lune-apps"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: Qt.rgba(0.016,0.025,0.065,0.31 * reveal)
    property var recent: []
    // Keep auxiliary tools searchable without filling the browsing list.
    function browseApps(apps) {
        const seen = new Set()
        return apps.filter(app => {
            const id = app.id.toLowerCase().replace(/\.desktop$/, "")
            const name = app.name.trim().toLowerCase()
            if (!name || /^(kcm_|okularapplication_|geoclue-|org\.kde\.plasma\.)|(-handler|urlhandler|_importer)$/.test(id)) return false
            if (["assistant", "designer", "linguist", "qdbusviewer", "yad-settings",
                 "yad-icon-browser", "thunar-settings", "thunar-volman-settings",
                 "thunar-bulk-rename", "org.xfce.mousepad-settings", "gcr-viewer",
                 "breezestyleconfig", "darklystyleconfig", "xfce4-about", "org.quickshell",
                 "java-java-openjdk", "jconsole-java-openjdk", "jshell-java-openjdk"].includes(id)) return false
            if (seen.has(name)) return false
            seen.add(name)
            return true
        })
    }
    readonly property var results: {
        const q = input.text.trim()
        if (q) return AppSearch.fuzzyQuery(q)
        const order = recent.concat(["brave-browser","org.kde.dolphin","kitty","codium","spotify","bitchord"])
        const rank = a => order.includes(a.id) ? order.indexOf(a.id) : 999
        return browseApps(Array.from(AppSearch.list)).sort((a,b) => rank(a)-rank(b) || a.name.localeCompare(b.name))
    }
    function launch(app) {
        if (!app) return
        GlobalStates.appsOpen = false
        recent = [app.id, ...recent.filter(id => id !== app.id)].slice(0,6)
        if (app.runInTerminal) Quickshell.execDetached([...Config.options.apps.terminal.split(" "), "-e", ...app.command])
        else app.execute()
    }
    onOpenedChanged: if (opened) {
        input.clear()
        list.currentIndex = 0
        list.positionViewAtBeginning()
        input.forceActiveFocus()

    }
    MouseArea { anchors.fill: parent; onClicked: GlobalStates.appsOpen = false }
    component Label: Text {
        color: Theme.foreground
        font.pixelSize: 13
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    ShaderEffect {
        id: orbit
        anchors.fill: card
        anchors.margins: -18
        opacity: 0.32 * Math.pow(win.reveal, 6)
        visible: win.visible && win.reveal > 0
        enabled: false
        z: 1
        readonly property vector2d extent: Qt.vector2d(width, height)
        readonly property real corner: card.radius
        readonly property color tint: Theme.launcherAccent
        readonly property color accent: Theme.launcherEnd
        property real phase: 0
        fragmentShader: Qt.resolvedUrl("orbit.frag.qsb")
        UniformAnimator {
            target: orbit
            uniform: "phase"
            from: 0
            to: 1
            duration: 10200
            loops: Animation.Infinite
            running: orbit.visible
        }
    }
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(win.grid ? 586 : win.spotlight ? 680 : win.compact ? 386 : 456,parent.width-32)
        height: Math.min(win.grid ? 510 : win.compact ? 362 : 442,parent.height-32)
        radius: 24
        transform: [
            Rotation {
                origin.x: card.width/2; origin.y: 0
                axis { x: 1; y: 0; z: 0 }
                angle: win.motion === "fold" ? -68*(1-win.reveal) : 0
            },
            Scale {
                origin.x: card.width/2; origin.y: card.height/2
                xScale: win.motion === "bloom" ? 0.68+0.32*win.reveal : win.motion === "fold" ? 0.9+0.1*win.reveal : 1
                yScale: xScale
            },
            Translate {
                x: win.motion === "glide" ? -145*(1-win.reveal) : 0
                y: win.motion === "lift" ? 100*(1-win.reveal) : win.motion === "fold" ? -24*(1-win.reveal) : 0
            }
        ]
        opacity: win.reveal
        enabled: win.opened
        layer.enabled: win.reveal < 1
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.mix(Theme.background,Theme.launcherAccent,0.085) }
            GradientStop { position: 0.52; color: Theme.background }
            GradientStop { position: 1; color: Theme.mix(Theme.background,Theme.launcherEnd,0.045) }
        }
        border.color: Theme.alpha(Theme.launcherAccent,0.36)
        MouseArea { anchors.fill: parent }
        Rectangle {
            x: 11; y: 11; width: parent.width-22; height: 51; radius: 16
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {position: 0; color: Theme.alpha(Theme.launcherAccent,0.19)}
                GradientStop {position: 1; color: Theme.alpha(Theme.launcherEnd,0.09)}
            }
            Widgets.MaterialSymbol { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "search"; iconSize: 23; color: Theme.launcherAccent }
            TextInput {
                id: input
                x: 48; width: parent.width-112; anchors.verticalCenter: parent.verticalCenter
                color: Theme.foreground; font.pixelSize: 17; clip: true; focus: true
                selectionColor: Theme.launcherAccent; selectedTextColor: Theme.launcherInk
                Label { visible: !input.text; text: "Search applications"; font.pixelSize: 17; color: Theme.muted }
                onTextChanged: { list.currentIndex = 0; list.positionViewAtBeginning() }
                Keys.onEscapePressed: GlobalStates.appsOpen = false
                Keys.onDownPressed: list.moveCurrentIndexDown()
                Keys.onUpPressed: list.moveCurrentIndexUp()
                Keys.onTabPressed: list.currentIndex = (list.currentIndex+1)%Math.max(1,list.count)
                Keys.onLeftPressed: event => { if (win.grid && !input.text) { list.moveCurrentIndexLeft() } else { event.accepted=false } }
                Keys.onRightPressed: event => { if (win.grid && !input.text) { list.moveCurrentIndexRight() } else { event.accepted=false } }
                onAccepted: win.launch(win.results[Math.max(0,list.currentIndex)])
            }
            Rectangle {
                width: 36; height: 23; radius: 8; color: Theme.tile
                anchors.right: parent.right; anchors.rightMargin: 13; anchors.verticalCenter: parent.verticalCenter
                Label { anchors.centerIn: parent; text: "Esc"; font.pixelSize: 12 }
                TapHandler { onTapped: GlobalStates.appsOpen = false }
            }
        }
        Label { x: 23; y: 72; text: input.text.trim() ? "RESULTS" : "APPLICATIONS"; color: Theme.launcherAccent; font.pixelSize: 10; font.letterSpacing: 1.6; font.bold: true }
        Label { anchors.right: parent.right; anchors.rightMargin: 24; y: 69; text: list.count; color: Theme.muted }
        Rectangle {
            visible: win.spotlight
            x: 11; y: 94; width: 202; height: parent.height-130
            radius: 20; color: Theme.tile
            readonly property var app: win.results[list.currentIndex]
            Column {
                anchors.centerIn: parent; width: parent.width-24; spacing: 14
                IconImage {
                    anchors.horizontalCenter: parent.horizontalCenter; implicitSize: 80
                    source: SystemAppearance.iconPath(parent.parent.app?.icon || "application-x-executable","application-x-executable")
                }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: parent.parent.app?.name ?? ""; font.pixelSize: 18; font.bold: true }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: parent.parent.app?.genericName || ""; color: Theme.muted }
            }
            TapHandler { onTapped: win.launch(win.results[list.currentIndex]) }
        }
        GridView {
            id: list
            x: win.spotlight ? 222 : 11; y: 94; width: parent.width-x-11; height: parent.height-130
            cellWidth: win.grid ? Math.floor(width/Math.max(1,Math.floor(width/105))) : width
            cellHeight: win.grid ? 94 : win.compact ? 38 : 52
            clip: true; model: win.results; keyNavigationWraps: true
            highlightMoveDuration: 135
            highlight: Rectangle {
                radius: 15
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Theme.alpha(Theme.launcherAccent,0.22) }
                    GradientStop { position: 1; color: Theme.alpha(Theme.launcherEnd,0.10) }
                }
                Rectangle { x: 3; width: 3; height: 19; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: Theme.launcherAccent }
            }
            boundsBehavior: Flickable.StopAtBounds
            Label { anchors.centerIn: parent; visible: !list.count; text: "No apps found. Try another name."; color: Theme.muted }
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: list.cellWidth; height: list.cellHeight; radius: 15
                readonly property bool active: GridView.isCurrentItem
                color: !active && hover.hovered ? Theme.tile : "transparent"
                Behavior on color { ColorAnimation { duration: 110 } }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: win.launch(row.modelData) }
                IconImage {
                    x: win.grid ? (parent.width-width)/2 : 16; y: win.grid ? 12 : (parent.height-height)/2; implicitSize: win.grid ? 45 : win.compact ? 23 : 32
                    scale: row.active || hover.hovered ? 1.09 : 1
                    Behavior on scale { NumberAnimation { duration: 165; easing.type: Easing.OutBack } }
                    source: SystemAppearance.iconPath(row.modelData.icon || "application-x-executable","application-x-executable")
                }
                Column {
                    x: win.grid ? 5 : win.compact ? 48 : 57; width: parent.width-(win.grid ? 10 : 101); y: win.grid ? 65 : (parent.height-height)/2; spacing: 2
                    Label { width: parent.width; text: row.modelData.name; horizontalAlignment: win.grid ? Text.AlignHCenter : Text.AlignLeft; font.pixelSize: win.grid ? 12 : win.compact ? 14 : 16; font.weight: Font.Medium }
                    Label { width: parent.width; text: row.modelData.genericName || ""; visible: !win.grid && !win.compact && !!text && text !== row.modelData.name; color: Theme.alpha(Theme.foreground,0.68); font.pixelSize: 11 }
                }
                Widgets.MaterialSymbol { opacity: row.active && !win.grid ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 125 } } text: "keyboard_return"; iconSize: 21; color: Theme.launcherAccent; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        Label { x: 23; font.pixelSize: 12; y: parent.height-26; text: "↑  ↓   Navigate"; color: Theme.muted }
        Label { anchors.right: parent.right; anchors.rightMargin: 23; font.pixelSize: 12; y: parent.height-26; text: "Enter   Open"; color: Theme.muted }
    }
}
