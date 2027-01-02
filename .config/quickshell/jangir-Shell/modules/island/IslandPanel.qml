import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets as Widgets
import qs.modules.jangir.bar as Bar
import qs.modules.jangir.sidebarRight as Controls
import "."

PanelWindow {
    id: panel
    readonly property var prefs: Config.options.island
    readonly property bool expanded: GlobalStates.sidebarRightOpen
    readonly property bool showingOsd: GlobalStates.osdVolumeOpen &&
        ["volume", "brightness", "mic"].includes(GlobalStates.osdIndicatorType)
    readonly property bool fullscreen: WM.fullscreenOnMonitor(panel.screen?.name)
    readonly property bool showingPopups: GlobalStates.islandNotifications && !GlobalStates.screenLocked && !Notifications.popupInhibited
        && Notifications.popupList.length > 0
    readonly property bool revealed: expanded || motion > 0 || showingOsd || showingPopups ||
        (!fullscreen && (!prefs.autoHide || pointer.hovered || linger.running))
    // Keep the outgoing tab until the close transition finishes.
    property string renderedPage: "controls"
    Binding on renderedPage {
        when: panel.expanded || panel.motion === 0
        value: GlobalStates.islandPage
        restoreMode: Binding.RestoreNone
    }
    readonly property bool warp: renderedPage === "warp"
    readonly property bool screenTime: renderedPage === "screentime"
    readonly property bool cleanupActive: renderedPage === "cleanup"
    readonly property bool inbox: renderedPage === "notifications"
    readonly property int motionMs: Math.max(0, Math.min(1500, prefs.motionDuration))
    readonly property var motionCurve: [prefs.motionX1,prefs.motionY1,prefs.motionX2,prefs.motionY2,1,1]
    property real motion: expanded ? 1 : 0
    readonly property real expansion: Math.max(0, Math.min(1, motion))
    readonly property real stretch: Math.max(0, Math.min(1.25, motion))
    readonly property string transitionStyle: prefs.transitionStyle
    function segment(start, end) {
        const t = Math.max(0, Math.min(1, (expansion - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }
    readonly property real widthProgress: transitionStyle === "unfold" ? segment(0, 0.42)
        : transitionStyle === "sweep" ? segment(0.18, 1) : stretch
    readonly property real heightProgress: transitionStyle === "unfold" ? segment(0.32, 1)
        : transitionStyle === "sweep" ? segment(0, 0.52)
        : transitionStyle === "cascade" ? segment(0, 0.64) : stretch
    property real reveal: revealed ? 1 : 0
    Behavior on motion {
        NumberAnimation {
            duration: panel.expanded ? panel.motionMs : Math.round(panel.motionMs * 135/170)
            easing.type: panel.transitionStyle === "morph" ? Easing.BezierSpline : Easing.Linear
            easing.bezierCurve: panel.motionCurve
        }
    }
    Behavior on reveal {
        NumberAnimation { duration: panel.revealed ? 115 : 100; easing.type: Easing.OutQuad }
    }
    readonly property int headerHeight: showingOsd ? 48 : 10
    readonly property int controlsHeight: Math.max(controls.dialogHeight,
        Math.ceil(controls.contentHeight) + (controls.editMode ? 94 : 0))
    readonly property int inboxHeight: Math.min(460, 184 + Notifications.appNameList.length * 90)
    readonly property int bodyHeight: Math.min(height, headerHeight + 52 +
        (warp ? 328 : cleanupActive ? 508 : inbox ? inboxHeight : screenTime ? 450 : controlsHeight))
    property real pageHeight: bodyHeight
    Behavior on pageHeight {
        enabled: panel.expanded && panel.expansion === 1
        NumberAnimation {
            duration: Math.round(panel.motionMs * 140/170)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: panel.motionCurve
        }
    }
    IpcHandler {
        target: "island"
        function warp(): void { GlobalStates.openIsland("warp") }
        function cleanup(): void { GlobalStates.openIsland("cleanup") }
        function controls(): void { GlobalStates.openIsland("controls") }
        function screentime(): void { GlobalStates.openIsland("screentime") }
        function toggleScreenTime(): void {
            if (panel.expanded && panel.screenTime) panel.closeControls()
            else GlobalStates.openIsland("screentime")
        }
        function notifications(): void { GlobalStates.openIsland("notifications") }
        function close(): void { panel.closeControls() }
    }
    readonly property int compactWidth: Math.ceil((bar.requiredWidth + 40) / 16) * 16
    readonly property int openWidth: Math.min(screen.width - 20, Config.options.sidebar.quickSliders.enable && prefs.panelLayout === "console" && renderedPage === "controls" && !controls.editMode && prefs.enabled ? 610 : 488)
    // Keep the layer surface stable. Only the visible portion accepts pointer input.
    implicitWidth: Math.min(screen.width, Math.max(768, openWidth))
    implicitHeight: Math.min(screen.height - 16, 1040)
    anchors.top: !prefs.bottom
    anchors.bottom: prefs.bottom
    exclusiveZone: !prefs.autoHide && prefs.reserve ? 44 : 0
    color: "transparent"
    WlrLayershell.namespace: "jangir-Shell-island"
    // A fullscreen client can suppress frame callbacks on a covered Top surface.
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: expanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { item: hit }
    Item {
        id: hit
        // Track the entire rail before child controls handle their own hover events.
        z: 100
        anchors.horizontalCenter: parent.horizontalCenter
        y: panel.prefs.bottom ? panel.height - height : 0
        width: surface.width
        height: panel.expanded || panel.showingPopups ? surface.height : panel.fullscreen ? 0 : panel.revealed ? 44 : 4
        HoverHandler {
            id: pointer
            blocking: false
            onHoveredChanged: {
                if (hovered) linger.stop()
                else if (!panel.expanded) linger.restart()
            }
        }
    }
    Timer { id: linger; interval: 150 }
    function closeControls() { GlobalStates.sidebarRightOpen = false }
    function showSettings() {
        closeControls()
        GlobalStates.dashboardPage = 0
        GlobalStates.settingsOpen = true
    }
    onExpandedChanged: {
        if (expanded) {
            linger.stop()
            GlobalFocusGrab.addDismissable(panel)
            surface.forceActiveFocus()
        } else {
            GlobalFocusGrab.removeDismissable(panel)
        }
    }
    Connections {
        target: GlobalFocusGrab
        function onDismissed() { panel.closeControls() }
    }
    Connections {
        target: GlobalStates
        function onRequestBluetoothDialog() { GlobalStates.islandPage = "controls" }
    }
    Component.onDestruction: GlobalFocusGrab.removeDismissable(panel)
    readonly property color rim: Theme.mix(Theme.edge, Theme.panelAccent, expansion)
    readonly property color rimEnd: Theme.mix(Theme.tail, Theme.panelEnd, expansion)
    // Draw outside the clipped card without extending its input region.
    ShaderEffect {
        id: orbit
        anchors.fill: surface
        anchors.margins: -18
        z: 1
        enabled: false
        readonly property bool usePanelBorder: (panel.expanded || panel.motion > 0) && panel.renderedPage === "controls" && panel.prefs.panelBorder !== "follow"
        visible: panel.reveal > 0 && (usePanelBorder ? panel.prefs.panelBorder !== "off" : panel.prefs.orbitGlow)
        opacity: surface.opacity
        readonly property vector2d extent: Qt.vector2d(width, height)
        readonly property real corner: Math.min(surface.radius, surface.height / 2)
        readonly property color tint: panel.rim
        readonly property color accent: panel.rimEnd
        readonly property real frost: panel.prefs.panelBlur ? 1 : 0
        readonly property string effectName: usePanelBorder ? panel.prefs.panelBorder : panel.prefs.edgeAnimation
        readonly property real mode: ({
            orbit: 0, rail: 1, pulse: 2, comets: 3, marquee: 4, tide: 5,
            fireflies: 6, silk: 7, twin: 8, dashes: 9, eclipse: 10, prism: 11
        })[effectName] ?? 0
        property real phase: 0
        fragmentShader: Qt.resolvedUrl("island-border.frag.qsb")
        UniformAnimator {
            target: orbit
            uniform: "phase"
            from: 0
            to: 1
            duration: orbit.mode >= 7 ? 4400 : orbit.mode === 6 ? 7200 : orbit.mode === 0 ? 9400 : orbit.mode === 3 ? 5600 : 3600
            loops: Animation.Infinite
            running: orbit.visible
        }
    }
    Rectangle {
        id: surface
        anchors.horizontalCenter: parent.horizontalCenter
        // Keep the rail pinned to the screen edge as notifications grow inward.
        readonly property real baseHeight: Math.max(44, Math.min(panel.height, 44 + (panel.pageHeight - 44) * panel.heightProgress))
        property real popupExtent: panel.showingPopups
            ? Math.min(Math.max(64, popups.contentHeight) + 14, 348, Math.max(0, panel.height - 44)) : 0
        Behavior on popupExtent {
            enabled: !GlobalStates.screenLocked
            NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
        }
        property real railWidth: panel.showingPopups ? Math.max(panel.compactWidth, Appearance.sizes.notificationPopupWidth + 24) : panel.compactWidth
        Behavior on railWidth { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
        y: panel.prefs.bottom ? panel.height - height + offset : -offset
        readonly property real offset: (1 - panel.reveal) * 38
        width: Math.min(panel.width, railWidth + (panel.openWidth - railWidth) * panel.widthProgress)
        height: Math.min(panel.height, baseHeight + popupExtent)
        opacity: panel.reveal
        visible: opacity > 0
        clip: true
        readonly property real restRadius: Theme.finish?.radius ?? 20
        radius: restRadius + panel.expansion * ((Theme.styledPanel ? Theme.cardRadius : Theme.panelSkin ? Theme.panelSkin.radius + 7 : Theme.finish ? restRadius + 6 : 28) - restRadius)
        // Fade the surface only. Text and interactive tiles stay legible.
        readonly property real railAlpha: Theme.finish?.glass ?? 1
        readonly property real panelAlpha: 1 - Math.max(0, Math.min(100, panel.prefs.panelTransparency))/100
        color: Theme.alpha(Theme.background, railAlpha + (panelAlpha - railAlpha) * panel.expansion)
        border.width: 1
        border.color: Theme.alpha(panel.rim, Theme.finish ? 0.57 : 0.42)
        Keys.onEscapePressed: panel.closeControls()
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius
            opacity: (1 - panel.expansion) * (Theme.finish ? 1 : 0)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.alpha(Theme.edge, Theme.finish ? 0.26 - panel.expansion * 0.12 : 0.12) }
                GradientStop { position: 0.45; color: Theme.alpha(Theme.primary, 0.015) }
                GradientStop { position: 1; color: Theme.finish ? Theme.alpha(Theme.tail, 0.24 - panel.expansion * 0.14) : Theme.alpha(Theme.secondary, 0.08) }
            }
        }
        Rectangle {
            visible: !!Theme.finish
            anchors.horizontalCenter: parent.horizontalCenter
            y: panel.prefs.bottom ? 1 : parent.height - height - 1
            width: parent.width * (Theme.style === "sundial" ? 0.34 : 0.78)
            height: Theme.style === "sundial" ? 2 : 1
            radius: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.32; color: panel.rim }
                GradientStop { position: 0.68; color: panel.rimEnd }
                GradientStop { position: 1; color: "transparent" }
            }
        }
        TapHandler {
            acceptedButtons: Qt.RightButton
            enabled: !panel.expanded && !panel.showingPopups
            onTapped: panel.showSettings()
        }
        Bar.NetworkSpeed {
            id: speed
            visible: bar.islandStyle === "minimal_rail"
            opacity: 0
            enabled: false
        }
        CollapsedBar {
            id: bar
            width: panel.expanded ? panel.openWidth - 24 : requiredWidth
            opacity: panel.showingOsd ? 1 : Math.max(0, 1 - panel.expansion * 3)
            visible: opacity > 0
            enabled: !panel.expanded
            anchors.horizontalCenter: parent.horizontalCenter
            y: panel.prefs.bottom ? surface.height - 40 : 4
            isBottom: panel.prefs.bottom
            islandStyle: Theme.finish?.layout ?? panel.prefs.style
            timeString: DateTime.time
            dateString: DateTime.shortDate
            ramString: ResourceUsage.kbToGbString(ResourceUsage.memoryUsed)
            netDownString: speed.formatRate(speed.downloadBytesPerSecond, true)
            netUpString: speed.formatRate(speed.uploadBytesPerSecond, true)
            notificationCount: Notifications.unread
            hasOsd: panel.showingOsd
            osdType: GlobalStates.osdIndicatorType
            osdValue: osdType === "brightness" ? (Brightness.getMonitorForScreen(panel.screen)?.brightness ?? 0)
                                              : isMuted ? 0 : Audio.value
            osdLabel: osdType === "mic" ? (Audio.source?.audio?.muted ? "Mic muted" : "Mic on")
                : osdType === "volume" && isMuted ? "Muted" : ""
            currentVolume: Audio.value
            isMuted: Audio.sink?.audio?.muted ?? false
            hasBattery: Battery.available
            isLaptop: Battery.available
            isCharging: Battery.isCharging
            batteryPct: Battery.percentage * 100
            isAudioPlaying: MprisController.activePlayer?.isPlaying ?? false
            matrixStreamEnabled: panel.prefs.animatedDots
            railMotion: panel.prefs.railMotion
            visualizerEnabled: panel.prefs.visualizer
            cavaBars: GlobalStates.visualizerPoints.slice(0, 8).map(v => Math.min(1, v / 1000))
            onClockClicked: GlobalStates.sidebarRightOpen = !panel.expanded
            onNotificationClicked: GlobalStates.openIsland("notifications")
        }
        Item {
            id: body
            width: panel.openWidth - 24
            height: panel.bodyHeight - panel.headerHeight - 10
            anchors.horizontalCenter: parent.horizontalCenter
            y: panel.prefs.bottom ? surface.height - surface.baseHeight + 10 : panel.headerHeight
            opacity: panel.transitionStyle === "morph" ? Math.max(0, (panel.expansion - 0.25) / 0.75)
                : panel.transitionStyle === "unfold" ? panel.segment(0.32, 0.74) : panel.segment(0.1, 0.55)
            transform: Translate {
                x: panel.transitionStyle === "sweep" ? (1 - panel.segment(0.12, 1)) * panel.openWidth : 0
                y: panel.transitionStyle === "unfold" ? (panel.prefs.bottom ? 1 : -1) * 70 * (1 - panel.heightProgress) : 0
            }
            visible: opacity > 0
            enabled: panel.expanded
            RowLayout {
                id: tabs
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 16
                height: 38
                spacing: 5
                IslandAction { label: "Controls"; icon: "tune"; selected: panel.renderedPage === "controls"; onClicked: GlobalStates.islandPage = "controls" }
                IslandAction {
                    label: Notifications.unread > 0 ? "Inbox · " + Notifications.unread : "Inbox"
                    icon: "notifications"
                    selected: panel.inbox
                    onClicked: GlobalStates.islandPage = "notifications"
                }
                IslandAction { label: "Cleanup"; icon: "cleaning_services"; selected: panel.cleanupActive; onClicked: GlobalStates.islandPage = "cleanup" }
                IslandAction { label: "Time"; icon: "hourglass_top"; selected: panel.screenTime; onClicked: GlobalStates.islandPage = "screentime" }
                IslandAction { label: ""; icon: "close"; Layout.fillWidth: false; implicitWidth: 34; onClicked: panel.closeControls() }
            }
            WarpPage {
                anchors.fill: parent
                anchors.margins: 8
                anchors.topMargin: 46
                visible: panel.warp && panel.expanded
            }
            CleanupPage {
                anchors.fill: parent
                anchors.topMargin: 46
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                visible: panel.cleanupActive && panel.expanded
            }
            ScreenTimePage {
                anchors.fill: parent
                anchors.topMargin: 46
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                visible: panel.screenTime
            }
            Controls.CenterWidgetGroup {
                anchors.fill: parent
                anchors.topMargin: 46
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.bottomMargin: 6
                visible: panel.inbox
            }
            Controls.SidebarRightContent {
                id: controls
                islandControls: true
                entrance: panel.transitionStyle === "cascade" ? panel.expansion : 1
                anchors.fill: parent
                anchors.topMargin: 42
                sidebarWidth: width
                visible: panel.renderedPage === "controls"
            }
        }

        Widgets.NotificationListView {
            id: popups
            popup: true
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(1, surface.width - 24)
            height: Math.max(1, surface.popupExtent - 14)
            y: panel.prefs.bottom ? 10 : surface.height - surface.popupExtent + 4
            visible: panel.showingPopups
            clip: true
            verticalLayoutDirection: panel.prefs.bottom ? ListView.BottomToTop : ListView.TopToBottom
            onCountChanged: if (count > 0 && !dragging) Qt.callLater(positionViewAtBeginning)
        }
    }
}
