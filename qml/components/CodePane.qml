import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

Panel {
    id: pane
    property string title
    property alias text: editor.text
    property alias readOnly: editor.readOnly
    property color ink: T.accent
    function showRange(start,end) {
        editor.forceActiveFocus()
        editor.select(start,end)
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 9
        spacing: 6
        LabelText { text: pane.title; color: pane.ink; Layout.fillWidth: true; font.weight: Font.DemiBold }
        Rule { Layout.fillWidth: true }
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            TextArea {
                id: editor
                readOnly: true
                selectByMouse: true
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.NoWrap
                font.family: T.mono
                font.pixelSize: 13 + Config.data.textSize
                color: T.text
                background: Rectangle { color: T.canvas; radius: 6 }
            }
        }
    }
}
