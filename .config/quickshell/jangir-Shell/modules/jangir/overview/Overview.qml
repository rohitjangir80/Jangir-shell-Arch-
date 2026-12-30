import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import Qt.labs.synchronizer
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
    readonly property bool gallery: Config.options.overview.style === "default"
        && Config.options.overview.enable && !dontAutoCancelSearch && !panelWindow.searchingText
    readonly property bool showing: !GlobalStates.screenLocked &&
        (GlobalStates.overviewOpen || ((gallery || clipping) && reveal > 0))
    NumberAnimation {
        id: fold
        target: overviewScope
        property: "reveal"
    }
    function animateGallery(open) {
        fold.stop()
        if ((!gallery && !clipping) || GlobalStates.screenLocked) {
            reveal = 0
            return
        }
        fold.to = open ? 1 : 0
        fold.duration = clipping && motion === "instant" ? 0 : open ? 390 : 230
        fold.easing.type = open ? Easing.OutQuart : Easing.InCubic
        fold.start()
    }

    PanelWindow {
        id: panelWindow
        property string searchingText: ""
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
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.overviewOpen ? (overviewScope.dontAutoCancelSearch ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive) : WlrKeyboardFocus.None
        color: "transparent"

        // While a window preview is being dragged, take input over the whole screen.
        // Otherwise the pointer leaves the mask, Hyprland ends the focus grab and the overview closes.
        readonly property bool windowDragging: (overviewLoader.item?.draggingFromWorkspace ?? -1) !== -1
        mask: Region {
            item: GlobalStates.overviewOpen ? (panelWindow.windowDragging ? fullscreenMask : columnMask) : null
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

        Connections {
            target: GlobalStates
            function onOverviewOpenChanged() {
                if (GlobalStates.overviewOpen && !overviewScope.dontAutoCancelSearch)
                    overviewScope.clipping = false
                overviewScope.animateGallery(GlobalStates.overviewOpen)
                if (!GlobalStates.overviewOpen) {
                    searchWidget.disableExpandAnimation();
                    overviewScope.dontAutoCancelSearch = false;
                    GlobalFocusGrab.dismiss();
                } else {
                    if (!overviewScope.dontAutoCancelSearch) {
                        searchWidget.cancelSearch();
                        columnLayout.forceActiveFocus();
                    }
                    GlobalFocusGrab.addDismissable(panelWindow);
                }
            }
        }

        Connections {
            target: GlobalFocusGrab
            function onDismissed() {
                GlobalStates.overviewOpen = false;
            }
        }
        implicitWidth: columnLayout.implicitWidth
        implicitHeight: columnLayout.implicitHeight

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
                horizontalCenterOffset: searchWidget.historyStyle === "journal" ? Math.max(0,(parent.width-width)/2-22) : 0
                topMargin: {
                    if (overviewScope.clipping) {
                        const room = Math.max(0,parent.height-height)
                        if (searchWidget.historyStyle === "journal") return Math.min(54,room/2)
                        if (searchWidget.historyStyle === "cards") return Math.max(0,room-42)
                        if (searchWidget.historyStyle === "compact") return room*0.32
                    }
                    return panelWindow.barOverlapActive ? Appearance.sizes.barHeight - Config.options.bar.frameThickness : 0
                }
            }
            spacing: -8

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    GlobalStates.overviewOpen = false;
                } else if (event.key === Qt.Key_Left) {
                    if (!panelWindow.searchingText)
                        Hyprland.dispatch("workspace r-1");
                } else if (event.key === Qt.Key_Right) {
                    if (!panelWindow.searchingText)
                        Hyprland.dispatch("workspace r+1");
                }
            }

            SearchWidget {
                id: searchWidget
                historyMode: overviewScope.clipping
                visible: overviewScope.dontAutoCancelSearch || (overviewScope.clipping && !GlobalStates.overviewOpen && overviewScope.reveal > 0)
                opacity: overviewScope.clipping ? overviewScope.reveal : 1
                transform: [
            Rotation {
                origin.x: searchWidget.width/2; origin.y: 0
                axis { x: 1; y: 0; z: 0 }
                angle: overviewScope.motion === "fold" ? -68*(1-overviewScope.reveal) : 0
            },
            Scale {
                origin.x: searchWidget.width/2; origin.y: searchWidget.height/2
                xScale: overviewScope.motion === "bloom" ? 0.68+0.32*overviewScope.reveal : overviewScope.motion === "fold" ? 0.9+0.1*overviewScope.reveal : 1
                yScale: xScale
            },
            Translate {
                x: overviewScope.motion === "glide" ? -145*(1-overviewScope.reveal) : 0
                y: overviewScope.motion === "lift" ? 100*(1-overviewScope.reveal) : overviewScope.motion === "fold" ? -24*(1-overviewScope.reveal) : 0
            }
        ]
                enabled: visible
                anchors.horizontalCenter: parent.horizontalCenter
                Synchronizer on searchingText {
                    property alias source: panelWindow.searchingText
                }
            }

            Loader {
                id: overviewLoader
                active: overviewScope.showing && !overviewScope.clipping && (Config?.options.overview.enable ?? true)
                sourceComponent: (Config?.options.overview.style ?? "default") === "niri" ? niriComponent : defaultComponent

                Component {
                    id: defaultComponent
                    OverviewWidget {
                        readonly property real progress: overviewScope.gallery && (fold.running || !GlobalStates.overviewOpen) ? overviewScope.reveal : 1
                        opacity: Math.min(1, progress*2)
                        transform: [
                            Rotation {
                                origin.x: overviewLoader.width/2
                                origin.y: 0
                                axis { x: 1; y: 0; z: 0 }
                                angle: -62*(1-galleryView.progress)
                            },
                            Scale {
                                origin.x: overviewLoader.width/2
                                xScale: 0.72+0.28*galleryView.progress
                                yScale: 0.55+0.45*galleryView.progress
                            },
                            Translate { y: -36*(1-galleryView.progress) }
                        ]
                        id: galleryView
                        screen: panelWindow.screen
                        visible: (panelWindow.searchingText == "")
                    }
                }

                Component {
                    id: niriComponent
                    NiriOverview {
                        screen: panelWindow.screen
                        visible: (panelWindow.searchingText == "")
                    }
                }
            }
        }
    }

    function toggleClipboard() {
        if (GlobalStates.overviewOpen && overviewScope.dontAutoCancelSearch) {
            GlobalStates.overviewOpen = false;
            return;
        }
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
            GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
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
            GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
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