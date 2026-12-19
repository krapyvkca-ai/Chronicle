import QtQuick

Item {
    id: glyph
    property string name
    implicitWidth: 18
    implicitHeight: 18
    Image {
        anchors.fill: parent
        source: glyph.name ? "../../assets/icons/" + glyph.name + ".svg" : ""
        sourceSize: Qt.size(48,48)
        fillMode: Image.PreserveAspectFit
    }
}
