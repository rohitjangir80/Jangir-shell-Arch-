import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: tool
    required property string glyph
    required property string hint
    property bool active: false
    signal invoked()
    width: 32; height: 32; radius: 16
    color: active ? Appearance.colors.colPrimary : hover.hovered ? Qt.alpha(Appearance.colors.colPrimary,0.17) : "transparent"
    opacity: enabled ? 1 : 0.35
    Behavior on color { ColorAnimation { duration: 135 } }
    MaterialSymbol { anchors.centerIn: parent; text: tool.glyph; iconSize: 18; color: tool.active ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer0 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: tool.invoked() }
    StyledToolTip { extraVisibleCondition: hover.hovered; text: tool.hint }
    Accessible.name: hint
}
