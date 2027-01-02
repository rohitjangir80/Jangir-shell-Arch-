//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QT_LOGGING_RULES=qt.text.font.db.info=false
// Remove two slashes below and adjust the value to change the UI scale
////@ pragma Env QT_SCALE_FACTOR=1
import "modules/common"
import "services"
import "modules/island"
import "panelFamilies"
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

ShellRoot {
    id: root

    IpcHandler {
        target: "desktop"
        function toggleBar(): void { GlobalStates.islandVisible = !GlobalStates.islandVisible }
        function toggleTheme(): void {
            Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--mode",
                Appearance.m3colors.darkmode ? "light" : "dark", "--noswitch"])
        }
    }

    ReloadPopup {}
    AppLauncher {}

    LazyLoader {
        active: Config.ready && GlobalStates.islandActive
        // The Wayland namespace is assigned when a surface is created.
        component: Config.options.island.panelBlur ? frostedIsland : clearIsland
        Component { id: clearIsland; IslandPanel {} }
        Component { id: frostedIsland; IslandPanel { WlrLayershell.namespace: "jangir-Shell-island-frost" } }
    }

    Process {
        id: autostartProc
        command: ["python3", `${Directories.scriptPath}/hyprland/autostart.py`]
    }

    Connections {
        target: Config
        function onReadyChanged() {
            if (!Config.ready) return

            if (WM.compositor === "niri") {
                Config.options.background.lockWall = ""
                Config.options.overview.enable = false
            }

            if (Config.options.hyprland.autostartApps.enable &&
                Config.options.hyprland.autostartApps.apps.length > 0) {
                autostartProc.running = true
            }
        }
    }

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        Hyprsunset.load()
        FirstRunExperience.load()
        ConflictKiller.load()
        Cliphist.refresh()
        Wallpapers.load()
    }

    // Leave the first frames available for the desktop and island.
    Timer {
        interval: 750
        running: Config.ready
        repeat: false
        onTriggered: {
            Football.load()
            Updates.load()
            LyricsService.restartLyrics()
        }
    }
    
    PanelFamilyLoader {
        identifier: "jangir-Shell"
        component: JangirFamily {}
    }

    component PanelFamilyLoader: LazyLoader {
        required property string identifier
        active: Config.ready && Config.options.panelFamily === identifier
    }
}