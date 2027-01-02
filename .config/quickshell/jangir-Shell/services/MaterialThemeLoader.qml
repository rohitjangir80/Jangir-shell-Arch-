pragma Singleton
pragma ComponentBehavior: Bound

import qs
import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Automatically reloads generated material colors.
 * It is necessary to run reapplyTheme() on startup because Singletons are lazily loaded.
 */
Singleton {
    id: root
    property string filePath: Directories.generatedMaterialThemePath

    function reapplyTheme() {
        themeFileView.reload()
    }

    function applyColors(fileContent) {
        let json
        try {
            json = JSON.parse(fileContent)
        } catch (error) {
            retryRead()
            return
        }
        if (!json || typeof json.background !== "string") {
            retryRead()
            return
        }
        delayedFileRead.stop()
        retries = 0
        for (const key in json) {
            if (json.hasOwnProperty(key)) {
                // Convert snake_case to CamelCase
                const camelCaseKey = key.replace(/_([a-z])/g, (g) => g[1].toUpperCase())
                const m3Key = `m3${camelCaseKey}`
                Appearance.m3colors[m3Key] = json[key]
            }
        }
        Appearance.m3colors.darkmode = (Appearance.m3colors.m3background.hslLightness < 0.5)
        // Custom window border colors are stored as palette roles, so they
        // have to be pushed to Hyprland again whenever the palette changes.
        HyprlandConfig.applyBorderColors()
    }

    function resetFilePathNextTime() {
        resetFilePathNextWallpaperChange.enabled = true
    }

    function useLockTheme() {
        root.filePath = ""
        root.filePath = Directories.generatedLockMaterialThemePath
    }

    function useLiveTheme() {
        root.filePath = ""
        root.filePath = Directories.generatedMaterialThemePath
    }

    Connections {
        id: resetFilePathNextWallpaperChange
        enabled: false
        target: Config.options.background
        function onWallpaperPathChanged() {
            root.filePath = ""
            root.filePath = Directories.generatedMaterialThemePath
            resetFilePathNextWallpaperChange.enabled = false
        }
    }

    // Matugen can replace the palette while the watcher is reading it.
    // Keep the last good colors until the replacement has finished loading.
    property int retries: 0
    function retryRead() {
        if (!filePath) return
        if (retries >= 3) {
            console.warn("Could not load palette", filePath)
            resetFilePathNextTime()
            return
        }
        retries++
        delayedFileRead.restart()
    }

    Timer {
        id: delayedFileRead
        interval: Math.max(100, Config.options?.hacks?.arbitraryRaceConditionDelay ?? 100)
        onTriggered: themeFileView.reload()
    }

    FileView {
        id: themeFileView
        path: root.filePath ? Qt.resolvedUrl(root.filePath) : ""
        watchChanges: true
        printErrors: false
        onPathChanged: {
            delayedFileRead.stop()
            root.retries = 0
        }
        onFileChanged: {
            root.retries = 0
            delayedFileRead.restart()
        }
        onLoaded: root.applyColors(text())
        onLoadFailed: root.retryRead()
    }
}
