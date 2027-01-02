import QtQuick
import qs.modules.common.widgets

MouseArea {
    required property var frame
    id: handle
    property bool resize: false
    enabled: !frame.locked && frame.progress > 0.98
    preventStealing: true
    cursorShape: resize ? Qt.SizeFDiagCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    onPressed: mouse => frame.begin(handle.mapToItem(null,mouse.x,mouse.y),resize)
    onPositionChanged: mouse => { if (pressed) frame.updateDrag(handle.mapToItem(null,mouse.x,mouse.y)) }
    onReleased: frame.finish(true)
    onCanceled: frame.finish(false)
}
