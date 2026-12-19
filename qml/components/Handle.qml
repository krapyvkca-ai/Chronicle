import QtQuick
import QtQuick.Controls
import "../themes"

Item {
    property bool vertical: false
    implicitHeight: 12
    implicitWidth: 12
    Rectangle {
        anchors.centerIn: parent
        radius: 2
        width: parent.vertical ? 36 : 3
        height: parent.vertical ? 3 : 36
        color: parent.SplitHandle.hovered || parent.SplitHandle.pressed ? T.accent : T.line
        Behavior on color { ColorAnimation { duration: T.ms } }
    }
}
