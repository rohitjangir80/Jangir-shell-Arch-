import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardCard {
    id: root

    property string controlKey: ""
    property string title: ""
    property string icon: "format_paint"
    property var tileShape: MaterialShape.Shape.Flower
    property var override: null

    readonly property var control: override ?? SettingsQuickControls.controls[controlKey] ?? null
    readonly property var currentValue: control ? control.get() : null

    readonly property bool clockPicker: controlKey === "desktop:Vesper color" || controlKey === "interface:Lock clock color"
    ColorDialog {
        id: picker
        title: root.title
        onAccepted: root.control.set(selectedColor.toString())
    }
    tint: Appearance.colors.colLayer1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            MaterialShapeWrappedMaterialSymbol {
                shape: root.tileShape
                text: root.icon
                iconSize: 24
                fill: 1
                padding: 10
                color: Appearance.colors.colTertiary
                colSymbol: Appearance.colors.colOnTertiary
            }

            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Appearance.font.pixelSize.larger
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer1
                elide: Text.ElideRight
            }
            RippleButton {
                id: colorButton
                visible: root.clockPicker
                implicitWidth: 36; implicitHeight: 36; buttonRadius: 18
                colBackground: root.clockPicker ? (root.currentValue || "#fffaf7") : "transparent"
                contentItem: MaterialSymbol { text: "colorize"; iconSize: 19; color: colorButton.colBackground.hslLightness > 0.5 ? "black" : "white"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                downAction: () => { picker.selectedColor = root.currentValue || (root.controlKey === "desktop:Vesper color" && Config.options.background.widgets.clock.vesperColor) || "#fffaf7"; picker.open() }
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                visible: root.clockPicker
                text: root.currentValue ? "Auto" : "✓ Auto"; color: Appearance.colors.colPrimary
                TapHandler { onTapped: root.control.set("") }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            Item { Layout.fillWidth: true }

            Repeater {
                model: root.control?.options ?? []

                delegate: DashboardSwatchDot {
                    required property var modelData

                    visible: !root.clockPicker || modelData.value !== ""
                    implicitWidth: root.clockPicker ? Math.min(38,Math.max(24,(root.width-140)/6)) : 40
                    swatchColor: modelData.color
                    selected: root.currentValue === modelData.value
                    ringColor: Appearance.colors.colOnLayer1
                    onClicked: {
                        const value = modelData.value;
                        Qt.callLater(() => root.control.set(value));
                    }
                }
            }
        }
    }
}
