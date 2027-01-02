pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import qs.modules.island as Island
import QtQuick.Layouts
import Quickshell
import Qt.labs.folderlistmodel

WindowDialog {
    id: root
    cardAccent: Island.Theme.controlAccent(0)
    cardRadius: Island.Theme.dialogRadius
    backgroundWidth: Math.min(416, Math.max(1, width - 16))
    backgroundHeight: 400

    FolderListModel {
        id: folderModel
        folder: "file://" + Quickshell.shellPath("assets/icons")
        nameFilters: ["*.svg"]
        showDirs: false
    }

    IslandDialogHeading {
        itemCount: grid.count
        icon: "interests"
        accent: root.cardAccent
        text: "Select icon"
    }

    WindowDialogSeparator {
        color: Qt.alpha(root.cardAccent, 0.20)
        Layout.topMargin: -8
        Layout.leftMargin: 0
        Layout.rightMargin: 0
    }

    StyledGridView {
        id: grid
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        cellWidth: width / (Island.Theme.dialogCompact ? 7 : Island.Theme.dialogCards ? 4 : 5)
        cellHeight: Island.Theme.dialogCompact ? 48 : Island.Theme.dialogCards ? 80 : 66
        model: folderModel

        delegate: Item {
            id: delegateItem
            required property var modelData
            width: grid.cellWidth
            height: grid.cellHeight
            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: Island.Theme.dialogCards ? 18 : 5
                color: Island.Theme.dialogCards ? Island.Theme.tile : "transparent"
                border.color: Island.Theme.dialogStyle === "signal" ? Qt.alpha(root.cardAccent, 0.35) : "transparent"
            }

            CustomIcon {
                anchors.centerIn: parent
                width: Island.Theme.dialogCompact ? 26 : 36
                height: width
                source: delegateItem.modelData.fileName
                colorize: Config.options.custom.colorizeIcon
                color: Appearance.colors.colOnLayer0
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Config.setNestedValue("custom.distroIcon", delegateItem.modelData.fileName.replace(".svg", ""))
                    root.dismiss()
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 10
                    color: Appearance.colors.colLayer1
                    opacity: mouseArea.containsMouse ? 0.3 : 0
                }
            }
        }
    }

    WindowDialogButtonRow {
        ConfigSwitch {
            buttonIcon: "colors"
            text: Translation.tr("Colorize")
            checked: Config.options.custom.colorizeIcon
            onCheckedChanged: {
                Config.options.custom.colorizeIcon = checked
            }
        }

        Item {
            Layout.fillWidth: true
        }

        DialogButton {
            buttonText: "Reset"
            onClicked: {
                Config.setNestedValue("custom.distroIcon", "")
                root.dismiss()
            }
        }

        DialogButton {
            colBackground: root.cardAccent
            colText: Island.Theme.panelInk
            buttonRadius: Island.Theme.dialogCards ? 18 : 6
            buttonText: "Done"
            onClicked: root.dismiss()
        }
    }
}