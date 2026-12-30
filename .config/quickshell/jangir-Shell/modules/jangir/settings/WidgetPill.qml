import QtQuick
import qs.modules.common.widgets
Rectangle {
        required property var paletteSource
        id: chip
        required property string label
        property string symbol
        property bool selected: false
        signal clicked()
        implicitWidth: contents.implicitWidth+18
        implicitHeight: 32
        radius: 12
        color: Qt.alpha(chip.paletteSource.accent, selected ? 0.22 : hover.hovered ? 0.15 : 0.06)
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: chip.clicked() }
        Row {
            id: contents
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                visible: !!chip.symbol; text: chip.symbol; iconSize: 17
                color: chip.selected ? chip.paletteSource.accent : chip.paletteSource.ink; fill: chip.selected ? 1 : 0
            }
            Text { text: chip.label; color: chip.paletteSource.ink; font.pixelSize: 12 }
        }
    }
