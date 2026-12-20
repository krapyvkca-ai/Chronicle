import QtQuick
import QtQuick.Controls
import "../themes"

TextField {
    id: field
    implicitHeight: 34
    color: T.text
    placeholderTextColor: T.sub
    leftPadding: 11
    rightPadding: 10
    selectByMouse: true
    font.pixelSize: 13 + Config.data.textSize
    background: Rectangle {
        radius: 8
        color: T.canvas
        border.color: field.activeFocus ? T.accent : T.line
    }
}
