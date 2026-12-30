pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardCard {
    id: root
    property string title
    property string icon
    property var tileShape
    readonly property var prefs: Config.options.background.widgets
    readonly property color ink: Appearance.colors.colOnLayer1
    readonly property color accent: pager?.accent ?? Appearance.colors.colPrimary
    property bool enabledOnly: false

    RowLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 18
        ColumnLayout {
            Layout.preferredWidth: Math.min(root.width*0.38,365)
            Layout.fillHeight: true
            spacing: 8
            Item {
                id: preview
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.minimumHeight: 102
                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle { width: preview.width; height: preview.height; radius: 18 }
                }
                Item {
                    id: wallpaper
                    anchors.fill: parent
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0; color: root.accent }
                            GradientStop { position: 1; color: Appearance.colors.colTertiary }
                        }
                    }
                    Image {
                        anchors.fill: parent
                        source: DesktopWidgets.artwork || ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 720
                    }
                }
                WidgetCard {
                    id: sample
                    anchors.centerIn: parent
                    width: Math.min(parent.width-36,210)
                    height: Math.min(parent.height-22,102)
                    radius: 19
                    widget: preview
                    tint: "#172038"
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 12
                        MaterialSymbol { text: "calendar_month"; iconSize: 29; color: "#ffffff" }
                        Column {
                            Text { text: Qt.formatTime(DateTime.clock.date,"hh:mm"); font.pixelSize: 24; font.weight: Font.DemiBold; color: "white" }
                            Text { text: Qt.formatDate(DateTime.clock.date,"ddd, d MMM"); font.pixelSize: 12; color: "white" }
                        }
                    }
                }
                readonly property Item wallpaperItem: wallpaper
                readonly property real glassLevel: root.prefs.glassIntensity/100
                readonly property var wallPalette: DesktopWidgets.palette
                readonly property bool auroraStyle: false
            }
            WidgetGlassControl { accent: root.accent }
            RowLayout {
                Layout.fillWidth: true
                WidgetPill { paletteSource: root;
                    Layout.fillWidth: true
                    label: "Wallpaper"; symbol: "palette"
                    selected: root.prefs.matchWallpaperColors
                    onClicked: root.prefs.matchWallpaperColors = !selected
                    ToolTip.visible: wallpaperHover.hovered
                    ToolTip.text: "Match wallpaper colors"
                    HoverHandler { id: wallpaperHover }
                }
                WidgetPill { paletteSource: root;
                    Layout.fillWidth: true
                    label: "Shadow"; symbol: "shadow"
                    selected: root.prefs.shadow
                    onClicked: root.prefs.shadow = !selected
                }
            }
        }
        Rectangle { implicitWidth: 1; Layout.fillHeight: true; color: Qt.alpha(root.ink,0.10) }
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 9
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.title; color: root.ink; font.pixelSize: 19; font.weight: Font.DemiBold
                    Layout.fillWidth: true; elide: Text.ElideRight
                }
                WidgetPill { paletteSource: root;
                    symbol: selected ? "lock" : "lock_open"
                    label: selected ? "Locked" : "Unlocked"
                    selected: Config.options.background.widgetsLocked
                    onClicked: Config.options.background.widgetsLocked = !selected
                }
            }
            RowLayout {
                Layout.fillWidth: true
                WidgetPill { paletteSource: root; label: "All"; selected: !root.enabledOnly; onClicked: root.enabledOnly = false }
                WidgetPill { paletteSource: root; label: "Active · " + DesktopWidgets.enabledCount; selected: root.enabledOnly; onClicked: root.enabledOnly = true }
                Item { Layout.fillWidth: true }
                Text { text: "⊞  Placement"; color: Appearance.colors.colSubtext; font.pixelSize: 12 }
            }
            ListView {
                id: library
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 5
                model: root.enabledOnly ? DesktopWidgets.catalog.filter(w => DesktopWidgets.isEnabled(w.key)) : DesktopWidgets.catalog
                ScrollBar.vertical: ScrollBar {}
                Text {
                    anchors.centerIn: parent; visible: !library.count
                    text: "Choose All to enable a widget"; color: root.ink
                }
                delegate: Rectangle {
                    id: entry
                    required property var modelData
                    readonly property string key: modelData.key
                    readonly property bool enabledWidget: DesktopWidgets.isEnabled(key)
                    readonly property var control: {
                        if (DesktopWidgets.layouts[key]) return DesktopWidgets.layoutControl(key)
                        if (key === "clock") return SettingsQuickControls.controls["desktop:Clock style"]
                        if (key === "visualizer") return {
                            options: DesktopWidgets.visualizerStyles,
                            get: () => DesktopWidgets.visualizerStyle,
                            set: v => { root.prefs.visualizer.style = v }
                        }
                        return null
                    }
                    width: library.width-10; height: 54; radius: 15
                    color: Qt.alpha(entry.enabledWidget ? root.accent : root.ink,entry.enabledWidget ? 0.10 : 0.035)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 6
                        MaterialSymbol {
                            visible: library.width > 400
                            text: entry.modelData.icon; iconSize: 21; color: entry.enabledWidget ? root.accent : root.ink
                        }
                        Text {
                            Layout.fillWidth: true
                            text: entry.modelData.name; font.pixelSize: 14; color: root.ink
                            elide: Text.ElideRight
                        }
                        StyledComboBox {
                            visible: !!entry.control
                            Layout.fillWidth: false
                            Layout.preferredWidth: library.width > 440 ? 159 : 119
                            Layout.preferredHeight: 34
                            textRole: "displayName"
                            model: (entry.control?.options ?? []).map(o => ({displayName:o.displayName,value:o.value}))
                            currentIndex: model.findIndex(o => o.value === entry.control?.get())
                            onActivated: i => entry.control.set(model[i].value)
                        }
                        MaterialSymbol {
                            visible: DesktopWidgets.styledKeys.includes(entry.key) && library.width > 435
                            text: "auto_awesome"; iconSize: 19
                            color: DesktopWidgets.usesAurora(entry.key) ? root.accent : Qt.alpha(root.ink,0.42)
                            TapHandler { onTapped: DesktopWidgets.toggleAurora(entry.key) }
                            HoverHandler { id: glow; cursorShape: Qt.PointingHandCursor }
                            ToolTip.visible: glow.hovered
                            ToolTip.text: "Toggle Aurora style"
                        }
                        WidgetPositionButton {
                            widgetKey: entry.key
                            widgetName: entry.modelData.name
                            accent: root.accent
                        }
                        StyledSwitch {
                            checked: entry.enabledWidget
                            onClicked: DesktopWidgets.setEnabled(entry.key,!entry.enabledWidget)
                        }
                    }
                }
            }
        }
    }
}
