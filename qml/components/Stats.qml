import QtQuick
import "../themes"

Row {
    property var files: []
    spacing: 10
    LabelText {
        color: T.green
        font { family: T.mono; pixelSize: 12; bold: true }
        text: "+" + files.reduce((a, b) => a + b.added, 0)
    }
    LabelText {
        color: T.red
        font { family: T.mono; pixelSize: 12; bold: true }
        text: "−" + files.reduce((a, b) => a + b.removed, 0)
    }
}
