import QtQuick
import QtQuick.Layouts
import qs.modules.island as Island

RowLayout {
    id: meter
    required property real level
    required property color accent
    visible: Island.Theme.dialogStyle === "signal" && level >= 0
    Layout.fillWidth: true
    Layout.topMargin: 7
    spacing: 3
    Repeater {
        model: meter.visible ? 20 : 0
        Rectangle {
            required property int index
            Layout.fillWidth: true
            implicitWidth: 1
            implicitHeight: 3
            radius: 1
            color: index < meter.level * 20 ? meter.accent : Qt.alpha(meter.accent, 0.15)
        }
    }
}
