pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "../../common/PanelStyles.js" as Styles

RowLayout {
    id: studio
    required property Item pager
    readonly property bool typing: false
    readonly property color ink: pager.ink
    readonly property color accent: pager.accent
    spacing: 26

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 16
        DashboardCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tint: Qt.darker(studio.accent,3)
            id: feature
            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle { width: feature.width; height: feature.height; radius: feature.radius }
                }
                Image {
                    anchors.fill: parent
                    source: Config.options.background.wallpaperPath || ""
                    sourceSize.width: 1250
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    scale: hoverImage.hovered ? 1.045 : 1
                    Behavior on scale { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#20151a25" }
                        GradientStop { position: 1; color: "#e6090b17" }
                    }
                }
                Column {
                    anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 28
                    Text { text: Qt.formatTime(DateTime.clock.date,"hh:mm"); color: "white"; font.pixelSize: 38; font.weight: Font.Light }
                    Text { text: Qt.formatDate(DateTime.clock.date,"dddd, d MMMM"); color: "#dfffffff"; font.pixelSize: 14 }
                }
                Column {
                    anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 28
                    width: parent.width - 56; spacing: 7
                    Text { text: "DESKTOP   /   " + studio.pager.skin.name.toUpperCase(); font.letterSpacing: 2; font.pixelSize: 11; color: "white" }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: Config.options.profile.displayName || SystemInfo.username
                        font.family: "serif"; font.italic: true; font.pixelSize: Math.min(64,feature.height*0.21); color: "white"
                    }
                    Text { text: "Explore wallpapers  ↗"; color: "white"; font.pixelSize: 15 }
                }
                HoverHandler { id: hoverImage; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: studio.pager.navigate(studio.pager.wallpapersPage) }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Panel style"; color: studio.ink; font.pixelSize: 20; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Text {
                text: "Motion & style  ↗"; color: studio.accent; font.pixelSize: 14
                TapHandler { onTapped: studio.pager.showStyles() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: Styles.styles
                delegate: ColumnLayout {
                    id: sample
                    required property var modelData
                    readonly property color shade: modelData.a ?? Appearance.colors.colPrimary
                    Layout.fillWidth: true; Layout.preferredWidth: 80; Layout.minimumWidth: 0
                    Rectangle {
                        Layout.fillWidth: true; Layout.minimumWidth: 0
                        implicitHeight: 74; radius: sample.modelData.radius/2
                        color: Qt.tint(studio.pager.base,Qt.alpha(sample.shade,over.hovered ? 0.26 : 0.12))
                        border.width: studio.pager.skin.name === sample.modelData.name ? 2 : 0
                        border.color: sample.shade
                        Rectangle {
                            x: 9; y: 10; radius: 4; color: sample.shade
                            width: sample.modelData.rail ? 9 : parent.width-18
                            height: sample.modelData.rail ? 54 : 8
                        }
                        Rectangle {
                            x: sample.modelData.rail ? 23 : 9; y: sample.modelData.rail ? 10 : 23
                            width: parent.width-x-9; height: 64-y; radius: sample.modelData.radius/4
                            color: Qt.alpha(sample.modelData.b ?? Appearance.colors.colTertiary,0.53)
                        }
                    }
                    Text {
                        Layout.fillWidth: true; Layout.minimumWidth: 0
                        horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        text: sample.modelData.name; color: studio.ink; font.pixelSize: 11
                    }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Config.options.settings.panelTheme = sample.modelData.name }
                }
            }
        }
    }
    ColumnLayout {
        Layout.preferredWidth: Math.min(375,studio.width*0.345)
        Layout.fillHeight: true
        spacing: 3
        Text { text: "Preferences"; color: studio.ink; font.pixelSize: 24; font.weight: Font.DemiBold; Layout.bottomMargin: 12 }
        Repeater {
            model: studio.pager.sections
            delegate: Rectangle {
                id: entry
                required property var modelData
                required property int index
                Layout.fillWidth: true; Layout.fillHeight: true
                radius: 14
                color: Qt.alpha(studio.accent,hover.hovered ? 0.14 : 0)
                Behavior on color { ColorAnimation { duration: 140 } }
                RowLayout {
                    anchors.fill: parent; anchors.margins: 8; spacing: 13
                    MaterialSymbol { text: entry.modelData.icon; color: entry.index%2 ? studio.pager.secondary : studio.accent; iconSize: 24 }
                    ColumnLayout {
                        spacing: 3
                        Text { text: entry.modelData.label; color: studio.ink; font.pixelSize: 16; font.weight: Font.Medium }
                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight; color: studio.pager.muted; font.pixelSize: 12
                            text: ["Browse every control","Shell preferences","Glass, dock and overlays","Bar, controls and motion","Widgets and wallpaper","Windows and gestures","System integrations"][entry.index]
                        }
                    }
                    MaterialSymbol { text: "arrow_forward_ios"; color: studio.pager.muted; iconSize: 14 }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(studio.ink,0.09) }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: studio.pager.navigate(studio.pager.settingsPage,entry.modelData.group ?? entry.modelData.label) }
            }
        }
        Rectangle {
            Layout.fillWidth: true; Layout.topMargin: 10
            implicitHeight: 46; radius: 23; color: studio.accent
            Text { anchors.centerIn: parent; text: "Profile & calendar  ↗"; color: studio.pager.onAccent; font.weight: Font.DemiBold }
            TapHandler { onTapped: studio.pager.profile = true }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }
}
