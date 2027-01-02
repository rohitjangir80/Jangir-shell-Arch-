import QtQuick
import qs.modules.island as Island

Rectangle {
    id: badge
    required property string symbol
    required property color accent
    required property color ink
    required property bool selected
    implicitWidth: Island.Theme.dialogCards ? 38 : 22
    implicitHeight: implicitWidth
    radius: width / 2
    color: !Island.Theme.dialogCards ? "transparent" : selected ? accent : Qt.alpha(accent, 0.12)
    MaterialSymbol {
        anchors.centerIn: parent
        iconSize: Island.Theme.dialogCards ? 21 : 18
        text: badge.symbol
        color: badge.selected && Island.Theme.dialogCards ? Island.Theme.panelInk : badge.ink
    }
}
