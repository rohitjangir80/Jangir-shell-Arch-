pragma ComponentBehavior: Bound

import qs.modules.common.widgets
import qs.services
import qs.modules.common
import QtQuick
import Quickshell

StyledListView { // Scrollable window
    id: root
    property bool popup: false

    spacing: Config.options.island.notificationStyle === "timeline" ? 0
        : Config.options.island.notificationStyle === "compact" ? 2
        : popup ? 10 : Config.options.island.notificationStyle === "ticket" ? 7 : 3
    popin: !popup

    model: ScriptModel {
        values: root.popup ? Notifications.popupAppNameList : Notifications.appNameList
    }
    delegate: NotificationGroup {
        required property int index
        required property var modelData
        popup: root.popup
        width: ListView.view.width // https://doc.qt.io/qt-6/qml-qtquick-listview.html
        notificationGroup: popup ? 
            Notifications.popupGroupsByAppName[modelData] :
            Notifications.groupsByAppName[modelData]
    }
}
