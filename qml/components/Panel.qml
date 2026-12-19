import QtQuick
import "../themes"

Rectangle {
    color: T.panel
    border.color: T.line
    radius: 13
    Rectangle {
        z: -1
        x: 1
        y: 3
        width: parent.width - 2
        height: parent.height
        color: "#13000000"
        radius: parent.radius
    }
}
