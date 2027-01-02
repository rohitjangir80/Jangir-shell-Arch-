import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: overviewScope
    property bool dontAutoCancelSearch: false
    property real reveal: 0
    property bool clipping: false
    readonly property string motion: clipping ? Config.options.search.clipboardMotion : "fade"
    readonly property bool atlas: Config.options.overview.style === "atlas" && Config.options.overview.enable && !dontAutoCancelSearch && !clipping
    readonly property bool gallery: Config.options.overview.style === "default"
        && Config.options.overview.enable && !dontAutoCancelSearch && !clipping
    readonly property bool showing: !GlobalStates.screenLocked &&
        (GlobalStates.overviewOpen || ((gallery || atlas || clipping) && reveal > 0))
    NumberAnimation {
        id: fold
        target: overviewScope
        property: "reveal"
    }
    function animateGallery(open) {
        fold.stop()
        if ((!gallery && !atlas && !clipping) || GlobalStates.screenLocked) {
            reveal = 0
            return
        }
        fold.to = open ? 1 : 0
        if (atlas) {
            fold.duration = Math.max(1, Math.round(Math.abs(fold.to - reveal) * (open ? 390 : 225)))
            fold.easing.type = open ? Easing.OutQuart : Easing.InCubic
            fold.start()
            return
        }
        fold.duration = motion === "instant" ? 0 : motion === "cascade" ? (open ? 460 : 260) : open ? 390 : 230
        fold.easing.type = motion === "cascade" ? Easing.InOutQuad : open ? Easing.OutQuart : Easing.InCubic
        fold.start()
    }

    PanelWindow {
        id: panelWindow
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(panelWindow.screen)
        readonly property bool barCenterOnly: Config.options.bar.layouts.leftLayout.length === 0
            && Config.options.bar.layouts.rightLayout.length === 0
            && !Config.options.bar.vertical

        readonly property bool barOverlapActive: panelWindow.barCenterOnly
            && Config.options.bar.centerOnlyReserveFrame
            && !Config.options.bar.bottom
            && !Config.options.bar.autoHide.enable
        property bool monitorIsFocused: (Hyprland.focusedMonitor?.id == monitor?.id)
        visible: overviewScope.showing

        WlrLayershell.namespace: "quickshell:overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: GlobalStates.overviewOpen ? (overviewScope.dontAutoCancelSearch ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive) : WlrKeyboardFocus.None
        color: "transparent"
        readonly property var atlasView: overviewScope.atlas ? overviewLoader.item : null

        // While a window preview is being dragged, take input over the whole screen.
        // Otherwise the pointer leaves the mask, Hyprland ends the focus grab and the overview closes.
        readonly property bool windowDragging: (overviewLoader.item?.draggingFromWorkspace ?? -1) !== -1
        mask: Region {
            item: GlobalStates.overviewOpen ? ((panelWindow.windowDragging || panelWindow.atlasView?.adjusting || searchWidget.grip.pressed) ? fullscreenMask : columnMask) : null
            Region {
                item: searchWidget.clipboardPopover.visible ? searchWidget.clipboardPopover : null
            }
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Let Wayland map the layer and commit its input region before grabbing.
        Timer {
            id: focusAfterMap
            interval: 40
            onTriggered: {
                if (GlobalStates.overviewOpen && panelWindow.visible)
                    GlobalFocusGrab.addDismissable(panelWindow)
            }
        }
        Component.onDestruction: GlobalFocusGrab.removeDismissable(panelWindow)
        Connections {
            target: GlobalStates
            function onScreenLockedChanged() {
                if (GlobalStates.screenLocked) {
                    GlobalStates.overviewOpen = false
                    fold.stop()
                    overviewScope.reveal = 0
                }
            }
            function onOverviewOpenChanged() {
                if (GlobalStates.overviewOpen && !overviewScope.dontAutoCancelSearch)
                    overviewScope.clipping = false
                overviewScope.animateGallery(GlobalStates.overviewOpen)
                if (!GlobalStates.overviewOpen) {
                    focusAfterMap.stop()
                    searchWidget.disableExpandAnimation();
                    overviewScope.dontAutoCancelSearch = false;
                    GlobalFocusGrab.removeDismissable(panelWindow);
                } else {
                    if (!overviewScope.dontAutoCancelSearch) panelWindow.resetWorkspaceFocus()
                    focusAfterMap.restart()
                }
            }
        }

        Connections {
            target: GlobalFocusGrab
            function onDismissed() {
                if (focusAfterMap.running) return
                GlobalStates.overviewOpen = false;
            }
        }
        implicitWidth: columnLayout.implicitWidth
        implicitHeight: columnLayout.implicitHeight

        function refreshGrab() {
            focusAfterMap.restart()
            GlobalFocusGrab.removeDismissable(panelWindow)
        }
        function resetWorkspaceFocus() {
            searchWidget.cancelSearch()
            columnLayout.forceActiveFocus()
        }
        function resetClipFilter() { searchWidget.clipFilter = 0 }
        function setSearchingText(text) {
            searchWidget.setSearchingText(text);
            searchWidget.focusFirstItem();
        }

        Item {
            id: fullscreenMask
            anchors.fill: parent
        }

        // Unscaled stand-in for columnLayout. Region ignores the open-animation scale,
        // so masking columnLayout directly leaves its outer edges unclickable.
        Item {
            id: columnMask
            x: columnLayout.x
            y: columnLayout.y
            width: columnLayout.width
            height: columnLayout.height
        }

        Column {
            id: columnLayout
            visible: overviewScope.showing
            enabled: GlobalStates.overviewOpen
            transformOrigin: Item.Top
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                horizontalCenterOffset: panelWindow.atlasView ? panelWindow.atlasView.frameX - (parent.width - width)/2
                    : overviewScope.clipping ? searchWidget.grip.panelX - (parent.width-width)/2 : 0
                topMargin: panelWindow.atlasView ? panelWindow.atlasView.frameY : overviewScope.clipping ? searchWidget.grip.panelY
                    : panelWindow.barOverlapActive ? Appearance.sizes.barHeight - Config.options.bar.frameThickness : 0
            }
            spacing: -8

            Keys.onPressed: event => {
                if (overviewScope.atlas && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                    Hyprland.dispatch("hl.dsp.focus({ workspace = " + (event.key - Qt.Key_0) + " })")
                    GlobalStates.overviewOpen = false
                    event.accepted = true
                } else if (overviewScope.atlas && event.key === Qt.Key_Space) {
                    Hyprland.dispatch('hl.dsp.workspace.toggle_special("special")')
                    GlobalStates.overviewOpen = false
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    GlobalStates.overviewOpen = false;
                } else if (event.key === Qt.Key_Left) {
                    if (!overviewScope.dontAutoCancelSearch)
                        Hyprland.dispatch('hl.dsp.focus({ workspace = "r-1" })');
                } else if (event.key === Qt.Key_Right) {
                    if (!overviewScope.dontAutoCancelSearch)
                        Hyprland.dispatch('hl.dsp.focus({ workspace = "r+1" })');
                }
            }

            SearchWidget {
                id: searchWidget
                historyMode: overviewScope.clipping
                cascadeProgress: overviewScope.motion === "cascade" ? overviewScope.reveal : 1
                visible: overviewScope.dontAutoCancelSearch || (overviewScope.clipping && !GlobalStates.overviewOpen && overviewScope.reveal > 0)
                opacity: overviewScope.clipping ? overviewScope.reveal : 1
                transform: [
                    Rotation {
                        origin.x: overviewScope.motion === "page" ? 0 : searchWidget.width/2
                        origin.y: overviewScope.motion === "page" ? searchWidget.height/2 : 0
                        axis { x: overviewScope.motion === "page" ? 0 : 1; y: overviewScope.motion === "page" ? 1 : 0; z: 0 }
                        angle: overviewScope.motion === "page" ? 72*(1-overviewScope.reveal) : overviewScope.motion === "fold" ? -68*(1-overviewScope.reveal) : 0
                    },
                    Scale {
                        origin.x: searchWidget.width/2; origin.y: searchWidget.height/2
                        xScale: overviewScope.motion === "bloom" ? 0.68+0.32*overviewScope.reveal : overviewScope.motion === "fold" ? 0.9+0.1*overviewScope.reveal : 1
                        yScale: overviewScope.motion === "curtain" ? 0.025 + 0.975*overviewScope.reveal : xScale
                    },
                    Translate {
                        x: overviewScope.motion === "glide" ? -145*(1-overviewScope.reveal) : 0
                        y: overviewScope.motion === "lift" ? 100*(1-overviewScope.reveal) : overviewScope.motion === "fold" ? -24*(1-overviewScope.reveal) : 0
                    }
                ]
                enabled: visible
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Loader {
                id: overviewLoader
                visible: active
                readonly property real progress: (overviewScope.gallery || overviewScope.atlas) && (fold.running || !GlobalStates.overviewOpen) ? overviewScope.reveal : 1
                opacity: Math.min(1, progress*2)
                transform: [
                    Rotation {
                        origin.x: overviewLoader.width/2
                        origin.y: 0
                        axis { x: 1; y: 0; z: 0 }
                        angle: -62*(1-overviewLoader.progress)
                    },
                    Scale {
                        origin.x: overviewLoader.width/2
                        xScale: 0.72+0.28*overviewLoader.progress
                        yScale: 0.55+0.45*overviewLoader.progress
                    },
                    Translate { y: -36*(1-overviewLoader.progress) }
                ]
                active: overviewScope.showing && !overviewScope.dontAutoCancelSearch && !overviewScope.clipping && (Config?.options.overview.enable ?? true)
                sourceComponent: overviewScope.atlas ? atlasComponent : (Config?.options.overview.style ?? "default") === "niri" ? niriComponent : defaultComponent

                Component {
                    id: atlasComponent
                    AtlasOverview {
                        screen: panelWindow.screen
                        areaWidth: panelWindow.width
                        areaHeight: panelWindow.height
                        progress: overviewLoader.progress
                    }
                }
                Component {
                    id: defaultComponent
                    OverviewWidget {
                        screen: panelWindow.screen
                    }
                }

                Component {
                    id: niriComponent
                    NiriOverview {
                        screen: panelWindow.screen
                    }
                }
            }
        }
    }

    function toggleWorkspaces() {
        if (GlobalStates.screenLocked || !Config.options.overview.enable) return
        if (GlobalStates.overviewOpen && dontAutoCancelSearch) {
            // Reuse the mapped surface when switching from clipboard or emoji search.
            panelWindow.refreshGrab()
            clipping = false
            dontAutoCancelSearch = false
            panelWindow.resetWorkspaceFocus()
            animateGallery(true)
            return
        }
        GlobalStates.overviewOpen = !GlobalStates.overviewOpen
    }

    function toggleClipboard() {
        if (GlobalStates.overviewOpen && overviewScope.dontAutoCancelSearch) {
            GlobalStates.overviewOpen = false;
            return;
        }
        if (GlobalStates.overviewOpen) panelWindow.refreshGrab()
        panelWindow.resetClipFilter()
        overviewScope.clipping = true
        overviewScope.dontAutoCancelSearch = true
        panelWindow.setSearchingText(Config.options.search.prefix.clipboard)
        if (GlobalStates.overviewOpen) overviewScope.animateGallery(true)
        GlobalStates.overviewOpen = true;
    }

    function toggleEmojis() {
        if (GlobalStates.overviewOpen && overviewScope.dontAutoCancelSearch) {
            GlobalStates.overviewOpen = false;
            return;
        }
        if (GlobalStates.overviewOpen) panelWindow.refreshGrab()
        overviewScope.clipping = false
        overviewScope.dontAutoCancelSearch = true;
        panelWindow.setSearchingText(Config.options.search.prefix.emojis);
        GlobalStates.overviewOpen = true;
    }

    function toggleSymbols() {
        if (GlobalStates.overviewOpen && overviewScope.dontAutoCancelSearch) {
            GlobalStates.overviewOpen = false;
            return;
        }
        if (GlobalStates.overviewOpen) panelWindow.refreshGrab()
        overviewScope.clipping = false
        overviewScope.dontAutoCancelSearch = true;
        panelWindow.setSearchingText(Config.options.search.prefix.symbols);
        GlobalStates.overviewOpen = true;
    }

    IpcHandler {
        target: "search"

        function toggle() {
            GlobalStates.appsOpen = !GlobalStates.appsOpen;
        }
        function workspacesToggle() {
            overviewScope.toggleWorkspaces()
        }
        function close() {
            GlobalStates.appsOpen = false;
            GlobalStates.overviewOpen = false;
        }
        function open() {
            GlobalStates.appsOpen = true;
        }
        function toggleReleaseInterrupt() {
            GlobalStates.superReleaseMightTrigger = false;
        }
        function clipboardToggle() {
            overviewScope.toggleClipboard();
        }
    }

    CompositorGlobalShortcut {
        name: "searchToggle"
        description: "Toggles search on press"

        onPressed: {
            GlobalStates.appsOpen = !GlobalStates.appsOpen;
        }
    }
    CompositorGlobalShortcut {
        name: "overviewWorkspacesClose"
        description: "Closes overview on press"

        onPressed: {
            GlobalStates.overviewOpen = false;
        }
    }
    CompositorGlobalShortcut {
        name: "overviewWorkspacesToggle"
        description: "Toggles overview on press"

        onPressed: {
            overviewScope.toggleWorkspaces()
        }
    }
    CompositorGlobalShortcut {
        name: "searchToggleRelease"
        description: "Toggles search on release"

        onPressed: {
            GlobalStates.superReleaseMightTrigger = true;
        }

        onReleased: {
            if (!GlobalStates.superReleaseMightTrigger) {
                GlobalStates.superReleaseMightTrigger = true;
                return;
            }
            GlobalStates.appsOpen = !GlobalStates.appsOpen;
        }
    }
    CompositorGlobalShortcut {
        name: "searchToggleReleaseInterrupt"
        description: "Interrupts possibility of search being toggled on release. " + "This is necessary because GlobalShortcut.onReleased in quickshell triggers whether or not you press something else while holding the key. " + "To make sure this works consistently, use binditn = MODKEYS, catchall in an automatically triggered submap that includes everything."

        onPressed: {
            GlobalStates.superReleaseMightTrigger = false;
        }
    }
    CompositorGlobalShortcut {
        name: "overviewClipboardToggle"
        description: "Toggle clipboard query on overview widget"

        onPressed: {
            overviewScope.toggleClipboard();
        }
    }

    CompositorGlobalShortcut {
        name: "overviewEmojiToggle"
        description: "Toggle emoji query on overview widget"

        onPressed: {
            overviewScope.toggleEmojis();
        }
    }

    CompositorGlobalShortcut {
        name: "overviewSymbolsToggle"
        description: "Toggle material symbols search on overview widget"

        onPressed: {
            overviewScope.toggleSymbols();
        }
    }
}