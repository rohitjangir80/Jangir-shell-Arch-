import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import Quickshell.Io
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

import qs.modules.jangir.equalizer
import Qt5Compat.GraphicalEffects

Scope {
    id: root
    property bool advanced: false
    // Keep the window alive through the exit, including a mid-flight reversal.
    readonly property string motion: Config.options.sidebar.musicMotion
    property real unfold: 0
    readonly property bool showing: GlobalStates.sidebarLeftOpen && !GlobalStates.screenLocked
    onShowingChanged: animatePanel()
    Component.onCompleted: animatePanel()
    function animatePanel() {
        fold.stop()
        fold.to = showing ? 1 : 0
        const duration = motion === "instant" ? 0 : motion === "spring" ? 480 : motion === "drift" ? 320 : 430
        fold.duration = Math.round(duration * Math.abs(fold.to - unfold) * (showing ? 1 : 0.65))
        fold.start()
    }
    NumberAnimation {
        id: fold
        target: root
        property: "unfold"
        easing.type: Easing.InOutCubic
        onFinished: if (!GlobalStates.sidebarLeftOpen) root.advanced = false
    }
    CompositorGlobalShortcut {
        name: "sidebarLeftToggleDetach"
        description: "Switch between player and advanced equalizer"
        onPressed: {
            root.advanced = !GlobalStates.sidebarLeftOpen || !root.advanced
            GlobalStates.sidebarLeftOpen = true
        }
    }
    IpcHandler {
        target: "equalizer"
        function toggle(): void { GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen }
    }
    Loader {
        active: !GlobalStates.screenLocked && (root.showing || root.unfold > 0)
        sourceComponent: PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            mask: root.showing ? null : emptyMask
            Region { id: emptyMask }
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            color: "transparent"
            WlrLayershell.namespace: "quickshell:sidebarLeft"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: GlobalStates.sidebarLeftOpen = false
            }
            Rectangle {
                id: card
                enabled: root.showing
                opacity: root.motion === "unfold" ? Math.min(1,root.unfold*4) : root.unfold
                readonly property real bounce: 1 - Math.pow(1-root.unfold, 2) * Math.cos(root.unfold * 6)
                transform: [
                    Rotation {
                        origin.x: 0; origin.y: card.height/2
                        axis { x: 0; y: 1; z: 0 }
                        angle: root.motion === "hinge" ? 78*(1-root.unfold) : 0
                    },
                    Scale {
                        origin.x: card.width/2
                        origin.y: root.motion === "unfold" ? 14 : card.height/2
                        xScale: root.motion === "spring" ? 0.72 + 0.28*card.bounce
                            : root.motion === "unfold" ? .13 + .87*Math.sin(Math.min(1,root.unfold*1.55)*Math.PI/2) : 1
                        yScale: root.motion === "unfold" ? .035 + .965*Math.pow(root.unfold,1.65) : xScale
                    },
                    Translate {
                        x: root.motion === "drift" ? -156*(1-root.unfold) : 0
                        y: root.motion === "spring" ? 54*(1-card.bounce) : 0
                    }
                ]
                readonly property var prefs: Config.options.sidebar
                width: Math.min(win.width-16, root.advanced ? 838 : playerDeck.studio ? 826 : 550)
                height: Math.min(win.height-16, root.advanced ? 656 : playerDeck.studio ? 412 : 562)
                readonly property real spanX: Math.max(0, win.width-width-16)
                readonly property real spanY: Math.max(0, win.height-height-16)
                property real dragX: 0
                property real dragY: 0
                x: Math.round(8 + Math.max(0, Math.min(spanX, grip.moving ? dragX : prefs.musicX < 0 ? 4 : prefs.musicX*spanX)))
                y: Math.round(8 + Math.max(0, Math.min(spanY, grip.moving ? dragY : prefs.musicY < 0 ? (Config.options.island.bottom ? 4 : 42) : prefs.musicY*spanY)))
                // Consume presses on blank card space before they reach the backdrop.
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                MouseArea {
                    id: grip
                    enabled: !card.prefs.musicLocked
                    visible: enabled
                    onEnabledChanged: if (!enabled) moving = false
                    z: 10
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width * 0.48
                    height: 24
                    hoverEnabled: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point grab
                    property bool moving: false
                    onCanceled: moving = false
                    onPressed: mouse => {
                        grab = Qt.point(mouse.x + x, mouse.y)
                    }
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const pt = mapToItem(win.contentItem, mouse.x, mouse.y)
                        card.dragX = pt.x - grab.x - 8
                        card.dragY = pt.y - grab.y - 8
                        moving = true
                    }
                    onReleased: {
                        if (!moving || card.prefs.musicLocked) return
                        if (card.spanX) card.prefs.musicX = Math.max(0, Math.min(1, card.dragX / card.spanX))
                        if (card.spanY) card.prefs.musicY = Math.max(0, Math.min(1, card.dragY / card.spanY))
                        moving = false
                    }
                    onDoubleClicked: {
                        card.prefs.musicX = -1
                        card.prefs.musicY = -1
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        height: 4; radius: 2
                        width: grip.containsMouse ? 76 : 50
                        color: root.advanced ? Appearance.colors.colPrimary : playerDeck.accent
                        opacity: grip.containsMouse ? 1 : 0.52
                        Behavior on width { NumberAnimation { duration: 145; easing.type: Easing.OutCubic } }
                    }
                }
                radius: root.advanced ? 19 : playerDeck.glacier ? 14 : playerDeck.studio ? 27 : 19
                color: root.advanced ? Appearance.colors.colLayer0 : playerDeck.panel
                border.color: Qt.alpha(root.advanced ? Appearance.colors.colPrimary : playerDeck.accent,0.36)
                focus: true
                Keys.onEscapePressed: {
                    if (root.advanced) root.advanced = false
                    else GlobalStates.sidebarLeftOpen = false
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: card.radius-1
                    visible: !root.advanced && playerDeck.themed
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.alpha(playerDeck.startTone,0.14) }
                        GradientStop { position: 0.44; color: "transparent" }
                        GradientStop { position: 1; color: Qt.alpha(playerDeck.endTone,0.09) }
                    }
                }
                Image {
                    id: backdrop
                    anchors.fill: parent
                    source: eq.player?.trackArtUrl ?? ""
                    sourceSize.width: 320
                    asynchronous: true
                    visible: false
                    fillMode: Image.PreserveAspectCrop
                }
                FastBlur {
                    anchors.fill: parent
                    anchors.margins: 2
                    source: backdrop
                    radius: 64
                    opacity: 0.14
                    layer.enabled: true
                    layer.effect: OpacityMask {
                        maskSource: Rectangle { width: card.width-4; height: card.height-4; radius: card.radius - 2 }
                    }
                }
                EqualizerView {
                    id: eq
                    anchors.fill: parent
                    anchors.topMargin: 32
                    visible: root.advanced
                    player: MprisController.activePlayer
                    displayedArtFilePath: player?.trackArtUrl ?? ""
                    onCloseRequested: root.advanced = false
                }
                StyledText {
                    visible: root.advanced
                    x: 22; y: 10
                    text: "‹   Back to player"
                    color: Appearance.colors.colPrimary
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.advanced = false }
                }
                MusicDeck {
                    id: playerDeck
                    style: card.prefs.musicStyle
                    anchors.centerIn: parent
                    width: studio ? 782 : 506; height: studio ? 368 : 518
                    scale: Math.min(1, (card.width-24)/width, (card.height-24)/height)
                    visible: !root.advanced
                    eq: parent.eqController
                    onAdvanced: root.advanced = true
                }
                readonly property var eqController: eq
            }
        }
    }
    IpcHandler {
        target: "sidebarLeft"

        function toggle(): void {
            GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen
        }

        function close(): void {
            GlobalStates.sidebarLeftOpen = false
        }

        function open(): void {
            GlobalStates.sidebarLeftOpen = true
        }
    }

    CompositorGlobalShortcut {
        name: "sidebarLeftToggle"
        description: "Toggles left sidebar on press"

        onPressed: {
            GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen;
        }
    }

    CompositorGlobalShortcut {
        name: "sidebarLeftOpen"
        description: "Opens left sidebar on press"

        onPressed: {
            GlobalStates.sidebarLeftOpen = true;
        }
    }

    CompositorGlobalShortcut {
        name: "sidebarLeftClose"
        description: "Closes left sidebar on press"

        onPressed: {
            GlobalStates.sidebarLeftOpen = false;
        }
    }

}
