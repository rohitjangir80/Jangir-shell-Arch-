pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    implicitHeight: Math.min(Screen.height - 48, col.implicitHeight + 16)

    readonly property var widgetList: DesktopWidgets.menuItems

    Rectangle {
        anchors.fill: parent
        radius: Appearance.rounding.verylarge
        color: Appearance.colors.colUiBackground

        WindowGlass {
            anchors.fill: parent
            cardRadius: parent.radius
            tint: parent.color
        }
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 8
        clip: true
        contentHeight: col.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
        id: col
        width: parent.width
        spacing: 2

        ConfigSwitch {
            Layout.fillWidth: true
            buttonIcon: "lock"
            text: Translation.tr("Lock widget positions")
            checked: Config.options.background.widgetsLocked
            onCheckedChanged: Config.options.background.widgetsLocked = checked
        }
        ConfigSwitch {
            Layout.fillWidth: true
            buttonIcon: "shadow"
            text: Translation.tr("Shadow")
            checked: Config.options.background.widgets.shadow 
            onCheckedChanged: Config.options.background.widgets.shadow = checked
        }
        ConfigSwitch {
            buttonIcon: "palette"
            text: Translation.tr("Match wallpaper colors")
            checked: Config.options.background.widgets.matchWallpaperColors
            onCheckedChanged: Config.options.background.widgets.matchWallpaperColors = checked
        }
        WidgetGlassControl {}

        RippleButton {
            visible: Config.options.settings.style === "dashboard"
            Layout.fillWidth: true
            implicitHeight: 34
            buttonRadius: 14
            colBackground: Appearance.colors.colPrimaryContainer
            contentItem: Text {
                text: Translation.tr("Manage widgets") + "  ↗"
                color: Appearance.colors.colOnPrimaryContainer
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            downAction: () => {
                GlobalStates.desktopMenuOpen = false
                GlobalStates.dashboardGroup = Translation.tr("Desktop")
                GlobalStates.dashboardPage = 4
                GlobalStates.settingsOpen = true
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            implicitHeight: 1
            color: Appearance.colors.colOutlineVariant
            opacity: 0.4
        }

        Repeater {
            model: root.widgetList
            delegate: ConfigSwitch {
                required property var modelData
                Layout.fillWidth: true
                buttonIcon: modelData.icon
                text: modelData.name
                checked: Config.options.background.widgets[modelData.key].enable
                onCheckedChanged: Config.options.background.widgets[modelData.key].enable = checked
            }
        }
    }
    }
}
