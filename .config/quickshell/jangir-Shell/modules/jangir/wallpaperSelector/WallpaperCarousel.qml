import qs
import qs.services
import qs.modules.common
import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: deck
    signal browse()
    readonly property string mode: Config.options.wallpaperSelector.pickerStyle
    readonly property bool cover: mode === "Coverflow"
    readonly property bool fan: mode === "Fan"
    readonly property bool cinema: mode === "Cinema"
    readonly property bool ribbon: mode === "Ribbon"
    readonly property bool stack: mode === "Stack"
    focus: true
    readonly property var paths: Wallpapers.wallpapers.filter(p => /\.(png|jpe?g|webp|avif|bmp|svg)$/i.test(p))
    readonly property int count: paths.length
    property int position: 0
    property real offset: position
    property bool ready: false
    Behavior on offset {
        enabled: deck.ready
        NumberAnimation { duration: 230; easing.type: Easing.OutCubic }
    }
    function reset() {
        ready = false
        position = Math.max(0, paths.indexOf(Config.options.background.wallpaperPath))
        ready = true
    }
    onPathsChanged: reset()
    Component.onCompleted: {
        Wallpapers.searchQuery = ""
        Wallpapers.setDirectory(Directories.pictures + "/Wallpapers")
        reset()
        forceActiveFocus()
    }
    readonly property int selected: count ? ((position % count) + count) % count : 0
    function close() { GlobalStates.wallpaperSelectorOpen = false }
    function choose() {
        if (!count) return
        const path = paths[selected]
        if (GlobalStates.wallpaperSelectorTarget === "lockWall") {
            Config.options.background.lockWall = path
            GlobalStates.wallpaperSelectorTarget = "wallpaper"
        } else {
            Wallpapers.select(path, Appearance.m3colors.darkmode)
        }
        close()
    }
    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Escape: close(); break
        case Qt.Key_G: browse(); break
        case Qt.Key_Left: case Qt.Key_Up: position--; break
        case Qt.Key_Right: case Qt.Key_Down: position++; break
        case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: choose(); break
        default: return
        }
        event.accepted = true
    }
    Image {
        id: backdrop
        anchors.fill: parent
        source: deck.count ? "file://" + deck.paths[deck.selected] : ""
        sourceSize.width: deck.width
        asynchronous: true
        retainWhileLoading: true
        fillMode: Image.PreserveAspectCrop
    }
    FastBlur {
        anchors.fill: parent
        visible: deck.cover
        source: backdrop
        radius: 54
    }
    Rectangle { anchors.fill: parent; visible: deck.cover; color: "#650d0e17" }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? deck.browse() : deck.close()
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta && !cooldown.running) {
                deck.position += delta > 0 ? -1 : 1
                cooldown.start()
            }
        }
        Timer { id: cooldown; interval: 95 }
    }
    Rectangle {
        id: strip
        y: deck.ribbon ? parent.height-height-38 : (parent.height-height)/2
        width: parent.width
        readonly property real step: Math.min(width / 5, deck.height * 0.353)
        height: step * (deck.ribbon ? 0.72 : 1.74)
        color: deck.mode === "Classic" ? "#b015141b" : deck.ribbon ? "#9a0b0c16" : "transparent"
        border.color: deck.mode === "Classic" ? "#26ffffff" : "transparent"
        Text {
            anchors.centerIn: parent
            visible: !deck.count
            color: "white"
            text: "No images in Wallpapers · Press G to browse"
        }
        Repeater {
            model: deck.paths
            delegate: Rectangle {
                id: card
                required property int index
                required property string modelData
                readonly property real distance: index - deck.offset
                readonly property real slot: deck.count < 5 ? index - deck.selected :
                    distance - deck.count * Math.round(distance / deck.count)
                readonly property real emphasis: Math.max(0, 1 - Math.abs(slot))
                visible: Math.abs(slot) < (deck.cover ? 5 : 3)
                readonly property real side: Math.max(-1,Math.min(1,slot))
                readonly property real depth: Math.abs(slot)
                z: 4-depth
                width: strip.step * (deck.cover ? 1.9 : deck.cinema ? 2.48 : deck.stack ? 1.48 : deck.ribbon ? 0.96 : 0.9)
                height: strip.step * (deck.cover ? 1.069 : deck.cinema ? 1.40 : deck.ribbon ? 0.54 : deck.stack ? 1.46 : 1.54)
                x: (strip.width-width)/2 + strip.step * (deck.cover ? side*0.73+slot*0.43 : deck.stack ? side*0.61+slot*0.29 :
                    deck.cinema ? side*0.84+slot*0.93 : deck.fan ? slot*0.72 : slot)
                y: (strip.height-height)/2 + strip.step * (deck.fan ? depth*depth*0.075-0.09 :
                    deck.ribbon ? -0.09*emphasis : deck.stack ? depth*0.045 : 0)
                transform: Rotation {
                    axis { x: 0; y: 1; z: 0 }
                    origin.x: card.width/2; origin.y: card.height/2
                    angle: deck.cover ? -card.side * 58 : 0
                }
                scale: deck.cover ? Math.max(0.4, 1-depth*0.14) : deck.stack ? 1-depth*0.11 : 0.83+0.17*emphasis
                rotation: deck.fan ? slot*12 : deck.stack ? slot*4 : deck.mode === "Classic" ? side*8 : 0
                opacity: deck.cover ? Math.max(0,1-depth*0.2) : deck.cinema || deck.stack ? Math.max(0,1-depth*0.29) : 1
                radius: Math.min(width,height)*(deck.ribbon ? 0.13 : 0.045)
                color: "#25242c"
                Rectangle {
                    anchors.fill: parent; anchors.margins: -10
                    visible: deck.cover && card.index === deck.selected
                    radius: card.radius+10
                    color: "#49ffb3a4"
                }
                Image {
                    anchors.fill: parent
                    source: card.visible ? "file://" + card.modelData : ""
                    sourceSize.height: Math.round(card.height)
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    layer.enabled: true
                    layer.effect: OpacityMask {
                        maskSource: Rectangle { width: card.width; height: card.height; radius: card.radius }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: card.radius
                    color: "transparent"
                    border.width: 2
                    border.color: deck.cover && card.index === deck.selected ? "#ffb3a4" : Qt.rgba(1,1,1, touch.containsMouse ? 0.75 : 0.12 + card.emphasis * 0.39)
                }
                Rectangle {
                    visible: deck.cover && card.modelData === Config.options.background.wallpaperPath
                    anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 15
                    width: 76; height: 26; radius: 13; color: "#74d9c6"
                    Text { anchors.centerIn: parent; text: "Current"; font.bold: true; color: "#102625" }
                }
                MouseArea {
                    id: touch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (card.index === deck.selected) deck.choose()
                        else deck.position += Math.round(card.slot)
                    }
                }
            }
        }
    }
}
