import qs.modules.common.widgets
import qs.modules.common.models.quickToggles
import qs.modules.jangir.sidebarRight.quickToggles
import QtQuick

QuickToggleButton {
    property CloudflareWarpToggle warp: CloudflareWarpToggle {}
    toggled: warp.toggled
    enabled: warp.available
    buttonIcon: warp.icon
    onClicked: warp.mainAction()
    StyledToolTip { text: warp.tooltipText }
}
