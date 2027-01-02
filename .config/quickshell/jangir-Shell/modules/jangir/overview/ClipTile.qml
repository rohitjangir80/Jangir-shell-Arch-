pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: tile
    required property var result
    readonly property bool rail: result.historyStyle === "timeline"
    readonly property bool postcard: result.historyStyle === "postcards"
    readonly property bool folio: result.historyStyle === "folio"
    readonly property bool ledger: result.historyStyle === "ledger"
    readonly property bool featured: result.historyStyle === "spotlight" && result.historyIndex === 0
    readonly property bool expanded: featured || postcard || folio
    readonly property bool photo: result.clipKind === "Image"
    readonly property color accent: result.clipAccent
    readonly property color ink: folio ? Appearance.m3colors.m3onSurface : result.colForeground
    readonly property bool pinned: result.entry?.pinned ?? false
    implicitHeight: folio ? (photo ? 174 : 62 + Math.max(21, Math.min(88, previewText.implicitHeight))) : ledger ? 44 : postcard ? 178 : featured ? 128 : rail ? 72 : 48

    Rectangle {
        visible: tile.rail
        x: 30
        width: 2
        y: tile.result.historyIndex === 0 ? 36 : 0
        height: parent.height - y
        color: Qt.alpha(Appearance.colors.colPrimary, 0.24)
    }

    Rectangle {
        visible: tile.folio
        anchors.fill: parent
        radius: 16
        readonly property bool highlighted: tile.result.selected || tile.pinned
        color: Qt.alpha(tile.accent, highlighted ? 0.22 : 0.09)
        border.color: Qt.alpha(tile.accent, highlighted ? 0.62 : 0.16)
        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 3; radius: 2
            height: parent.highlighted ? parent.height - 32 : 22
            color: tile.accent
            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }
    }
    Rectangle {
        visible: tile.ledger
        anchors.bottom: parent.bottom; x: 14
        width: parent.width - 28; height: 1
        color: Qt.alpha(tile.ink,0.10)
    }
    RowLayout {
        id: heading
        anchors {
            left: parent.left
            right: parent.right
            leftMargin: tile.folio ? 16 : tile.ledger ? 14 : tile.postcard ? 14 : tile.rail ? 14 : 22
            rightMargin: tile.folio ? 10 : tile.postcard ? 10 : 16
        }
        y: tile.folio ? 8 : tile.expanded ? 10 : (parent.height-height)/2
        spacing: 10
        StyledText {
            visible: tile.ledger
            Layout.preferredWidth: 32
            text: String(tile.result.historyIndex+1).padStart(2,"0")
            font.family: "monospace"; font.pixelSize: 12
            color: Qt.alpha(tile.ink,0.65)
        }
        Rectangle {
            implicitWidth: tile.folio ? 28 : tile.ledger ? 26 : 34
            implicitHeight: implicitWidth
            radius: tile.folio ? 9 : tile.rail ? 17 : 11
            color: tile.result.clipKind === "Color" ? tile.accent : Qt.tint(Appearance.colors.colLayer1,Qt.alpha(tile.accent,0.19))
            MaterialSymbol {
                anchors.centerIn: parent
                visible: tile.result.clipKind !== "Color"
                text: tile.photo ? "image" : tile.result.clipKind === "Link" ? "link"
                    : tile.result.clipKind === "File path" ? "folder" : "notes"
                color: tile.accent
                iconSize: tile.folio || tile.ledger ? 16 : 20
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 3
            StyledText {
                visible: tile.expanded || tile.rail
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: tile.ink
                text: tile.result.clipKind + (tile.pinned ? "  ·  " + Translation.tr("Pinned") : "")
            }
            StyledText {
                visible: !tile.expanded
                Layout.fillWidth: true
                text: tile.result.displayContent
                textFormat: Text.StyledText
                maximumLineCount: 1
                elide: Text.ElideRight
                color: tile.ink
                font.pixelSize: 15
            }
        }
        MaterialSymbol {
            visible: !tile.photo && tile.result.itemName === Quickshell.clipboardText
            text: "check_circle"
            iconSize: 17
            color: tile.ink
        }
        Row {
            Repeater {
                model: tile.result.entry?.actions ?? []
                delegate: RippleButton {
                    id: action
                    required property var modelData
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: 16
                    colBackground: Qt.alpha(tile.ink, tile.pinned && modelData.iconName === "keep_off" ? 0.12 : 0)
                    colBackgroundHover: Qt.alpha(tile.ink, 0.14)
                    onClicked: modelData.execute()
                    MaterialSymbol {
                        anchors.centerIn: parent
                        iconSize: 18
                        text: action.modelData.iconName
                        color: action.hovered && text === "delete" ? Appearance.m3colors.m3error : tile.ink
                        opacity: action.hovered || tile.pinned ? 1 : 0.7
                    }
                    StyledToolTip { text: action.modelData.name }
                }
            }
        }
    }
    Item {
        visible: tile.expanded
        anchors {
            top: heading.bottom
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            topMargin: tile.folio ? 6 : 7
            bottomMargin: 12
            leftMargin: tile.folio ? 17 : tile.postcard ? 16 : 24
            rightMargin: tile.folio ? 17 : tile.postcard ? 16 : 24
        }
        clip: true
        StyledText {
            id: previewText
            anchors.fill: parent
            visible: !thumbnail.active
            text: tile.result.displayContent
            textFormat: Text.StyledText
            color: tile.ink
            font.pixelSize: tile.folio ? 15 : tile.featured ? 18 : 16
            lineHeight: tile.folio ? 1.15 : 1
            font.weight: Font.Medium
            wrapMode: Text.Wrap
            maximumLineCount: tile.postcard ? 5 : tile.folio ? 4 : 2
            elide: Text.ElideRight
        }
        Loader {
            id: thumbnail
            anchors.centerIn: parent
            active: tile.expanded && tile.photo
            sourceComponent: CliphistImage {
                entry: tile.result.cliphistRawString
                maxWidth: thumbnail.parent.width
                maxHeight: thumbnail.parent.height
                blur: tile.result.blurImage
            }
        }
    }
}
