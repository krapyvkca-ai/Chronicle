import QtQuick
import QtQuick.Controls
import "../themes"

Popup {
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: T.fast } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: T.fast } }
    id: menu
    property var actions: []
    signal picked(string action)
    width: 198
    padding: 6
    background: Panel {}
    contentItem: Column {
        spacing: 2
        Repeater {
            model: menu.actions
            ActionButton {
                required property string modelData
                width: parent.width
                text: modelData
                quiet: true
                onClicked: { menu.close(); menu.picked(modelData) }
            }
        }
    }
}
