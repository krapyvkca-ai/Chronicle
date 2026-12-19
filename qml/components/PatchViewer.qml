import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

Panel {
    id: viewer
    property bool working: false
    property var file: working ? Store.changes[Store.workIndex] : Store.files[Store.fileIndex]
    property var lines: working ? Store.workingPatch : Store.patch
    property int widest: lines.reduce((m, line) => Math.max(m, line[3].length), 0)
    property bool untracked: file?.code === "?"
    property var totals: untracked ? [{added:lines.filter(l => l[0] === "+").length, removed:0}] : file ? [file] : []
    RowLayout {
        id: header
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16; topMargin: 0 }
        height: 50
        spacing: 10
        Glyph { name: "code" }
        LabelText {
            Layout.fillWidth: true
            elide: Text.ElideMiddle
            text: viewer.file?.path || "Diff"
            font { pixelSize: 13; weight: Font.DemiBold }
        }
        Stats { visible: !!viewer.file; files: viewer.totals }
    }
    Rule { y: header.height; width: parent.width }
    ListView {
        id: code
        anchors { fill: parent; topMargin: 52; leftMargin: 1; rightMargin: 1; bottomMargin: 10 }
        clip: true
        model: viewer.lines
        contentWidth: Math.max(width, viewer.widest * metrics.averageCharacterWidth + 160)
        flickableDirection: Flickable.AutoFlickDirection
        boundsBehavior: Flickable.StopAtBounds
        onModelChanged: { contentX = 0; positionViewAtBeginning() }
        ScrollBar.vertical: ScrollBar {}
        ScrollBar.horizontal: ScrollBar {}
        FontMetrics { id: metrics; font.family: T.mono; font.pixelSize: 13 }
        delegate: Rectangle {
            id: row
            required property var modelData
            property string mark: modelData[0]
            property color ink: mark === "+" ? T.green : mark === "-" ? T.red : mark === "@" ? T.accent : T.text
            height: mark === "@" ? 30 : 23
            width: code.contentWidth
            color: mark === " " ? "transparent" : T.alpha(ink, 0.095)
            Row {
                anchors.verticalCenter: parent.verticalCenter
                LabelText { width: 47; text: row.modelData[1]; font.family: T.mono; font.pixelSize: 11; color: T.sub; horizontalAlignment: Text.AlignRight }
                LabelText { width: 47; text: row.modelData[2]; font.family: T.mono; font.pixelSize: 11; color: T.sub; horizontalAlignment: Text.AlignRight }
                LabelText { width: 34; text: row.mark === "@" ? "" : row.mark; font: metrics.font; color: row.ink; horizontalAlignment: Text.AlignHCenter }
                LabelText { text: row.modelData[3]; font: metrics.font; color: row.ink }
            }
        }
    }
    LabelText {
        visible: !viewer.lines.length
        text: viewer.file ? "No textual changes" : "Select a file to view its diff"
        color: T.sub
        anchors.centerIn: parent
    }
}
