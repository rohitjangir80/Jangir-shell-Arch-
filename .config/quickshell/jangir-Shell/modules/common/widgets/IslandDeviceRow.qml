import QtQuick
import qs.modules.common
import qs.modules.island as Island

DialogListItem {
    id: row
    property int tone: 0
    readonly property color accent: Island.Theme.controlAccent(tone)
    readonly property color statusInk: Appearance.m3colors.darkmode ? accent : Qt.darker(accent, 2.1)
    readonly property bool cards: Island.Theme.dialogCards
    readonly property bool compact: Island.Theme.dialogCompact
    horizontalPadding: compact ? 10 : 14
    verticalPadding: cards ? 11 : compact ? 8 : 12
    buttonRadius: cards ? 19 : compact ? 8 : 5
    colBackground: Qt.alpha(active ? accent : Island.Theme.foreground, active ? 0.16 : compact ? 0 : 0.055)
    colBackgroundHover: Qt.alpha(accent, active ? 0.26 : 0.14)
    colRipple: Qt.alpha(accent, 0.32)
    Rectangle {
        visible: compact
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Qt.alpha(Island.Theme.foreground, 0.14)
    }
    border: active && !compact
    colBorder: active ? Qt.alpha(accent, 0.48) : "transparent"
}
