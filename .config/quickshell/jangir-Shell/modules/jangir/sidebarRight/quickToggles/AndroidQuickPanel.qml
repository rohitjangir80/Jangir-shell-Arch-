import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

import qs.modules.jangir.sidebarRight.quickToggles.androidStyle

AbstractQuickPanel {
    id: root
    property bool editMode: false
    property real entrance: 1
    property string arrangement: "custom"
    Layout.fillWidth: true

    visible: root.editMode || root.toggles.length > 0

    implicitHeight: (editMode ? contentItem.implicitHeight : usedRows.implicitHeight) + root.padding * 2
    Behavior on implicitHeight {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }
    property real spacing: arrangement === "console" ? 2 : 9
    property real padding: 6
    readonly property real baseCellWidth: {
        const availableWidth = root.width - (root.padding * 2) - (root.spacing * (root.columns))
        return availableWidth / root.columns
    }
    readonly property real baseCellHeight: arrangement === "keycaps" ? 82 : arrangement === "ribbon" ? 66 : arrangement === "console" ? 49 : 56

    readonly property list<string> availableToggleTypes: {
        const base = ["network", "bluetooth", "idleInhibitor", "easyEffects", "nightLight", "darkMode", "cloudflareWarp", "gameMode", "screenSnip", "colorPicker", "onScreenKeyboard", "mic", "audio", "notifications", "powerProfile","musicRecognition", "antiFlashbang", "vpn"]
        return WM.compositor === "hyprland" ? base : base.filter(t => t !== "gameMode")
    }
    readonly property int columns: {
        if (arrangement === "keycaps") return width < 365 ? 3 : 4
        if (arrangement === "ribbon") return width < 365 ? 2 : 6
        if (arrangement === "console") return 1
        return Config.options.sidebar.quickToggles.android.columns
    }
    readonly property list<var> toggles: {
        if (!Config.ready) return []
        const raw = Config.options.sidebar.quickToggles.android.toggles
        const items = raw.filter(t => t && (WM.compositor === "hyprland" || t.type !== "gameMode"))
        if (arrangement === "custom") return items
        return items.map((item, i) => {
            let size = 1
            if (arrangement === "ribbon") {
                // Alternate pairs and trios, balancing the last row.
                const slot = i % 5
                const start = i - (slot < 2 ? slot : slot - 2)
                const count = Math.min(slot < 2 ? 2 : 3, items.length - start)
                size = columns === 2 ? 1 : columns / count
            } else if (arrangement === "keycaps" && i === items.length - 1) {
                size = columns - i % columns
            }
            return { type: item.type, size: size }
        })
    }
    readonly property list<var> toggleRows: toggleRowsForList(toggles)
    readonly property list<var> unusedToggles: {
        const types = availableToggleTypes.filter(type => !toggles.some(toggle => (toggle && toggle.type === type)))
        return types.map(type => { return { type: type, size: 1 } })
    }
    readonly property list<var> unusedToggleRows: toggleRowsForList(unusedToggles)

    property alias dropIndicator: dropIndicator

    function rowKeys(rows) {
        return rows.map(row => row.map(toggle => `${toggle.type}:${toggle.size}`).join("|"));
    }

    function toggleRowsForList(togglesList) {
        var rows = [];
        var row = [];
        var totalSize = 0;
        for (var i = 0; i < togglesList.length; i++) {
            if (!togglesList[i]) continue;
            if (totalSize + togglesList[i].size > columns) {
                rows.push(row);
                row = [];
                totalSize = 0;
            }
            row.push(togglesList[i]);
            totalSize += togglesList[i].size;
        }
        if (row.length > 0) rows.push(row);
        return rows;
    }

    Column {
        id: contentItem
        anchors {
            fill: parent
            margins: root.padding
        }
        spacing: 12

        Column {
            id: usedRows
            readonly property string arrangement: root.arrangement
            readonly property real entrance: root.entrance
            spacing: root.spacing

            Repeater {
                id: usedRowsRepeater
                model: ScriptModel {
                    values: root.rowKeys(root.toggleRows)
                }
                delegate: ButtonGroup {
                    id: toggleRow
                    required property int index
                    property var rowData: root.toggleRows[index]
                    property int startingIndex: {
                        const rows = root.toggleRows;
                        let sum = 0;
                        for (let i = 0; i < Math.min(index, rows.length); i++) sum += rows[i].length;
                        return sum;
                    }
                    spacing: root.spacing

                    Repeater {
                        model: ScriptModel {
                            values: toggleRow?.rowData ?? []
                            objectProp: "type"
                        }
                        delegate: AndroidToggleDelegateChooser {
                            startingIndex: toggleRow.startingIndex
                            editMode: root.editMode
                            gridRef: usedRows
                            dropIndicatorRef: dropIndicator
                            isUnused: false
                            baseCellWidth: root.baseCellWidth
                            baseCellHeight: root.baseCellHeight
                            spacing: root.spacing
                            onOpenAudioOutputDialog: root.openAudioOutputDialog()
                            onOpenAudioInputDialog: root.openAudioInputDialog()
                            onOpenBluetoothDialog: root.openBluetoothDialog()
                            onOpenNightLightDialog: root.openNightLightDialog()
                            onOpenWifiDialog: root.openWifiDialog()
                            onOpenVpnDialog: root.openVpnDialog()
                        }
                    }
                }
            }
        }

        FadeLoader {
            shown: root.editMode
            anchors {
                left: parent.left
                right: parent.right
                leftMargin: root.baseCellHeight / 2
                rightMargin: root.baseCellHeight / 2
            }
            sourceComponent: Rectangle {
                implicitHeight: 1
                color: Appearance.colors.colOutlineVariant
            }
        }

        FadeLoader {
            shown: root.editMode
            sourceComponent: Column {
                id: unusedRows
                spacing: root.spacing

                Repeater {
                    model: ScriptModel {
                        values: root.rowKeys(root.unusedToggleRows)
                    }
                    delegate: ButtonGroup {
                        id: unusedToggleRow
                        required property int index
                        property var rowData: root.unusedToggleRows[index]
                        spacing: root.spacing

                        Repeater {
                            model: ScriptModel {
                                values: unusedToggleRow?.rowData ?? []
                                objectProp: "type"
                            }
                            delegate: AndroidToggleDelegateChooser {
                                startingIndex: -1
                                editMode: root.editMode
                                isUnused: true
                                baseCellWidth: root.baseCellWidth
                                baseCellHeight: root.baseCellHeight
                                spacing: root.spacing
                            }
                        }
                    }
                }
            }
        }

        ConfigSpinBox {
            visible: root.editMode
            width: parent.width 
            enabled: Config.options.sidebar.quickToggles.style === "android"
            icon: "add_column_left"
            text: Translation.tr("Columns")
            value: Config.options.sidebar.quickToggles.android.columns
            from: 1
            to: 8
            stepSize: 1
            onValueChanged: {
                Config.options.sidebar.quickToggles.android.columns = value;
            }
        }
    }
    Rectangle {
        id: dropIndicator
        visible: false
        z: 99
        radius: Appearance.rounding.large
        color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.88)
        border.width: 2
        border.color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.35)

        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }
}