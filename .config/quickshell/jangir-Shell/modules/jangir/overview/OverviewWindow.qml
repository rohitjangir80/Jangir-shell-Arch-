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
import Quickshell.Wayland

Item { // Window
    id: root
    property var toplevel
    property var windowAddresses: HyprlandData.addresses
    property var windowByAddress: HyprlandData.windowByAddress
    property var windowData
    property var monitorData
    property var scale
    property bool restrictToWorkspace: true
    property real widthRatio: {
        const widgetWidth = widgetMonitor.transform & 1 ? widgetMonitor.height : widgetMonitor.width;
        const monitorWidth = monitorData.transform & 1 ? monitorData.height : monitorData.width;
        return (widgetWidth * monitorData.scale) / (monitorWidth * widgetMonitor.scale);
    }
    property real heightRatio: {
        const widgetHeight = widgetMonitor.transform & 1 ? widgetMonitor.width : widgetMonitor.height;
        const monitorHeight = monitorData.transform & 1 ? monitorData.width : monitorData.height;
        return (widgetHeight * monitorData.scale) / (monitorHeight * widgetMonitor.scale);
    }
    property real initX: {
        if (singleTiled) return xOffset;
        return (windowData?.at[0] - (monitorData?.x ?? 0) - monitorData?.reserved[0]) * widthRatio * root.scale + xOffset;
    }

    property real initY: {
        if (singleTiled) return yOffset;
        return Math.max((windowData?.at[1] - (monitorData?.y ?? 0) - monitorData?.reserved[1]) * heightRatio * root.scale, 0) + yOffset;
    }
    property real xOffset: 0
    property real yOffset: 0
    property var widgetMonitor
    property int widgetMonitorId: widgetMonitor.id
    property real workspaceWidth: 0
    property real workspaceHeight: 0

    property real tiledCount: {
        if (!windowData || windowData.floating || windowData.fullscreen) return 0;
        const wsId = windowData.workspace?.id;
        if (!wsId) return 0;
        let count = 0;
        for (const addr of root.windowAddresses) {
            const w = root.windowByAddress[addr];
            if (w && w.workspace?.id === wsId && !w.floating && !w.fullscreen) count++;
        }
        return count;
    }
    property bool singleTiled: tiledCount === 1

    property var targetWindowWidth: {
        if (singleTiled && root.workspaceWidth > 0) {
            return root.workspaceWidth;
        }
        return windowData?.size[0] * scale * widthRatio;
    }
    property var targetWindowHeight: {
        if (singleTiled && root.workspaceHeight > 0) {
            return root.workspaceHeight;
        }
        return windowData?.size[1] * scale * heightRatio;
    }
    property bool hovered: false
    property bool pressed: false
    property bool dragging: false

    property bool centerIcons: Config.options.overview.centerIcons
    property real iconGapRatio: 0.06
    property real iconToWindowRatio: centerIcons ? 0.35 : 0.15
    property real xwaylandIndicatorToIconRatio: 0.35
    property real iconToWindowRatioCompact: 0.6
    property string iconPath: SystemAppearance.iconPath(AppSearch.guessIcon(windowData?.class), "image-missing")
    property bool compactMode: Appearance.font.pixelSize.smaller * 4 > targetWindowHeight || Appearance.font.pixelSize.smaller * 4 > targetWindowWidth

    property bool indicateXWayland: windowData?.xwayland ?? false

    x: initX
    y: initY
    width: targetWindowWidth
    height: targetWindowHeight
    opacity: 1

    property real topLeftRadius
    property real topRightRadius
    property real bottomLeftRadius
    property real bottomRightRadius

    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: root.width
            height: root.height
            topLeftRadius: root.topLeftRadius
            topRightRadius: root.topRightRadius
            bottomRightRadius: root.bottomRightRadius
            bottomLeftRadius: root.bottomLeftRadius
        }
    }

    Behavior on x {
        enabled: !root.Drag.active && !root.dragging
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }
    Behavior on y {
        enabled: !root.Drag.active && !root.dragging
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }
    Behavior on width {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }
    Behavior on height {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }

    Item {
        id: windowPreview
        anchors.fill: parent

        // A hidden workspace can stop supplying frames after a tile resize.
        // Retain a small GPU texture for this window until the overview closes.
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Appearance.colors.colLayer0, 1)
        }
        ShaderEffectSource {
            id: lastFrame
            anchors.fill: parent
            sourceItem: capture
            live: false
            smooth: true
            textureSize: Qt.size(backup.frameWidth, backup.frameHeight)
            visible: backup.saved
        }
        SmoothScreencopyView {
            id: capture
            anchors.fill: parent
            captureSource: reconnect.running ? null : root.toplevel
            live: true
            onHasContentChanged: if (hasContent && !backup.saved) backup.restart()
        }
        // Hyprland can end the stream while retiling an inactive workspace.
        // Restart once after geometry settles, keeping the backup during the gap.
        Timer {
            id: reconnect
            interval: 40
        }
        Timer {
            id: settle
            interval: 320
            onTriggered: if (GlobalStates.overviewOpen && root.toplevel) reconnect.restart()
        }
        Connections {
            target: root
            function onToplevelChanged() {
                backup.saved = false
                backup.restart()
            }
            function onTargetWindowWidthChanged() { if (backup.saved) settle.restart() }
            function onTargetWindowHeightChanged() { if (backup.saved) settle.restart() }
        }
        property int workspaceId: root.windowData?.workspace?.id ?? -1
        onWorkspaceIdChanged: if (backup.saved) settle.restart()
        Timer {
            id: backup
            property bool saved: false
            property int frameWidth: 1
            property int frameHeight: 1
            interval: 120
            running: true
            onTriggered: {
                if (saved || !capture.hasContent || capture.width < 1 || capture.height < 1) return
                frameWidth = Math.max(1, Math.round(capture.width))
                frameHeight = Math.max(1, Math.round(capture.height))
                saved = true
                lastFrame.scheduleUpdate()
            }
        }

        // Color overlay for interactions
        Rectangle {
            anchors.fill: parent
            topLeftRadius: root.topLeftRadius
            topRightRadius: root.topRightRadius
            bottomRightRadius: root.bottomRightRadius
            bottomLeftRadius: root.bottomLeftRadius
            color: pressed ? ColorUtils.transparentize(Appearance.colors.colLayer2Active, 0.5) : 
                hovered ? ColorUtils.transparentize(Appearance.colors.colLayer2Hover, 0.7) : 
                ColorUtils.transparentize(Appearance.colors.colLayer2)
            border.color : ColorUtils.transparentize(Appearance.m3colors.m3outline, 0.88)
            border.width : 1
        }

        Image {
            id: windowIcon
            property real baseSize: Math.min(root.targetWindowWidth, root.targetWindowHeight)
            anchors {
                top: root.centerIcons ? undefined : parent.top
                left: root.centerIcons ? undefined : parent.left
                centerIn: root.centerIcons ? parent : undefined
                margins: baseSize * root.iconGapRatio
            }
            property var iconSize: {
                // console.log("-=-=-", root.toplevel.title, "-=-=-")
                // console.log("Target window size:", targetWindowWidth, targetWindowHeight)
                // console.log("Icon ratio:", root.compactMode ? root.iconToWindowRatioCompact : root.iconToWindowRatio)
                // console.log("Scale:", root.monitorData.scale)
                // console.log("Final:", Math.min(targetWindowWidth, targetWindowHeight) * (root.compactMode ? root.iconToWindowRatioCompact : root.iconToWindowRatio) / root.monitorData.scale)
                return baseSize * (root.compactMode ? root.iconToWindowRatioCompact : root.iconToWindowRatio);
            }
            // mipmap: true
            Layout.alignment: Qt.AlignHCenter
            source: root.iconPath
            width: iconSize
            height: iconSize
            sourceSize: Qt.size(iconSize, iconSize)

            Behavior on width {
                animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
            }
            Behavior on height {
                animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
            }
        }
    }
}