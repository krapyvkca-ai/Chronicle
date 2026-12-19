import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../themes"

ListView {
    id: list
    property bool working: false
    property int chosen: working ? Store.workIndex : Store.fileIndex
    clip: true
    model: working ? Store.changes : Store.files
    ScrollBar.vertical: ScrollBar {}
    spacing: 2
    delegate: Column {
        id: entry
        required property int index
        required property var modelData
        property bool staged: modelData.area === "staged"
        property bool chosen: list.chosen === index
        width: ListView.view.width
        LabelText {
            visible: list.working && (entry.index === 0 || Store.changes[entry.index-1]?.group !== entry.modelData.group)
            leftPadding: 10
            height: 38
            text: entry.modelData.group.charAt(0).toUpperCase() + entry.modelData.group.slice(1)
                  + "   " + Store.changes.filter(f => f.group === entry.modelData.group).length
            font { weight: Font.DemiBold; pixelSize: 13 }
            color: T.sub
        }
        Rectangle {
            color: entry.chosen ? T.tint : hover.containsMouse ? T.hover : "transparent"
            radius: 7
            width: parent.width - 5
            height: list.working ? 40 : 34
            Behavior on color { ColorAnimation { duration: T.ms } }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Store.request(list.working ? "working" : "diff", entry.index)
                ToolTip.visible: containsMouse && path.truncated
                ToolTip.text: entry.modelData.label
                ToolTip.delay: 500
            }
            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
                spacing: 9
                LabelText {
                    text: entry.modelData.code
                    color: text === "D" || text === "U" ? T.red : text === "M" ? T.gold : T.green
                    font { pixelSize: 12; family: T.mono; bold: true }
                }
                LabelText {
                    id: path
                    text: entry.modelData.label
                    Layout.fillWidth: true
                    font.pixelSize: 13
                    elide: Text.ElideMiddle
                    color: entry.chosen ? T.accent : T.text
                }
                Stats { files: [entry.modelData]; visible: parent.width > 250 && entry.modelData.code !== "?" }
                ActionButton {
                    visible: list.working
                    symbol: entry.staged ? "minus" : "add"
                    tip: entry.staged ? "Unstage file" : "Stage file"
                    enabled: !Store.busy
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    onClicked: Store.toggleFile(entry.index)
                }
            }
        }
    }
}
