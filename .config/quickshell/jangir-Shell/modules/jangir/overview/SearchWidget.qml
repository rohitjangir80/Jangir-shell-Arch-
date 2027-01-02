pragma ComponentBehavior: Bound

import Qt.labs.synchronizer
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item { // Wrapper
    id: root

    readonly property string xdgConfigHome: Directories.config
    readonly property int typingDebounceInterval: 200
    readonly property int typingResultLimit: 15 // Should be enough to cover the whole view

    property string searchingText: LauncherSearch.query
    property bool historyMode: false
    property int clipFilter: 0
    onHistoryModeChanged: clipFilter = 0
    function filteredResults() {
        const items = LauncherSearch.results ?? []
        if (!historyMode || !clipFilter) return items
        return items.filter(item => item.clipboard && (clipFilter === 1 ? item.pinned
            : clipFilter === 2 ? /^https?:\/\//i.test(item.name) : Cliphist.entryIsImage(item.rawValue)))
    }
    onClipFilterChanged: {
        root.resetPreview()
        debounceTimer.stop()
        resultModel.values = filteredResults()
        appResults.positionViewAtBeginning()
        root.focusFirstItem()
        root.focusSearchInput()
    }
    readonly property string historyStyle: !historyMode ? "" : ["timeline", "postcards", "folio", "ledger"].includes(Config.options.search.clipboardStyle) ? Config.options.search.clipboardStyle : "spotlight"
    property real cascadeProgress: 1
    readonly property bool folio: historyStyle === "folio"
    readonly property bool ledger: historyStyle === "ledger"
    readonly property bool carousel: historyStyle === "postcards"
    readonly property real panelWidth: Math.min(Math.max(260,root.Window.width-48),
        carousel ? 1020 : folio ? 668 : ledger ? 710 : historyStyle === "timeline" ? 470 : historyStyle === "spotlight" ? 600 : 520)
    property bool showResults: searchingText != ""
    implicitWidth: searchWidgetContent.implicitWidth + Appearance.sizes.elevationMargin * 2
    implicitHeight: searchWidgetContent.implicitHeight + searchBar.verticalPadding * 2 + Appearance.sizes.elevationMargin * 2

    property Item previewItem: null
    property alias grip: clipboardGrip
    property alias clipboardPopover: clipboardPopover
    property real previewAnchorY: 0
    property real previewMinY: 8
    property real previewMaxBottom: 100000
    readonly property bool previewOnRight: {
        const winWidth = root.Window.width
        const rightEdge = searchWidgetContent.x + searchWidgetContent.width
        const sceneRight = root.mapToItem(null, rightEdge, 0).x
        return sceneRight + clipboardPopover.arrowSize + clipboardPopover.maxContentWidth + 60 < winWidth
    }

    function updatePreviewAnchor() {
        if (!root.previewItem) return
        root.previewAnchorY = root.previewItem.mapToItem(root, 0, root.previewItem.height / 2).y
        const rootTop = root.mapToItem(null, 0, 0).y
        root.previewMinY = 10 - rootTop
        root.previewMaxBottom = root.Window.height - 10 - rootTop
    }

    Timer {
        id: previewDelay
        interval: 120
        onTriggered: {
            root.updatePreviewAnchor()
            clipboardPopover.entry = root.previewItem?.entry ?? null
        }
    }

    function setPreviewItem(item, selected) {
        const wantsPreview = selected && Config.options.search.clipboardPreviewPopup && (item.entry?.clipboard ?? false)
        if (wantsPreview) {
            root.previewItem = item
            previewDelay.interval = clipboardPopover.active ? 60 : 220
            previewDelay.restart()
        } else if (root.previewItem === item) {
            previewDelay.stop()
            previewCloseDelay.restart()
        }
        if (wantsPreview) previewCloseDelay.stop()
    }

    function resetPreview() {
        previewDelay.stop()
        previewCloseDelay.stop()
        root.previewItem = null
        clipboardPopover.reset()
    }

    Connections {
        target: GlobalStates
        function onOverviewOpenChanged() {
            if (!GlobalStates.overviewOpen) root.resetPreview()
        }
    }

    Timer {
        id: previewCloseDelay
        interval: 220
        onTriggered: {
            if (clipboardPopover.hovered) return
            root.previewItem = null
            clipboardPopover.entry = null
        }
    }

    Connections {
        target: clipboardPopover
        function onHoveredChanged() {
            if (!clipboardPopover.hovered && root.previewItem) previewCloseDelay.restart()
        }
    }

    function focusFirstItem() {
        appResults.currentIndex = 0;
    }

    function focusSearchInput() {
        searchBar.forceFocus();
    }

    function disableExpandAnimation() {
        searchBar.animateWidth = false;
    }

    function cancelSearch() {
        searchBar.searchInput.text = ""; 
        LauncherSearch.query = "";
        searchBar.animateWidth = true;
    }

    function setSearchingText(text) {
        searchBar.searchInput.text = root.historyMode ? StringUtils.cleanPrefix(text, Config.options.search.prefix.clipboard) : text;
        root.searchingText = text;
        LauncherSearch.query = text;
    }

    Keys.onPressed: event => {
        // Prevent Esc and Backspace from registering
        if (event.key === Qt.Key_Escape)
            return;

        // Handle Backspace: focus and delete character if not focused
        if (event.key === Qt.Key_Backspace) {
            if (!searchBar.searchInput.activeFocus) {
                root.focusSearchInput();
                if (event.modifiers & Qt.ControlModifier) {
                    // Delete word before cursor
                    let text = searchBar.searchInput.text;
                    let pos = searchBar.searchInput.cursorPosition;
                    if (pos > 0) {
                        // Find the start of the previous word
                        let left = text.slice(0, pos);
                        let match = left.match(/(\s*\S+)\s*$/);
                        let deleteLen = match ? match[0].length : 1;
                        searchBar.searchInput.text = text.slice(0, pos - deleteLen) + text.slice(pos);
                        searchBar.searchInput.cursorPosition = pos - deleteLen;
                    }
                } else {
                    // Delete character before cursor if any
                    if (searchBar.searchInput.cursorPosition > 0) {
                        searchBar.searchInput.text = searchBar.searchInput.text.slice(0, searchBar.searchInput.cursorPosition - 1) + searchBar.searchInput.text.slice(searchBar.searchInput.cursorPosition);
                        searchBar.searchInput.cursorPosition -= 1;
                    }
                }
                // Always move cursor to end after programmatic edit
                searchBar.searchInput.cursorPosition = searchBar.searchInput.text.length;
                event.accepted = true;
            }
            // If already focused, let TextField handle it
            return;
        }

        // Only handle visible printable characters (ignore control chars, arrows, etc.)
        if (event.text && event.text.length === 1 && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Return && event.key !== Qt.Key_Delete && event.text.charCodeAt(0) >= 0x20) // ignore control chars like Backspace, Tab, etc.
        {
            if (!searchBar.searchInput.activeFocus) {
                root.focusSearchInput();
                // Insert the character at the cursor position
                searchBar.searchInput.text = searchBar.searchInput.text.slice(0, searchBar.searchInput.cursorPosition) + event.text + searchBar.searchInput.text.slice(searchBar.searchInput.cursorPosition);
                searchBar.searchInput.cursorPosition += 1;
                event.accepted = true;
                root.focusFirstItem();
            }
        }
    }

    StyledRectangularShadow {
        visible: !root.folio
        target: searchWidgetContent
    }

    ClipboardPopover {
        id: clipboardPopover
        z: 50
        pointLeft: root.previewOnRight
        anchorX: root.previewOnRight ? searchWidgetContent.x + searchWidgetContent.width + 2 : searchWidgetContent.x - 2
        anchorY: root.previewAnchorY
        minY: root.previewMinY
        maxBottom: root.previewMaxBottom
    }
    Rectangle { // Background
        id: searchWidgetContent
        WindowGlass {
            anchors.fill: parent
            glassEnabled: !root.folio && (parent?.color.a ?? 0) > 0
            cardRadius: parent?.radius ?? 0
            tint: parent?.color ?? 'transparent'
        }
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            topMargin: Appearance.sizes.elevationMargin
        }
        clip: true
        implicitWidth: root.historyMode ? root.panelWidth : columnLayout.implicitWidth
        implicitHeight: columnLayout.implicitHeight
        radius: root.ledger ? 14 : root.historyMode ? 24 : searchBar.height / 2 + searchBar.verticalPadding
        color: root.folio ? Qt.alpha(Appearance.m3colors.m3surface, 0.68) : Qt.tint(Appearance.colors.colUiSurfaceContainer, "#107faaf4")
        border.color: Qt.alpha(Appearance.colors.colPrimary, 0.27)
        border.width: root.historyMode && !root.folio && !root.ledger ? 0 : 1

        Behavior on implicitHeight {
            id: searchHeightBehavior
            enabled: GlobalStates.overviewOpen && root.showResults
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }

        PanelGrip {
            id: clipboardGrip
            visible: root.historyMode
            panel: root.parent
            panelKey: "clipboard"
            defaultX: root.historyStyle === "timeline" ? Math.max(roomX/2, roomX-22) : roomX/2
            defaultY: root.historyStyle === "timeline" ? Math.min(54,roomY/2)
                : root.carousel ? roomY-42 : roomY*0.32
        }

        ColumnLayout {
            id: columnLayout
            width: searchWidgetContent.width
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 0

            // clip: true
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: searchWidgetContent.width
                    height: searchWidgetContent.height
                    radius: searchWidgetContent.radius
                }
            }

            RowLayout {
                visible: root.historyMode
                Layout.fillWidth: true
                Layout.margins: 16
                Layout.bottomMargin: 0
                spacing: 10
                Rectangle {
                    implicitWidth: 40
                    implicitHeight: 40
                    radius: 14
                    color: Appearance.colors.colPrimary
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: root.folio ? "menu_book" : root.ledger ? "format_list_numbered" : root.carousel ? "style" : "content_paste"
                        iconSize: 23
                        color: Appearance.m3colors.m3onPrimary
                    }
                }
                StyledText {
                    text: Translation.tr("Clipboard")
                    font.pixelSize: 21
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Rectangle {
                    implicitWidth: total.implicitWidth + 18
                    implicitHeight: 26
                    radius: 13
                    color: Qt.alpha(Appearance.colors.colPrimary, 0.12)
                    StyledText {
                        id: total
                        anchors.centerIn: parent
                        text: root.folio ? appResults.count + " " + Translation.tr("clips") : appResults.count
                        color: Appearance.colors.colPrimary
                        font.weight: Font.DemiBold
                    }
                }
            }
            SearchBar {
                id: searchBar
                historyMode: root.historyMode
                resultsView: appResults
                property real verticalPadding: 4
                Layout.fillWidth: true
                Layout.leftMargin: root.historyMode ? 16 : 10
                Layout.rightMargin: root.historyMode ? 16 : 4
                Layout.topMargin: root.folio ? 14 : root.historyMode ? 8 : verticalPadding
                Layout.bottomMargin: root.folio ? 10 : verticalPadding
                Synchronizer on searchingText {
                    property alias source: root.searchingText
                }
            }

            RowLayout {
                visible: root.historyMode
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 4
                spacing: 5
                Repeater {
                    model: [Translation.tr("All"), Translation.tr("Pinned"), Translation.tr("Links"), Translation.tr("Images")]
                    delegate: Rectangle {
                        id: tab
                        required property int index
                        required property string modelData
                        readonly property bool chosen: root.clipFilter === index
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: root.folio ? 35 : 32
                        radius: root.folio ? 11 : 16
                        color: chosen ? Appearance.colors.colPrimary : Qt.alpha(Appearance.colors.colPrimary, hit.containsMouse ? 0.16 : 0.06)
                        Behavior on color { ColorAnimation { duration: 145 } }
                        Row {
                            anchors.centerIn: parent
                            spacing: 5
                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                iconSize: 16
                                text: ["history", "keep", "link", "image"][tab.index]
                                color: tabLabel.color
                            }
                            StyledText {
                                id: tabLabel
                                anchors.verticalCenter: parent.verticalCenter
                                visible: tab.width > implicitWidth + 27
                                text: tab.modelData
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: tab.chosen ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer1
                            }
                        }
                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.clipFilter = tab.index
                        }
                    }
                }
            }
            StyledText {
                visible: root.historyMode && !appResults.count
                Layout.alignment: Qt.AlignHCenter
                Layout.margins: 24
                color: Appearance.colors.colSubtext
                text: root.clipFilter === 1 ? Translation.tr("No pinned clips") : Translation.tr("No matching clips")
            }
            Rectangle {
                // Separator
                visible: root.showResults && !root.historyMode
                Layout.fillWidth: true
                height: 1
                color: Appearance.colors.colOutlineVariant
            }

            ListView { // App results
                id: appResults
                visible: root.showResults && (!root.historyMode || count > 0)
                Layout.fillWidth: true
                Layout.leftMargin: root.folio ? 16 : 0
                Layout.rightMargin: root.folio ? 16 : 0
                orientation: root.carousel ? ListView.Horizontal : ListView.Vertical
                Layout.bottomMargin: root.folio ? 14 : root.carousel ? 18 : 0
                implicitHeight: root.carousel ? 178 : Math.min(root.ledger ? 420 : root.folio ? 504 : root.historyStyle === "spotlight" ? 456 : root.historyStyle === "timeline" ? 760 : 600, Math.max(100,root.Window.height-(root.historyMode ? 240 : 200)), appResults.contentHeight + topMargin + bottomMargin)
                leftMargin: root.carousel ? 12 : 0
                rightMargin: leftMargin
                clip: true
                topMargin: root.carousel ? 0 : 10
                bottomMargin: topMargin
                spacing: root.folio ? 10 : root.historyStyle === "postcards" ? 10 : root.historyStyle === "spotlight" ? 4 : root.historyMode ? 0 : 2
                KeyNavigation.up: searchBar
                highlightMoveDuration: 100

                onFocusChanged: {
                    if (focus)
                        appResults.currentIndex = 1;
                }
                onContentYChanged: root.updatePreviewAnchor()
                onContentXChanged: if (root.carousel) root.updatePreviewAnchor()

                TouchpadScrollArea { flickable: appResults; enabled: !root.carousel }
                WheelHandler {
                    enabled: root.carousel
                    onWheel: event => {
                        const delta = event.pixelDelta.y || event.angleDelta.y
                        appResults.contentX = Math.max(-12,Math.min(appResults.contentWidth-appResults.width+12,appResults.contentX-delta))
                    }
                }

                Connections {
                    target: root
                    function onSearchingTextChanged() {
                        if (appResults.count > 0)
                            appResults.currentIndex = 0;
                    }
                }

                Timer {
                    id: debounceTimer
                    interval: root.typingDebounceInterval
                    onTriggered: {
                        resultModel.values = root.filteredResults();
                    }
                }

                Connections {
                    target: LauncherSearch
                    function onResultsChanged() {
                        resultModel.values = root.filteredResults().slice(0, root.typingResultLimit);
                        root.focusFirstItem();
                        debounceTimer.restart();
                    }
                }

                model: ScriptModel {
                    id: resultModel
                    objectProp: "key"
                }

                delegate: SearchItem {
                    id: searchItem
                    // The selectable item for each search result
                    required property var modelData
                    required property int index
                    readonly property real entrance: Math.max(0, Math.min(1,(root.cascadeProgress - Math.min(index,9)*0.052)/0.53))
                    opacity: entrance
                    transform: Translate {
                        x: root.carousel ? 35*(1-searchItem.entrance) : 0
                        y: root.carousel ? 0 : 26*(1-searchItem.entrance)
                    }
                    historyIndex: index
                    historyStyle: root.historyStyle
                    width: root.carousel ? Math.min(317,appResults.width-24) : appResults.width
                    height: root.carousel ? 178 : implicitHeight
                    entry: modelData
                    onSelectedChanged: root.setPreviewItem(searchItem, selected)
                    Component.onDestruction: root.setPreviewItem(searchItem, false)
                    query: StringUtils.cleanOnePrefix(root.searchingText, [Config.options.search.prefix.action, Config.options.search.prefix.app, Config.options.search.prefix.clipboard, Config.options.search.prefix.emojis, Config.options.search.prefix.symbols, Config.options.search.prefix.math, Config.options.search.prefix.shellCommand, Config.options.search.prefix.webSearch])

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Tab) {
                            if (root.historyMode || LauncherSearch.results.length === 0)
                                return;
                            const tabbedText = searchItem.modelData.name;
                            LauncherSearch.query = tabbedText;
                            searchBar.searchInput.text = tabbedText;
                            event.accepted = true;
                            root.focusSearchInput();
                        }
                    }
                }
            }
        }
    }
}
