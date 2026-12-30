pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.services

ColumnLayout {
    id: panel
    Layout.fillWidth: true
    spacing: 5
    readonly property var prefs: Config.options.background.widgets
    property color accent: Appearance.colors.colPrimary
    property color ink: Appearance.colors.colOnLayer1

    function apply(glass, transparency, blur) {
        prefs.glassIntensity = glass
        prefs.widgetTransparency = transparency
        if (blur > 0) prefs.blurRadius = blur
        prefs.blurWidgets = blur > 0
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 5
        Repeater {
            model: [
                {name: "Solid", values: [0,0,0]},
                {name: "Mist", values: [38,56,22]},
                {name: "Frost", values: [76,70,52]},
                {name: "Reset", values: [20,35,0]}
            ]
            delegate: Rectangle {
                id: preset
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 60
                implicitHeight: 29
                radius: 10
                color: Qt.alpha(panel.accent, hover.hovered ? 0.25 : 0.10)
                Text { anchors.centerIn: parent; color: panel.ink; font.pixelSize: 12; text: preset.modelData.name }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        const v = preset.modelData.values
                        panel.apply(v[0],v[1],v[2])
                    }
                }
            }
        }
    }
    Repeater {
        model: [
            {label: Translation.tr("Glass intensity"), icon: "water_drop", key: "glassIntensity"},
            {label: Translation.tr("Transparency"), icon: "opacity", key: "widgetTransparency"},
            {label: Translation.tr("Blur radius"), icon: "blur_on", key: "blurRadius"}
        ]
        delegate: ColumnLayout {
            id: control
            required property var modelData
            readonly property bool blur: modelData.key === "blurRadius"
            Layout.fillWidth: true
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                MaterialSymbol { text: control.modelData.icon; iconSize: 16; color: panel.accent }
                Text { text: control.modelData.label; color: panel.ink; font.pixelSize: 13; Layout.fillWidth: true }
                Text { text: slider.tooltipContent; color: panel.accent; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
            StyledSlider {
                id: slider
                Layout.fillWidth: true
                Layout.preferredHeight: 26
                handleHeight: 23
                configuration: StyledSlider.Configuration.XS
                highlightColor: panel.accent
                handleColor: panel.accent
                from: 0; to: control.blur ? 64 : 100; stepSize: 1
                stopIndicatorValues: []
                tooltipContent: control.blur ? (value ? Math.round(value)+" px" : "Off") : Math.round(value)+"%"
                value: control.blur && !panel.prefs.blurWidgets ? 0 : panel.prefs[control.modelData.key]
                onMoved: {
                    const n = Math.round(value)
                    if (control.blur) panel.prefs.blurWidgets = n > 0
                    if (!control.blur || n > 0) panel.prefs[control.modelData.key] = n
                }
            }
        }
    }
}
