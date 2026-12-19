import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../themes"

ColumnLayout {
    id: machine
    spacing: 12
    property bool comparing: false
    Connections {
        target: Store
        function onBlobChanged() { machine.comparing = false }
        function onHistoricalPatchChanged() { if (Store.task === "compareFile") machine.comparing = true }
    }
    RowLayout {
        ActionButton { symbol: "back"; tip: "Back to history"; onClicked: Store.go("History") }
        LabelText { text: "Time Machine"; font { pixelSize: 19; weight: Font.Bold } }
        LabelText { text: Store.tree.commit?.slice(0,8) || ""; color: T.accent; font.family: T.mono; Layout.fillWidth: true }
        ActionButton {
            text: machine.comparing ? "Show file" : "Compare"
            enabled: Store.blob.text !== undefined
            onClicked: if (machine.comparing) machine.comparing = false; else Store.request("compareFile")
        }
        ActionButton { text: "Export file"; enabled: !!Store.blob.name; onClicked: Store.exportFolder(false) }
        ActionButton { text: "Export ZIP"; primary: true; onClicked: Store.exportFolder(true) }
    }
    SplitView {
        Layout.fillHeight: true
        Layout.fillWidth: true
        handle: Handle {}
        Panel {
            SplitView.preferredWidth: 288
            SplitView.minimumWidth: 180
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 11
                RowLayout {
                    ActionButton { quiet: true; text: "↑"; enabled: !!Store.tree.path; onClicked: Store.request("folder",-1) }
                    LabelText { Layout.fillWidth: true; text: Store.tree.path || "/"; elide: Text.ElideLeft; font.family: T.mono }
                }
                Rule { Layout.fillWidth: true }
                ListView {
                    id: files
                    clip: true
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: Store.tree.entries || []
                    ScrollBar.vertical: ScrollBar {}
                    delegate: ItemDelegate {
                        required property int index
                        required property var modelData
                        width: files.width - 5
                        height: 38
                        background: Rectangle { radius: 6; color: Store.blob.name === modelData.name ? T.tint : parent.hovered ? T.hover : "transparent" }
                        contentItem: RowLayout {
                            spacing: 8
                            Glyph { name: modelData.folder ? "folder" : "file" }
                            LabelText { text: modelData.name; Layout.fillWidth: true; elide: Text.ElideMiddle }
                        }
                        onClicked: Store.request(modelData.folder ? "folder" : "blob",index)
                    }
                }
            }
        }
        CodePane {
            SplitView.fillWidth: true
            SplitView.minimumWidth: 295
            title: (Store.blob.name || "Choose a file") + (machine.comparing ? "    ·    Snapshot → working copy" : "    ·    Read only")
            text: machine.comparing ? Store.historicalPatch.map(row => (row[0] === "@" ? "" : row[0]) + row[3]).join("\n") || "No differences" :
                  Store.blob.note || Store.blob.text || ""
        }
    }
}
