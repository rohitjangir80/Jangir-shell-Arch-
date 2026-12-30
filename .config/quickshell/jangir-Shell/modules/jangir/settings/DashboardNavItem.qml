import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.modules.common.widgets

Rectangle {
    required property var theme
    id: nav
    required property string label
    required property string symbol
    required property int page
    property string group: ""
    readonly property bool chosen: page === theme.currentPage && (page !== theme.settingsPage || group === GlobalStates.dashboardGroup)
    Layout.fillWidth: true
    implicitHeight: Math.min(46, Math.max(37, theme.height/16))
    Layout.preferredWidth: theme.rail ? -1 : theme.compact ? (chosen ? 160 : 48) : 58 + caption.implicitWidth
    Layout.maximumHeight: theme.rail ? 46 : 42
    radius: Math.min(21,theme.skin.radius)
    ToolTip.visible: hover.hovered && (!caption.visible || caption.truncated)
    ToolTip.text: label
    color: chosen ? theme.accent : hover.hovered ? Qt.alpha(theme.ink,0.08) : "transparent"
    Behavior on color { ColorAnimation { duration: 145 } }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: theme.navigate(nav.page, nav.group) }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: theme.rail ? 13 : 6; anchors.rightMargin: theme.rail ? 10 : 6
        spacing: theme.rail ? 11 : 5
        MaterialSymbol {
            Layout.fillWidth: !caption.visible
            horizontalAlignment: Text.AlignHCenter
            text: nav.symbol; iconSize: 21; fill: nav.chosen ? 1 : 0
            color: nav.chosen ? theme.onAccent : theme.muted
        }
        Text {
            id: caption
            visible: !theme.compact || nav.chosen
            font.pixelSize: theme.rail ? 14 : 13; elide: Text.ElideRight
            Layout.fillWidth: true
            text: nav.label
            font.weight: nav.chosen ? Font.DemiBold : Font.Medium
            color: nav.chosen ? theme.onAccent : theme.ink
        }
    }
}
