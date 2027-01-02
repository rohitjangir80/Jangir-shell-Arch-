pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: atlas
    required property var screen
    property real areaWidth: screen.width
    property real areaHeight: screen.height
    property real progress: 1
    readonly property var prefs: Config.options.overview
    readonly property int draggingFromWorkspace: grid.draggingFromWorkspace
    readonly property bool locked: prefs.atlasLocked
    readonly property bool adjusting: moving || resizing
    readonly property color accent: Appearance.colors.colPrimary
    readonly property real margin: 16
    readonly property real maxScale: Math.max(0.02, Math.min(0.26,
        (areaWidth - 132 - grid.workspaceSpacing * grid.cols) / (screen.width * (grid.cols + 1)),
        (areaHeight - 154 - grid.rowCount * 68) / (screen.height * grid.rowCount)))
    readonly property real minScale: Math.min(maxScale, Math.max(0.06, 128/screen.width))
    readonly property real sizeFactor: clamp(resizing ? draftScale : prefs.scale,minScale,maxScale)
    readonly property real spaceX: Math.max(0,areaWidth - width - margin*2)
    readonly property real spaceY: Math.max(0,areaHeight - height - margin*2)
    readonly property real frameX: Math.round(margin + clamp(adjusting ? draftX : prefs.atlasX*spaceX,0,spaceX))
    readonly property real frameY: Math.round(margin + clamp(adjusting ? draftY : prefs.atlasY*spaceY,0,spaceY))
    property bool moving: false
    property bool resizing: false
    property real draftX
    property real draftY
    property real draftScale
    property point origin
    property point initial
    property real initialScale
    function clamp(v,lo,hi) { return Math.max(lo,Math.min(hi,v)) }
    function begin(point,resize) {
        if (locked) return
        origin = point
        initial = Qt.point(frameX-margin,frameY-margin)
        draftX = initial.x
        draftY = initial.y
        initialScale = sizeFactor
        draftScale = sizeFactor
        if (resize) resizing = true
        else moving = true
    }
    function updateDrag(point) {
        const dx = point.x-origin.x, dy = point.y-origin.y
        if (moving) {
            draftX = initial.x + dx
            draftY = initial.y + dy
        } else if (resizing) {
            const sx = dx / (screen.width * (grid.cols+1))
            const sy = dy / (screen.height * grid.rowCount)
            draftScale = initialScale + (Math.abs(dx) >= Math.abs(dy) ? sx : sy)
        }
    }
    function finish(commit) {
        if (commit && adjusting && !locked) {
            if (resizing) prefs.scale = Math.round(sizeFactor*1000)/1000
            prefs.atlasX = spaceX > 0 ? clamp(draftX/spaceX,0,1) : 0.5
            prefs.atlasY = spaceY > 0 ? clamp(draftY/spaceY,0,1) : 0.5
        }
        moving = false
        resizing = false
    }
    readonly property var specials: {
        const names = ["special:special"]
        for (const w of HyprlandData.windowList) {
            const name = w.workspace?.name ?? ""
            if (/^special:[a-zA-Z0-9_.-]+$/.test(name) && !names.includes(name)) names.push(name)
        }
        return names
    }
    implicitWidth: Math.ceil(grid.implicitWidth + tray.width + grid.workspaceSpacing)
    implicitHeight: grid.implicitHeight

    // Keep the transparent margin draggable without covering any previews.
    AtlasGrip {
        frame: atlas
        width: parent.width
        height: 12 + Appearance.sizes.elevationMargin
    }
    OverviewWidget {
        id: grid
        screen: atlas.screen
        previewScale: atlas.sizeFactor
    }
    ListView {
        id: tray
        anchors.right: parent.right
        anchors.rightMargin: 10 + Appearance.sizes.elevationMargin
        y: grid.y + 19 + Appearance.sizes.elevationMargin
        width: grid.workspaceImplicitWidth
        height: grid.rowCount * grid.stride - grid.workspaceSpacing
        spacing: grid.workspaceSpacing
        model: atlas.specials
        clip: contentHeight > height + 1
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: special
            required property string modelData
            readonly property var clients: HyprlandData.windowList.filter(w => w.workspace?.name === modelData)
            width: tray.width
            height: grid.workspaceImplicitHeight + grid.captionHeight
            StyledRectangularShadow { target: album }
            Rectangle {
                id: album
                anchors.fill: parent
                anchors.margins: over.hovered ? -7 : -4
                Behavior on anchors.margins { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                radius: 21
                border.width: 1
                border.color: Qt.alpha(atlas.accent, over.hovered ? 0.9 : 0.48)
                color: Qt.tint(Appearance.m3colors.darkmode ? "#191924" : "#faf8ff", Qt.alpha(atlas.accent,0.11))
            }
            Rectangle {
                width: parent.width; height: grid.workspaceImplicitHeight
                radius: 17; color: Appearance.colors.colLayer0
                MaterialSymbol {
                    anchors.centerIn: parent; visible: !capture.hasContent
                    text: "layers"; color: atlas.accent; iconSize: Math.min(36,parent.height*0.5)
                }
                SmoothScreencopyView {
                    id: capture
                    anchors.fill: parent; anchors.margins: 5
                    captureSource: ToplevelManager.toplevels.values.find(t => ("0x" + t.HyprlandToplevel?.address) === special.clients[0]?.address) ?? null
                    live: true
                }
            }
            RowLayout {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 7; rightMargin: 8 }
                height: grid.captionHeight-3
                spacing: 10
                MaterialSymbol { text: "layers"; iconSize: 20; color: grid.ink }
                StyledText {
                    Layout.fillWidth: true
                    text: special.modelData === "special:special" ? "Scratchpad" : special.modelData.slice(8)
                    elide: Text.ElideRight; color: grid.ink; font.pixelSize: 14
                }
                StyledText { text: special.clients.length; color: grid.ink; font.pixelSize: 12 }
            }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                onTapped: {
                    Hyprland.dispatch('hl.dsp.workspace.toggle_special("' + special.modelData.slice(8) + '")')
                    GlobalStates.overviewOpen = false
                }
            }
        }
    }
    AtlasGrip {
        frame: atlas; resize: true; visible: !atlas.locked
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 4
        width: 20; height: 20
    }
}
