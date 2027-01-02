pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import qs.modules.island as Island
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

WindowDialog {
    id: root
    cardAccent: Island.Theme.controlAccent(1)
    cardRadius: Island.Theme.dialogRadius
    backgroundWidth: Math.min(416, Math.max(1, width - 16))
    property bool isSink: true
    resizeWhileOpen: true
    backgroundHeight: Math.min(600, 206 + Math.max(172, Math.ceil(mixer.listHeight)))

    IslandDialogHeading {
        itemCount: mixer.appPwNodes.length
        icon: root.isSink ? "volume_up" : "mic"
        accent: root.cardAccent
        text: root.isSink ? Translation.tr("Audio output") : Translation.tr("Audio input")
    }

    WindowDialogSeparator {
        color: Qt.alpha(root.cardAccent, 0.20)
        Layout.topMargin: -8
        Layout.leftMargin: 0
        Layout.rightMargin: 0
    }

    VolumeDialogContent {
        id: mixer
        islandDialog: true
        isSink: root.isSink
    }

    WindowDialogButtonRow {
        DialogButton {
            Layout.fillWidth: Island.Theme.dialogCards
            buttonRadius: Island.Theme.dialogCards ? 18 : 6
            colBackground: Qt.alpha(root.cardAccent, Island.Theme.dialogCards ? 0.12 : 0)
            buttonText: Translation.tr("Details")
            onClicked: {
                Quickshell.execDetached(["bash", "-c", `${Config.options.apps.volumeMixer}`]);
                GlobalStates.sidebarRightOpen = false;
            }
        }

        Item {
            visible: !Island.Theme.dialogCards
            Layout.fillWidth: true
        }

        DialogButton {
            Layout.fillWidth: Island.Theme.dialogCards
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
