import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import qs.modules.island as Island
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Qt5Compat.GraphicalEffects

Item {
    id: root
    required property PwNode node
    PwObjectTracker {
        objects: [root.node]
    }

    property bool islandDialog: false
    readonly property bool cards: islandDialog && Island.Theme.dialogCards
    readonly property bool compact: islandDialog && Island.Theme.dialogCompact
    readonly property bool metered: islandDialog && Island.Theme.dialogStyle === "signal"
    implicitHeight: rowLayout.implicitHeight + (cards ? 20 : 0)
    Rectangle {
        anchors.fill: parent
        radius: 18
        visible: root.cards
        color: Island.Theme.tile
    }

    RowLayout {
        id: rowLayout
        anchors.fill: parent
        anchors.margins: root.cards ? 10 : 0
        spacing: root.cards ? 12 : 6

        MouseArea {
            property real size: root.compact ? 26 : 36
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            Layout.preferredWidth: size
            Layout.preferredHeight: size

            cursorShape: Qt.PointingHandCursor
            onClicked: root.node.audio.muted = !root.node.audio.muted

            hoverEnabled: true
            property bool hovered: containsMouse
            StyledToolTip {
                text: root.node?.audio.muted ? Translation.tr("Click to unmute") : Translation.tr("Click to mute")
            }

            Image {
                id: iconImg
                anchors.fill: parent
                visible: false
                sourceSize.width: parent.size
                sourceSize.height: parent.size
                source: {
                    let icon;
                    icon = AppSearch.guessIcon(root.node?.properties["application.icon-name"] ?? "");
                    if (AppSearch.iconExists(icon))
                        return SystemAppearance.iconPath(icon, "image-missing");
                    icon = AppSearch.guessIcon(root.node?.properties["node.name"] ?? "");
                    return SystemAppearance.iconPath(icon, "image-missing");
                }
            }

            Desaturate {
                anchors.fill: iconImg
                source: iconImg
                desaturation: root.node?.audio.muted ? 1.0 : 0.0
                visible: iconImg.source !== ""
                opacity: root.node?.audio.muted ? 0.4 : 1.0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }
                }
                Behavior on desaturation {
                    NumberAnimation {
                        duration: 150
                    }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: root.node?.audio.muted ?? false
                text: root.node?.isSink ? "volume_off" : "mic_off"
                iconSize: 22
                color: Appearance.colors.colOnLayer1
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: -4

            StyledText {
                Layout.fillWidth: true
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
                text: {
                    // application.name -> description -> name
                    const app = Audio.appNodeDisplayName(root.node);
                    const media = root.node.properties["media.name"];
                    return media != undefined ? `${app} • ${media}` : app;
                }
            }

            StyledSlider {
                id: slider
                highlightColor: Island.Theme.controlAccent(1)
                handleColor: highlightColor
                trackColor: Qt.alpha(highlightColor, 0.16)
                trackRadius: root.metered ? 2 : 9
                stopIndicatorValues: root.metered ? [0.2, 0.4, 0.6, 0.8, 1] : [1]
                value: root.node?.audio.volume ?? 0
                onMoved: root.node.audio.volume = value
                configuration: root.compact ? StyledSlider.Configuration.XS : StyledSlider.Configuration.S
            }
        }
        StyledText {
            visible: root.metered
            text: Math.round((root.node?.audio?.volume ?? 0) * 100) + "%"
            font.pixelSize: 12
            font.family: "monospace"
        }
    }
}
