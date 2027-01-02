import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.island as Island

RowLayout {
    id: heading
    required property string icon
    required property string text
    required property color accent
    property int itemCount: -1
    Layout.fillWidth: true
    spacing: 12
    Rectangle {
        implicitWidth: Island.Theme.dialogCompact ? 30 : 40
        implicitHeight: implicitWidth
        radius: Island.Theme.dialogCards ? 20 : 8
        color: heading.accent
        MaterialSymbol {
            anchors.centerIn: parent
            iconSize: 22
            fill: 1
            color: Island.Theme.panelInk
            text: heading.icon
        }
    }
    StyledText {
        Layout.fillWidth: true
        font.pixelSize: Island.Theme.dialogCompact ? 17 : 20
        font.weight: Font.DemiBold
        color: Appearance.colors.colOnSurface
        text: heading.text
        elide: Text.ElideRight
    }
    Rectangle {
        visible: heading.itemCount >= 0
        implicitWidth: countLabel.implicitWidth + 20
        implicitHeight: 26
        radius: Island.Theme.dialogCards ? 13 : 6
        color: Qt.alpha(heading.accent, 0.14)
        StyledText {
            id: countLabel
            anchors.centerIn: parent
            text: heading.itemCount
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }
}
