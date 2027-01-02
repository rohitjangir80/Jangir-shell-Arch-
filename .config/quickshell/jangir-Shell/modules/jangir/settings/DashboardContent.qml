pragma ComponentBehavior: Bound
import "."
import QtQuick.Controls
import "../../common/PanelStyles.js" as Styles
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root
    signal pageExitRequested()
    property bool profile: false
    function showStyles() { chooser.open() }
    readonly property var skin: Styles.current(Config.options.settings.panelTheme)
    readonly property bool emberHome: skin.name === "Ember" && currentPage === homePage && !profile
    readonly property bool rail: !!skin.rail
    readonly property bool compact: !rail && width < 1140
    function tone(value) {
        return Appearance.m3colors.darkmode ? value : Qt.darker(value, 1.85)
    }
    // Keep the existing page IDs used by Island and wallpaper shortcuts.
    readonly property int homePage: 0
    readonly property int wallpapersPage: 1
    readonly property int settingsPage: 4
    readonly property var pages: [homePage, wallpapersPage, settingsPage]
    readonly property int currentPage: pages.includes(GlobalStates.dashboardPage) ? GlobalStates.dashboardPage : homePage
    readonly property int staggerMs: Math.round(17 / Math.max(0.5, Config.options.settings.animationSpeed))
    readonly property string searchQuery: search.text
    property var thumbsRequested: ({})
    readonly property color base: Appearance.m3colors.darkmode && DesktopWidgets.wallpaperPalette
        ? Qt.tint(Appearance.colors.colLayer0Base,Qt.alpha(DesktopWidgets.wallpaperPalette.base,0.68))
        : Appearance.colors.colLayer0Base
    readonly property color ink: Appearance.colors.colOnLayer0
    readonly property color muted: Appearance.colors.colSubtext
    readonly property color accent: skin.a ? tone(skin.a) : DesktopWidgets.wallpaperPalette?.primary ?? Appearance.colors.colPrimary
    readonly property color secondary: skin.b ? tone(skin.b) : DesktopWidgets.wallpaperPalette?.secondary ?? Appearance.colors.colTertiary
    readonly property color onAccent: accent.hslLightness > 0.58 ? "#151722" : "#fafaff"
    readonly property var sections: [
        {label: Translation.tr("All settings"), icon: "grid_view", group: ""},
        {label: Translation.tr("General"), icon: "tune"},
        {label: Translation.tr("Interface"), icon: "palette"},
        {label: Translation.tr("Island"), icon: "nest_wifi_pro"},
        {label: Translation.tr("Desktop"), icon: "desktop_windows"},
        {label: Translation.tr("Hyprland"), icon: "layers"},
        {label: Translation.tr("Services"), icon: "hub"}
    ]
    readonly property string heading: currentPage === homePage ? (profile ? Translation.tr("Profile") : Translation.tr("Settings"))
        : currentPage === wallpapersPage ? Translation.tr("Wallpapers")
        : search.text ? Translation.tr("Search results") : GlobalStates.dashboardGroup || Translation.tr("All settings")

    function navigate(page, group = "") {
        profile = false
        search.clear()
        if (page === settingsPage) GlobalStates.dashboardGroup = group
        GlobalStates.dashboardPage = page
        forceActiveFocus()
    }
    function findSetting(query) { navigate(settingsPage); search.text = query }
    function scrollSettingsBy(delta) { settingsLoader.item?.scrollBy(delta) }
    function focusSearch() {
        if (currentPage === homePage) GlobalStates.dashboardPage = settingsPage
        search.forceActiveFocus()
    }
    Component.onCompleted: { Wallpapers.load(); forceActiveFocus() }
    Keys.onPressed: event => {
        const key = event.key
        if (emberHome && (key === Qt.Key_Tab || key === Qt.Key_Backtab)) {
            homeLoader.item?.cycle(key === Qt.Key_Backtab)
            event.accepted = true
            return
        }
        if (key === Qt.Key_Escape) {
            if (search.activeFocus || search.text) { search.clear(); root.forceActiveFocus() }
            else GlobalStates.settingsOpen = false
        } else if ((key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) || key === Qt.Key_Slash) {
            focusSearch()
        } else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
            navigate(pages[(pages.indexOf(currentPage) + (key === Qt.Key_Tab ? 1 : 2)) % 3], GlobalStates.dashboardGroup)
        } else if (currentPage === wallpapersPage && [Qt.Key_Left,Qt.Key_Right,Qt.Key_Up,Qt.Key_Down].includes(key)) {
            wallpapersLoader.item?.moveSelection(Number(key===Qt.Key_Right)-Number(key===Qt.Key_Left),Number(key===Qt.Key_Down)-Number(key===Qt.Key_Up))
        } else if (currentPage === wallpapersPage && [Qt.Key_Return,Qt.Key_Enter,Qt.Key_Space].includes(key)) {
            wallpapersLoader.item?.activate()
        } else if (currentPage === wallpapersPage && key === Qt.Key_L && !wallpapersLoader.item?.synced) {
            wallpapersLoader.item?.activateLock()
        } else if (currentPage === settingsPage && [Qt.Key_Up,Qt.Key_Down,Qt.Key_PageUp,Qt.Key_PageDown].includes(key)) {
            scrollSettingsBy(key===Qt.Key_Up ? -120 : key===Qt.Key_Down ? 120 : key===Qt.Key_PageUp ? -420 : 420)
        } else if (!homeLoader.item?.typing && !search.activeFocus && !(event.modifiers & (Qt.ControlModifier|Qt.MetaModifier|Qt.AltModifier)) && event.text.length===1 && event.text.charCodeAt(0)>=32) {
            focusSearch()
            search.insert(search.length,event.text)
        } else return
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.tint(root.base,Qt.alpha(root.accent,0.105)) }
            GradientStop { position: 0.6; color: root.base }
            GradientStop { position: 1; color: Qt.tint(root.base,Qt.alpha(root.secondary,0.07)) }
        }
    }
    Rectangle {
        id: sidebar
        visible: root.rail && (root.currentPage !== root.homePage || root.profile || root.skin.name === "Classic")
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left; margins: 14 }
        width: root.width < 1050 ? 172 : 201
        radius: root.skin.radius
        color: Qt.alpha(root.ink,0.045)
        border.color: Qt.alpha(root.ink,0.085)
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 12
            spacing: 4
            RowLayout {
                Layout.leftMargin: 9; Layout.bottomMargin: 14; Layout.topMargin: 6
                spacing: 10
                MaterialSymbol { text: "settings"; iconSize: 27; fill: 1; color: root.accent }
                Text { color: root.ink;  elide: Text.ElideRight; text: Translation.tr("Settings"); font.pixelSize: 21; font.weight: Font.DemiBold }
            }
            DashboardNavItem { theme: root; page: root.homePage; label: Translation.tr("Home"); symbol: "home" }
            DashboardNavItem { theme: root; page: root.wallpapersPage; label: Translation.tr("Wallpapers"); symbol: "wallpaper" }
            Text { elide: Text.ElideRight;
                Layout.leftMargin: 12; Layout.topMargin: 13; Layout.bottomMargin: 5
                text: Translation.tr("Preferences").toUpperCase(); font.letterSpacing: 1.6
                color: root.muted; font.pixelSize: 10; font.bold: true
            }
            Repeater {
                model: root.sections
                delegate: DashboardNavItem { theme: root;
                    required property var modelData
                    page: root.settingsPage
                    label: modelData.label
                    symbol: modelData.icon
                    group: modelData.group ?? modelData.label
                }
            }
            Item { Layout.fillHeight: true }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.alpha(root.ink,0.1) }
            RowLayout {
                Layout.fillWidth: true; Layout.topMargin: 8; Layout.leftMargin: 4
                spacing: 10
                UserAvatar { implicitWidth: 36; implicitHeight: 36; radius: 18; border.width: 1; border.color: root.accent }
                ColumnLayout {
                    spacing: 1
                    Text { color: root.ink; font.pixelSize: 14; elide: Text.ElideRight; Layout.fillWidth: true; text: Config.options.profile.displayName || SystemInfo.username; font.weight: Font.DemiBold }
                    Text { elide: Text.ElideRight; Layout.fillWidth: true; text: "Hyprland"; color: root.muted; font.pixelSize: 12 }
                }
                TapHandler { onTapped: root.navigate(root.homePage) }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }
    ColumnLayout {
        anchors { left: sidebar.visible ? sidebar.right : parent.left; leftMargin: 22; right: parent.right; rightMargin: 24; top: parent.top; topMargin: 19; bottom: parent.bottom; bottomMargin: 20 }
        spacing: 12
        RowLayout {
            visible: !root.emberHome
            Layout.fillWidth: true
            spacing: 9
            UserAvatar {
                visible: !root.rail && (root.currentPage !== root.homePage || root.profile)
                implicitWidth: 40; implicitHeight: 40; radius: 20
                border.color: root.accent; border.width: 2
                TapHandler { onTapped: root.navigate(root.homePage) }
            }
            Text { color: root.ink;  elide: Text.ElideRight;
                Layout.fillWidth: true; text: root.heading
                font.pixelSize: 25; font.weight: Font.DemiBold
            }
            Rectangle {
                Layout.preferredWidth: Math.min(368,root.width*0.31)
                implicitHeight: 42; radius: 15
                color: Qt.alpha(root.ink,0.065)
                border.color: Qt.alpha(root.accent,search.activeFocus ? 0.85 : 0.15)
                MouseArea { anchors.fill: parent; onClicked: root.focusSearch() }
                MaterialSymbol { x: 13; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: root.muted; iconSize: 20 }
                TextInput {
                    id: search
                    x: 42; width: parent.width-88
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 14; color: root.ink; clip: true
                    selectionColor: root.accent; selectedTextColor: root.onAccent
                    onTextEdited: if (root.currentPage === root.homePage && text) GlobalStates.dashboardPage = root.settingsPage
                    onAccepted: root.forceActiveFocus()
                    Text { font.pixelSize: 14; elide: Text.ElideRight;
                        visible: !search.text
                        text: root.currentPage === root.wallpapersPage ? Translation.tr("Search wallpapers") : Translation.tr("Search settings")
                        color: root.muted
                    }
                }
                Text { elide: Text.ElideRight;
                    anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                    text: search.text ? "Clear" : "Ctrl F"; font.pixelSize: 11; color: root.muted
                    TapHandler { onTapped: { search.clear(); root.focusSearch() } }
                }
            }
            DashboardHeaderAction {
                id: paletteButton
                theme: root
                symbol: "palette"
                onClicked: chooser.open()
                Popup {
                    id: chooser
                    width: 316; x: parent.width - width; y: parent.height + 8
                    padding: 16
                    background: Rectangle {
                        radius: 20; color: Qt.rgba(root.base.r,root.base.g,root.base.b,1)
                        border.color: Qt.alpha(root.accent,0.4)
                    }
                    contentItem: ColumnLayout {
                        spacing: 6
                        Text { text: Translation.tr("Panel style"); color: root.ink; font.pixelSize: 18; font.bold: true }
                        Repeater {
                            model: Styles.styles
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; implicitHeight: 36; radius: modelData.radius/2
                                color: Qt.alpha(root.accent, root.skin.name === modelData.name ? 0.24 : over.hovered ? 0.12 : 0.04)
                                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Config.options.settings.panelTheme = modelData.name }
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 8
                                    Rectangle { implicitWidth: 18; implicitHeight: 18; radius: 9; color: modelData.a ?? Appearance.colors.colPrimary }
                                    Rectangle { implicitWidth: 18; implicitHeight: 18; radius: 9; color: modelData.b ?? Appearance.colors.colTertiary }
                                    Text { Layout.fillWidth: true; text: modelData.name; color: root.ink }
                                    MaterialSymbol { text: modelData.rail ? "view_sidebar" : "view_day"; color: root.muted; iconSize: 18 }
                                }
                            }
                        }
                        Text { text: Translation.tr("Card animation"); color: root.ink; font.bold: true; Layout.topMargin: 6 }
                        ComboBox {
                            Layout.fillWidth: true
                            model: ["Rise","Float","Glide","Bloom","Fade","Off"]
                            currentIndex: model.indexOf(Config.options.settings.cardMotion)
                            onActivated: Config.options.settings.cardMotion = currentText
                        }
                    }
                }
            }
            DashboardHeaderAction {
                theme: root

                symbol: "notifications"
                onClicked: GlobalStates.openIsland("notifications")
                Rectangle { visible: Notifications.unread > 0; x: 26; y: 6; width: 8; height: 8; radius: 4; color: root.accent }
            }
        }
        Rectangle {
            visible: !root.rail && (root.currentPage !== root.homePage || root.profile)
            Layout.fillWidth: true; implicitHeight: 52
            radius: root.skin.radius
            color: Qt.alpha(root.ink,0.055)
            border.color: Qt.alpha(root.accent,0.18)
            RowLayout {
                anchors.fill: parent; anchors.margins: 5; spacing: 3
                DashboardNavItem { theme: root; page: root.homePage; label: Translation.tr("Home"); symbol: "home" }
                DashboardNavItem { theme: root; page: root.wallpapersPage; label: Translation.tr("Wallpapers"); symbol: "wallpaper" }
                Rectangle { implicitWidth: 1; implicitHeight: 22; color: Qt.alpha(root.ink,0.18) }
                Repeater {
                    model: root.sections
                    delegate: DashboardNavItem {
                        required property var modelData
                        theme: root; page: root.settingsPage; label: modelData.label
                        symbol: modelData.icon; group: modelData.group ?? modelData.label
                    }
                }
            }
        }
        Loader {
            id: homeLoader
            Layout.fillWidth: true; Layout.fillHeight: true
            active: root.currentPage === root.homePage; visible: active
            sourceComponent: root.emberHome ? ember : root.profile || root.skin.name === "Classic" ? oldHome : studioHome
            Component {
                id: ember
                Item {
                    readonly property bool typing: false
                    function cycle(back) { dashboard.cycle(back) }
                    EmberDashboard {
                        id: dashboard
                        pager: root
                        transformOrigin: Item.TopLeft
                        scale: Math.min(1, parent.width/1100, parent.height/690)
                        width: parent.width/scale
                        height: parent.height/scale
                    }
                }
            }
            Component { id: studioHome; DashboardStudio { pager: root } }
            Component { id: oldHome; DashboardHomePage { pager: root; staggerMs: root.staggerMs } }
        }
        Loader {
            id: wallpapersLoader
            Layout.fillWidth: true; Layout.fillHeight: true
            active: root.currentPage === root.wallpapersPage; visible: active
            sourceComponent: DashboardWallpapersPage { pager: root; staggerMs: root.staggerMs }
        }
        Loader {
            id: settingsLoader
            Layout.fillWidth: true; Layout.fillHeight: true
            active: root.currentPage === root.settingsPage; visible: active
            sourceComponent: DashboardSettingsPage { pager: root; staggerMs: root.staggerMs }
        }
    }
}
