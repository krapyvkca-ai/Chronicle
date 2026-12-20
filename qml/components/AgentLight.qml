import QtQuick
import "../themes"

Rectangle {
    id: dot
    property string status
    implicitWidth: 8
    implicitHeight: 8
    radius: 4
    color: Hub.ink(status)
    Behavior on color { ColorAnimation { duration: Hub.pulse ? T.ms : 0 } }
    SequentialAnimation on opacity {
        running: dot.visible && Hub.pulse && T.animate && dot.status === "Working"
        loops: Animation.Infinite
        NumberAnimation { to: 0.36; duration: T.breath; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: T.breath; easing.type: Easing.InOutSine }
        onRunningChanged: if (!running) dot.opacity = 1
    }
}
