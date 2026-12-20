import QtQuick
import "../themes"

Text {
    color: T.text
    font.pixelSize: 14 + Config.data.textSize
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    renderType: Config.data.mode === "Quality" ? Text.QtRendering : Text.NativeRendering
}
