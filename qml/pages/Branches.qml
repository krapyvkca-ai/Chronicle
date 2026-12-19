import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"
import "../components"

Panel {
    ColumnLayout {
        anchors { fill: parent; margins: 20 }
        spacing: 12
        LabelText { text: "Branches & tags"; font { pixelSize: 20; weight: Font.Bold } }
        ListView {
            id: refs
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: Store.refs
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                required property var modelData
                property bool local: modelData.kind === "heads"
                property bool current: local && modelData.name === Store.repo.branch
                width: ListView.view.width - 8
                height: 62
                radius: 8
                color: current ? T.tint : "transparent"
                RowLayout {
                    anchors { fill: parent; margins: 13 }
                    spacing: 16
                    Glyph { name: modelData.kind === "tags" ? "tag" : "branch" }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        LabelText {
                            Layout.fillWidth: true
                            text: modelData.name + (current ? "    ·    HEAD" : "")
                            color: current ? T.accent : T.text
                            font.weight: Font.DemiBold
                        }
                        LabelText { Layout.fillWidth: true; text: modelData.title; color: T.sub; font.pixelSize: 12 }
                    }
                    LabelText { color: T.sub; text: local ? "Local" : modelData.kind === "tags" ? "Tag" : "Remote"; font.pixelSize: 12 }
                    ActionButton { text: modelData.oid.slice(0,8); symbol: "history"; quiet: true; tip: "Show commit"; onClicked: Store.jump(modelData.oid) }
                    ActionButton {
                        visible: local
                        enabled: !current && !Store.busy
                        text: current ? "Active" : "Switch"
                        Layout.preferredWidth: 84
                        onClicked: Store.confirm("Switch branch?", "Switch to " + modelData.name + "?"
                                      + (!Store.repo.branch ? "\n\nDetached commits can become unreachable. Create a branch first to keep them." : "")
                                      + (Store.dirty ? "\n\nLocal changes may carry over. Git will refuse conflicting changes." : ""),
                                      "switch", modelData.name)
                    }
                }
            }
            LabelText { visible: !Store.refs.length; anchors.centerIn: parent; text: "Create your first commit to see branches."; color: T.sub }
        }
    }
}
