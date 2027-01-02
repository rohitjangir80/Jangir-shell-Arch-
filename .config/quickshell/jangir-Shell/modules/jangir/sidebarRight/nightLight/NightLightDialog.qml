import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import qs.modules.island as Island
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

WindowDialog {
    id: root
    cardAccent: Island.Theme.controlAccent(2)
    cardRadius: Island.Theme.dialogRadius
    backgroundWidth: Math.min(416, Math.max(1, width - 16))
    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)
    resizeWhileOpen: true
    backgroundHeight: Island.Theme.dialogCompact ? 634 : 700

    IslandDialogHeading {
        icon: "nightlight"
        accent: root.cardAccent
        text: Translation.tr("Eye protection")
    }
    WindowDialogSeparator {
        color: Qt.alpha(root.cardAccent, 0.20)
        Layout.topMargin: -8
        Layout.leftMargin: 0
        Layout.rightMargin: 0
    }

    WindowDialogSectionHeader {
        text: Translation.tr("Night Light") + (Island.Theme.dialogStyle === "signal" ? "  ·  " + temperatureSlider.tooltipContent : "")
        Layout.bottomMargin: -10
    }

    GroupedList {
        bigRadius: Island.Theme.dialogCards ? 20 : 6
        smallRadius: Island.Theme.dialogCards ? 8 : 2
        itemVerticalPadding: Island.Theme.dialogCompact ? 9 : 16
        bgcolor: Qt.alpha(root.cardAccent, 0.09)
        ConfigSwitch {
            Layout.topMargin: -2
            iconSize: Appearance.font.pixelSize.larger
            buttonIcon: "check"
            text: Translation.tr("Enable now")
            checked: Hyprsunset.temperatureActive
            onCheckedChanged: {
                Hyprsunset.toggleTemperature(checked)
            }
        }

        ConfigSwitch {
            Layout.topMargin: -2
            iconSize: Appearance.font.pixelSize.larger
            buttonIcon: "night_sight_auto"
            text: Translation.tr("Automatic")
            checked: Config.options.light.night.automatic
            onCheckedChanged: {
                Config.options.light.night.automatic = checked;
            }
        }

        WindowDialogSlider {
            id: temperatureSlider
            Layout.topMargin: -2
            from: 6500
            to: 1200
            stopIndicatorValues: [5000, to]
            value: Config.options.light.night.colorTemperature
            onMoved: Config.options.light.night.colorTemperature = value
            tooltipContent: `${Math.round(value)}K`
        }
    }


    WindowDialogSectionHeader {
        text: Translation.tr("Anti-flashbang (experimental)")
        Layout.bottomMargin: -10
    }

    GroupedList {
        bigRadius: Island.Theme.dialogCards ? 20 : 6
        smallRadius: Island.Theme.dialogCards ? 8 : 2
        itemVerticalPadding: Island.Theme.dialogCompact ? 9 : 16
        bgcolor: Qt.alpha(root.cardAccent, 0.09)
        ConfigSwitch {
            Layout.topMargin: -2
            iconSize: Appearance.font.pixelSize.larger
            buttonIcon: "filter"
            text: Translation.tr("Content adjustment")
            checked: HyprlandAntiFlashbangShader.enabled
            onCheckedChanged: {
                if (checked) HyprlandAntiFlashbangShader.enable()
                else HyprlandAntiFlashbangShader.disable()
            }
            StyledToolTip {
                text: Translation.tr("<b>Dims screen content</b> as needed.<br><br>Pros: Immediately responsive<br>Cons: Expensive and can hurt color accuracy<br><br><i>Uses a Hyprland screen shader</i>")
            }
        }

        ConfigSwitch {
            Layout.topMargin: -2
            iconSize: Appearance.font.pixelSize.larger
            buttonIcon: "light_mode"
            text: Translation.tr("Brightness adjustment")
            checked: Config.options.light.antiFlashbang.enable
            onCheckedChanged: {
                Config.options.light.antiFlashbang.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("Adapts the <b>display (physical screen) brightness</b><br><br>Pros: Less expensive, retains colors<br>Cons: Not immediately responsive<br><br><i>Adjusts display brightness after each Hyprland IPC event</i>")
            }
        }
    }

    WindowDialogSectionHeader {
        text: Translation.tr("Brightness") + (Island.Theme.dialogStyle === "signal" ? "  ·  " + brightnessSlider.tooltipContent : "")
        Layout.bottomMargin: -10
    }

    GroupedList {
        bigRadius: Island.Theme.dialogCards ? 20 : 6
        smallRadius: Island.Theme.dialogCards ? 8 : 2
        itemVerticalPadding: Island.Theme.dialogCompact ? 9 : 16
        bgcolor: Qt.alpha(root.cardAccent, 0.09)

        WindowDialogSlider {
            id: brightnessSlider
            Layout.topMargin: -2
            value: root.brightnessMonitor.brightness
            onMoved: root.brightnessMonitor.setBrightness(value)
        }
    }

    WindowDialogSectionHeader {
        text: Translation.tr("Gamma") + (Island.Theme.dialogStyle === "signal" ? "  ·  " + gammaSlider.tooltipContent : "")
        Layout.bottomMargin: -10
    }

    GroupedList {
        bigRadius: Island.Theme.dialogCards ? 20 : 6
        smallRadius: Island.Theme.dialogCards ? 8 : 2
        itemVerticalPadding: Island.Theme.dialogCompact ? 9 : 16
        bgcolor: Qt.alpha(root.cardAccent, 0.09)
        WindowDialogSlider {
            id: gammaSlider
            from: Hyprsunset.gammaLowerLimit / 100
            value: Hyprsunset.gamma / 100
            onMoved: Hyprsunset.setGamma(value * 100)
            tooltipContent: `${Math.round(value * 100)}%`
        }
    }

    WindowDialogButtonRow {
        Layout.fillWidth: true

        Item {
            Layout.fillWidth: true
        }

        DialogButton {
            colBackground: root.cardAccent
            colBackgroundHover: Qt.lighter(root.cardAccent, 1.08)
            colRipple: Qt.darker(root.cardAccent, 1.12)
            colText: Island.Theme.panelInk
            buttonRadius: Island.Theme.dialogCards ? 18 : 6
            buttonText: Translation.tr("Done")
            onClicked: root.dismiss()
        }
    }
}
