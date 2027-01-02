import qs
import qs.services

QuickToggleModel {
    name: "WARP"
    icon: "cloud_lock"
    toggled: WarpState.online
    available: !WarpState.busy && WarpState.report !== ""
    statusText: WarpState.label
    tooltipText: WarpState.failure || "Cloudflare WARP · " + WarpState.label
    mainAction: () => WarpState.activate(false)
}
