
pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

Item {
    id: root
    required property var screen
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    readonly property var toplevels: ToplevelManager.toplevels
    // Clamp to avoid lock-screen temp workspace (2147483647 - N) leaking into UI
    readonly property int effectiveActiveWorkspaceId: Math.max(1, Math.min(100, monitor?.activeWorkspace?.id ?? 1))
    readonly property bool atlas: Config.options.overview.style === "atlas"
    readonly property int workspacesShown: Config.options.overview.rows * Config.options.overview.columns
    readonly property int cols: Config.options.overview.columns
    readonly property int rowCount: Config.options.overview.rows
    readonly property int workspaceGroup: Math.floor((effectiveActiveWorkspaceId - 1) / workspacesShown)
    property bool monitorIsFocused: (Hyprland.focusedMonitor?.name == monitor?.name)
    property var windows: HyprlandData.windowList
    property var windowByAddress: HyprlandData.windowByAddress
    property var windowAddresses: HyprlandData.addresses
    property var monitorData: HyprlandData.monitors.find(m => m.id === root.monitor?.id)
    property real previewScale: Config.options.overview.scale
    property real scale: atlas ? previewScale : Config.options.overview.scale
    readonly property color accent: Appearance.colors.colPrimary
    readonly property color ink: Appearance.m3colors.darkmode ? "#f5f1ff" : "#201e30"
    readonly property int captionHeight: workspaceImplicitWidth >= 88 ? 42 : 24
    readonly property real stride: workspaceImplicitHeight + captionHeight + workspaceSpacing
    function appName(w) {
        if (!w) return "Empty"
        const cls = w.class || w.initialClass || "Window"
        const app = DesktopEntries.byId(cls) ?? DesktopEntries.byId(cls.toLowerCase())
        if (app?.name) return app.name
        const name = cls.split(".").pop().replace(/[-_]+/g," ")
        return name.charAt(0).toUpperCase()+name.slice(1)
    }
    // Monitor metadata can arrive after the overview is mapped.
    readonly property var reserved: monitorData?.reserved ?? [0, 0, 0, 0]
    readonly property bool rotated: monitorData?.transform % 2 === 1
    readonly property real pixelScale: monitor?.scale || 1
    readonly property real workspaceImplicitWidth: Math.max(1,
        ((rotated ? monitor?.height : monitor?.width) || screen.width * pixelScale)
        - (reserved[0] ?? 0) - (reserved[2] ?? 0)) * root.scale / pixelScale
    readonly property real workspaceImplicitHeight: Math.max(1,
        ((rotated ? monitor?.width : monitor?.height) || screen.height * pixelScale)
        - (reserved[1] ?? 0) - (reserved[3] ?? 0)) * root.scale / pixelScale
    property real largeWorkspaceRadius: 19
    property real smallWorkspaceRadius: 17

    property int workspaceZ: 0
    property int windowZ: 1
    property int windowDraggingZ: 99999
    property real workspaceSpacing: 26

    property int draggingFromWorkspace: -1
    property int draggingTargetWorkspace: -1

    implicitWidth: overviewBackground.implicitWidth + Appearance.sizes.elevationMargin * 2
    implicitHeight: overviewBackground.implicitHeight + Appearance.sizes.elevationMargin * 2

    property Component windowComponent: OverviewWindow {}
    property list<OverviewWindow> windowWidgets: []
    
    function getWsRow(ws) {
        // 1-indexed workspace, 0-indexed row
        var normalRow = Math.floor((ws - 1) / root.cols) % root.rowCount;
        return (Config.options.overview.orderBottomUp ? root.rowCount - normalRow - 1 : normalRow);
    }
    function getWsColumn(ws) {
        // 1-indexed workspace, 0-indexed column
        var normalCol = (ws - 1) % root.cols;
        return (Config.options.overview.orderRightLeft ? root.cols - normalCol - 1 : normalCol);
    }
    function getWsInCell(ri, ci) {
        // 1-indexed workspace, 0-indexed row and column index
        return (Config.options.overview.orderBottomUp ? root.rowCount - ri - 1 : ri) * root.cols + (Config.options.overview.orderRightLeft ? root.cols - ci - 1 : ci) + 1
    }

    Item {
        id: overviewBackground
        anchors.fill: parent
        anchors.margins: Appearance.sizes.elevationMargin
        implicitWidth: workspaceColumnLayout.implicitWidth + 20
        implicitHeight: workspaceColumnLayout.implicitHeight + 38

        Item { // Workspaces
            id: workspaceColumnLayout

            z: root.workspaceZ
            anchors.centerIn: parent
            implicitWidth: root.cols * (root.workspaceImplicitWidth + root.workspaceSpacing) - root.workspaceSpacing
            implicitHeight: root.rowCount * root.stride - root.workspaceSpacing

            Repeater {
                model: root.rowCount
                delegate: Item {
                    id: row
                    required property int index
                    width: workspaceColumnLayout.width
                    height: root.workspaceImplicitHeight
                    y: index * root.stride

                    Repeater { // Workspace repeater
                        model: root.cols
                        Item {
                            id: workspace
                            required property int index
                            x: index * (root.workspaceImplicitWidth + root.workspaceSpacing)
                            readonly property int workspaceValue: root.workspaceGroup * root.workspacesShown + root.getWsInCell(row.index,index)
                            visible: workspaceValue <= (root.workspaceGroup + 1) * root.workspacesShown
                            readonly property bool selected: workspaceValue === root.effectiveActiveWorkspaceId
                            readonly property var apps: (root.windows ?? []).filter(w => w.workspace?.id === workspaceValue).sort((a,b) => a.focusHistoryID-b.focusHistoryID)
                            readonly property bool lit: selected || hoveredWhileDragging
                            readonly property color labelInk: lit ? Appearance.colors.colOnPrimary : root.ink
                            property bool hoveredWhileDragging: false
                            width: root.workspaceImplicitWidth
                            height: root.workspaceImplicitHeight + root.captionHeight
                            HoverHandler { id: hover }
                            StyledRectangularShadow { target: album }
                            Rectangle {
                                id: album
                                anchors.fill: parent
                                anchors.margins: hover.hovered ? -7 : -4
                                Behavior on anchors.margins { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                                radius: 21
                                border.width: workspace.lit ? 2 : 1
                                border.color: workspace.lit ? Qt.alpha(Appearance.colors.colOnPrimary, 0.55)
                                    : Qt.alpha(root.accent, hover.hovered ? 0.9 : 0.48)
                                color: workspace.lit ? root.accent : Qt.tint(Appearance.m3colors.darkmode ? "#191924" : "#faf8ff",Qt.alpha(root.accent,0.11))
                                Behavior on color { ColorAnimation { duration: 190 } }
                            }
                            ClippingRectangle {
                                width: parent.width
                                height: root.workspaceImplicitHeight
                                radius: 17
                                color: Appearance.colors.colLayer0
                                Image {
                                    anchors.fill: parent
                                    source: Config.options.background.wallpaperPath
                                    sourceSize.width: root.atlas ? 480 : Math.ceil(workspace.width*1.25)
                                    asynchronous: true
                                    fillMode: Image.PreserveAspectCrop
                                    scale: hover.hovered ? 1.12 : 1
                                    Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    color: workspace.apps.length ? "#30151522" : "#59151522"
                                }
                                Rectangle {
                                    visible: !workspace.apps.length
                                    anchors.centerIn: parent
                                    width: Math.min(43,parent.height*0.5)
                                    height: width
                                    radius: width/2
                                    color: "#55ffffff"
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "add"; iconSize: parent.width*0.63; color: "white"
                                    }
                                }
                            }
                            RowLayout {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 7; rightMargin: 8 }
                                height: root.captionHeight-3
                                spacing: 10
                                StyledText {
                                    text: String(workspace.workspaceValue).padStart(2,"0")
                                    font.pixelSize: root.captionHeight > 30 ? 21 : 12
                                    font.weight: Font.Bold
                                    color: workspace.labelInk
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    visible: workspace.width >= 100
                                    text: root.appName(workspace.apps[0])
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    font.pixelSize: 14
                                    color: Qt.alpha(workspace.labelInk,0.9)
                                }
                                StyledText {
                                    visible: workspace.width > 145 && workspace.apps.length > 1
                                    text: "+"+(workspace.apps.length-1)
                                    color: workspace.labelInk
                                    font.pixelSize: 12
                                }
                                MaterialSymbol {
                                    visible: workspace.width > 125
                                    text: workspace.selected ? "radio_button_checked" : "north_east"
                                    iconSize: 17
                                    color: Qt.alpha(workspace.labelInk,workspace.selected || hover.hovered ? 1 : 0.45)
                                }
                            }
                            MouseArea {
                                id: workspaceArea
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton
                                onPressed: {
                                    if (root.draggingTargetWorkspace === -1) {
                                        GlobalStates.overviewOpen = false
                                        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${workspace.workspaceValue} })`)
                                    }
                                }
                            }

                            DropArea {
                                anchors.fill: parent
                                onEntered: {
                                    root.draggingTargetWorkspace = workspace.workspaceValue
                                    if (root.draggingFromWorkspace == root.draggingTargetWorkspace) return;
                                    hoveredWhileDragging = true
                                }
                                onExited: {
                                    hoveredWhileDragging = false
                                    if (root.draggingTargetWorkspace == workspace.workspaceValue) root.draggingTargetWorkspace = -1
                                }
                            }

                        }
                    }
                }
            }
        }

        Item { // Windows & focused workspace indicator
            id: windowSpace
            anchors.centerIn: parent
            implicitWidth: workspaceColumnLayout.implicitWidth
            implicitHeight: workspaceColumnLayout.implicitHeight

            Repeater { // Window repeater
                model: ScriptModel {
                    values: {
                        // console.log(JSON.stringify(ToplevelManager.toplevels.values.map(t => t), null, 2))
                        return ToplevelManager.toplevels.values.filter((toplevel) => {
                            const address = `0x${toplevel.HyprlandToplevel?.address}`
                            var win = windowByAddress[address]
                            const inWorkspaceGroup = (root.workspaceGroup * root.workspacesShown < win?.workspace?.id && win?.workspace?.id <= (root.workspaceGroup + 1) * root.workspacesShown)
                            return inWorkspaceGroup;
                        })
                    }
                }
                delegate: OverviewWindow {
                    id: window
                    required property var modelData
                    property int monitorId: windowData?.monitor
                    property var monitor: HyprlandData.monitors.find(m => m.id == monitorId)
                    property var address: `0x${modelData.HyprlandToplevel.address}`
                    toplevel: modelData
                    monitorData: this.monitor
                    iconToWindowRatio: centerIcons ? 0.23 : 0.15
                    scale: root.scale
                    widgetMonitor: HyprlandData.monitors.find(m => m.id == root.monitor.id)
                    windowData: windowByAddress[address]
                    workspaceWidth: root.workspaceImplicitWidth
                    workspaceHeight: root.workspaceImplicitHeight

                    property bool atInitPosition: (initX == x && initY == y)
                    property real dragStartX: 0
                    property real dragStartY: 0

                    // Offset on the canvas
                    property int workspaceColIndex: getWsColumn(windowData?.workspace.id)
                    property int workspaceRowIndex: getWsRow(windowData?.workspace.id)
                    xOffset: (root.workspaceImplicitWidth + workspaceSpacing) * workspaceColIndex
                    yOffset: root.stride * workspaceRowIndex
                    property real xWithinWorkspaceWidget: Math.max((windowData?.at[0] - (monitor?.x ?? 0) - monitorData?.reserved[0]) * root.scale, 0)
                    property real yWithinWorkspaceWidget: Math.max((windowData?.at[1] - (monitor?.y ?? 0) - monitorData?.reserved[1]) * root.scale, 0)

                    // Radius
                    property real minRadius: Appearance.rounding.small
                    property bool workspaceAtLeft: workspaceColIndex === 0
                    property bool workspaceAtRight: workspaceColIndex === root.cols - 1
                    property bool workspaceAtTop: workspaceRowIndex === 0
                    property bool workspaceAtBottom: workspaceRowIndex === root.rowCount - 1
                    property bool workspaceAtTopLeft: (workspaceAtLeft && workspaceAtTop) 
                    property bool workspaceAtTopRight: (workspaceAtRight && workspaceAtTop) 
                    property bool workspaceAtBottomLeft: (workspaceAtLeft && workspaceAtBottom) 
                    property bool workspaceAtBottomRight: (workspaceAtRight && workspaceAtBottom) 
                    property real distanceFromLeftEdge: xWithinWorkspaceWidget
                    property real distanceFromRightEdge: root.workspaceImplicitWidth - (xWithinWorkspaceWidget + targetWindowWidth)
                    property real distanceFromTopEdge: yWithinWorkspaceWidget
                    property real distanceFromBottomEdge: root.workspaceImplicitHeight - (yWithinWorkspaceWidget + targetWindowHeight)
                    property real distanceFromTopLeftCorner: Math.max(distanceFromLeftEdge, distanceFromTopEdge)
                    property real distanceFromTopRightCorner: Math.max(distanceFromRightEdge, distanceFromTopEdge)
                    property real distanceFromBottomLeftCorner: Math.max(distanceFromLeftEdge, distanceFromBottomEdge)
                    property real distanceFromBottomRightCorner: Math.max(distanceFromRightEdge, distanceFromBottomEdge)
                    topLeftRadius: Math.max((workspaceAtTopLeft ? root.largeWorkspaceRadius : root.smallWorkspaceRadius) - distanceFromTopLeftCorner, minRadius)
                    topRightRadius: Math.max((workspaceAtTopRight ? root.largeWorkspaceRadius : root.smallWorkspaceRadius) - distanceFromTopRightCorner, minRadius)
                    bottomLeftRadius: Math.max((workspaceAtBottomLeft ? root.largeWorkspaceRadius : root.smallWorkspaceRadius) - distanceFromBottomLeftCorner, minRadius)
                    bottomRightRadius: Math.max((workspaceAtBottomRight ? root.largeWorkspaceRadius : root.smallWorkspaceRadius) - distanceFromBottomRightCorner, minRadius)

                    Timer {
                        id: updateWindowPosition
                        interval: Config.options.hacks.arbitraryRaceConditionDelay
                        repeat: false
                        running: false
                        onTriggered: {
                            window.x = Math.round(xWithinWorkspaceWidget + xOffset)
                            window.y = Math.round(yWithinWorkspaceWidget + yOffset)
                        }
                    }

                    z: Drag.active ? root.windowDraggingZ : (root.windowZ + windowData?.floating + windowData?.fullscreen * 2)
                    Drag.hotSpot.x: width / 2
                    Drag.hotSpot.y: height / 2
                    MouseArea {
                        id: dragArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: hovered = true // For hover color change
                        onExited: hovered = false // For hover color change
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | (root.atlas ? Qt.RightButton : 0)
                        drag.target: parent
                        onPressed: (mouse) => {
                            root.draggingFromWorkspace = windowData?.workspace.id
                            window.pressed = true
                            window.dragging = true
                            // Stop any lingering Behavior animation from previous release
                            window.x = window.x
                            window.y = window.y
                            window.dragStartX = window.x
                            window.dragStartY = window.y
                            window.Drag.active = true
                            window.Drag.source = window
                            window.Drag.hotSpot.x = mouse.x
                            window.Drag.hotSpot.y = mouse.y
                        }
                        onReleased: {
                            const targetWorkspace = root.draggingTargetWorkspace
                            window.pressed = false
                            window.dragging = false
                            window.Drag.active = false
                            root.draggingFromWorkspace = -1
                            if (targetWorkspace !== -1 && targetWorkspace !== windowData?.workspace.id) {
                                if (!window.windowData.floating) {
                                    Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${targetWorkspace}, follow = false, window = "address:${window.windowData?.address}" })`)
                                    // Animate non-float: predict final size (will fill workspace if alone)
                                    const targetColIndex = getWsColumn(targetWorkspace)
                                    const targetRowIndex = getWsRow(targetWorkspace)
                                    const targetXOffset = (root.workspaceImplicitWidth + workspaceSpacing) * targetColIndex
                                    const targetYOffset = root.stride * targetRowIndex
                                    // Check if target workspace will have other windows
                                    var otherWinCount = 0
                                    var toplevels = ToplevelManager.toplevels.values
                                    for (var i = 0; i < toplevels.length; i++) {
                                        var t = toplevels[i]
                                        var h = t.HyprlandToplevel
                                        if (!h) continue
                                        var addr = `0x${h.address}`
                                        if (addr === window.windowData?.address) continue
                                        var w = windowByAddress[addr]
                                        if (w && !w.floating && w.workspace?.id === targetWorkspace) otherWinCount++
                                    }
                                    // If alone, use workspace size for centering; otherwise use current window size
                                    var finalW = otherWinCount === 0 ? root.workspaceImplicitWidth : window.width
                                    var finalH = otherWinCount === 0 ? root.workspaceImplicitHeight : window.height
                                    window.x = targetXOffset + (root.workspaceImplicitWidth - finalW) / 2
                                    window.y = targetYOffset + (root.workspaceImplicitHeight - finalH) / 2
                                } else {
                                    // Float: keep consistent screen position across workspaces
                                    Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${targetWorkspace}, follow = false, window = "address:${window.windowData?.address}" })`)
                                    // Use captured dragStart position (most accurate) instead of initX (may be stale)
                                    const percentageX = (window.dragStartX - xOffset) / root.workspaceImplicitWidth
                                    const percentageY = (window.dragStartY - yOffset) / root.workspaceImplicitHeight
                                    const targetColIndex = getWsColumn(targetWorkspace)
                                    const targetRowIndex = getWsRow(targetWorkspace)
                                    const targetXOffset = (root.workspaceImplicitWidth + workspaceSpacing) * targetColIndex
                                    const targetYOffset = root.stride * targetRowIndex
                                    window.x = targetXOffset + percentageX * root.workspaceImplicitWidth
                                    window.y = targetYOffset + percentageY * root.workspaceImplicitHeight
                                }
                            }
                            else {
                                if (!window.windowData.floating) {
                                    updateWindowPosition.restart()
                                    return
                                }
                                const percentageX = (window.x - xOffset) / root.workspaceImplicitWidth
                                const percentageY = (window.y - yOffset) / root.workspaceImplicitHeight
                                Hyprland.dispatch(`hl.dsp.window.move({ x = "${percentageX * root.screen.width}", y = "${percentageY * root.screen.height}", window = "address:${window.windowData?.address}" })`)
                            }
                        }
                        onClicked: (event) => {
                            if (!windowData) return;

                            if (event.button === Qt.LeftButton) {
                                GlobalStates.overviewOpen = false
                                Hyprland.dispatch(`hl.dsp.focus({ window = "address:${windowData.address}" })`)
                                event.accepted = true
                            } else if (root.atlas && event.button === Qt.RightButton) {
                                Hyprland.dispatch(`hl.dsp.window.move({ workspace = "special:special", follow = false, window = "address:${windowData.address}" })`)
                                event.accepted = true
                            } else if (event.button === Qt.MiddleButton) {
                                Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${windowData.address}" })`)
                                event.accepted = true
                            }
                        }

                        StyledToolTip {
                            extraVisibleCondition: false
                            alternativeVisibleCondition: dragArea.containsMouse && !window.Drag.active
                            text: `${windowData?.title}\n[${windowData?.class}] ${windowData?.xwayland ? "[XWayland] " : ""}`
                        }
                    }
                }
            }

        }
    }
}
