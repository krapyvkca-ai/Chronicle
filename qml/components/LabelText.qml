import QtQuick
import "../themes"

Text {
    color: T.text
    font.pixelSize: 14
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
