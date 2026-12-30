pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.services

Rectangle {
    id: button
    required property string widgetKey
    required property string widgetName
    readonly property var prefs: Config.options.background.widgets[widgetKey]
    readonly property bool fullWidth: widgetKey === "visualizer"
    readonly property string mode: prefs?.placementStrategy ?? "free"
    readonly property int slot: fullWidth ? (mode === "anchor1" ? 1 : mode === "anchor4" ? 4 : 7)
        : mode.startsWith("anchor") ? Number(mode.slice(6)) : -1
    readonly property var names: ["Top left","Top center","Top right","Middle left","Center","Middle right","Bottom left","Bottom center","Bottom right"]
    property color accent: Appearance.colors.colPrimary
    implicitWidth: 34
    implicitHeight: 34
    radius: 10
    color: Qt.alpha(accent, hover.hovered || popup.opened ? 0.23 : 0.09)
    MaterialSymbol {
        anchors.centerIn: parent
        text: "grid_view"; iconSize: 19; color: button.accent
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: popup.open() }
    ToolTip.visible: hover.hovered && !popup.opened
    ToolTip.text: "Placement · " + (slot >= 0 ? names[slot] : mode === "free" ? "Custom" : mode)
    Popup {
        id: popup
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        focus: true
        width: 340
        padding: 18
        background: Rectangle {
            radius: 22
            color: Qt.alpha(Appearance.colors.colLayer1,1)
            border.color: Qt.alpha(button.accent,0.38)
        }
        contentItem: ColumnLayout {
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: button.widgetName+" placement"; font.pixelSize: 18; font.weight: Font.DemiBold
                    elide: Text.ElideRight; Layout.fillWidth: true; color: Appearance.colors.colOnLayer1
                }
                MaterialSymbol {
                    text: "close"; color: Appearance.colors.colOnLayer1; iconSize: 22
                    TapHandler { onTapped: popup.close() }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: button.fullWidth ? 1 : 3
                rowSpacing: 5; columnSpacing: 5
                Repeater {
                    model: button.fullWidth ? [1,4,7] : [0,1,2,3,4,5,6,7,8]
                    delegate: Rectangle {
                        id: position
                        required property int modelData
                        readonly property bool chosen: button.slot === modelData
                        Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 44
                        radius: 11
                        color: chosen ? button.accent : Qt.alpha(button.accent,over.hovered ? 0.2 : 0.08)
                        Text {
                            anchors.centerIn: parent
                            text: button.fullWidth ? ["Top","Center","Bottom"][Math.floor(position.modelData/3)] : button.names[position.modelData]
                            font.pixelSize: 12
                            color: position.chosen ? (button.accent.hslLightness > 0.58 ? "#121220" : "white") : Appearance.colors.colOnLayer1
                        }
                        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: button.prefs.placementStrategy = "anchor"+position.modelData }
                    }
                }
            }
            Rectangle {
                visible: !button.fullWidth
                Layout.fillWidth: true; implicitHeight: 35; radius: 10
                color: Qt.alpha(button.accent,button.mode === "free" ? 0.25 : 0.07)
                Text { anchors.centerIn: parent; text: "Custom position"; color: Appearance.colors.colOnLayer1 }
                TapHandler { onTapped: button.prefs.placementStrategy = "free" }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            RowLayout {
                visible: !button.fullWidth
                Layout.fillWidth: true
                Repeater {
                    model: ["x","y"]
                    delegate: RowLayout {
                        id: axis
                        required property string modelData
                        Layout.fillWidth: true
                        Text { text: axis.modelData.toUpperCase(); color: Appearance.colors.colOnLayer1 }
                        SpinBox {
                            Layout.preferredWidth: 122
                            editable: true
                            from: 0; to: axis.modelData === "x" ? Screen.width : Screen.height
                            value: Math.round(button.prefs?.[axis.modelData] ?? 0)
                            onValueModified: {
                                button.prefs[axis.modelData] = value
                                button.prefs.placementStrategy = "free"
                            }
                        }
                    }
                }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: 12
                color: Appearance.colors.colSubtext
                text: button.fullWidth ? "The visualizer spans the screen width." :
                    "Changes apply immediately. Custom restores the saved X and Y position."
            }
        }
    }
}
