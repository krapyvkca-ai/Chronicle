import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"
import "../components"

ColumnLayout {
    id: history
    spacing: 12
    property bool overview: Store.page === "Overview"
    RowLayout {
        Layout.fillWidth: true
        visible: history.overview
        spacing: 12
        Repeater {
            model: [
                ["Changes", Store.dirty, "changes", "Changes"],
                ["Branches", Store.local.length, "branch", "Branches"],
                ["Tags", Store.refs.filter(r => r.kind === "tags").length, "tag", "Branches"],
                ["Commits", Store.graph.nodes.length + (Store.repo.more ? "+" : ""), "history", "History"]
            ]
            Panel {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 54
                color: hover.containsMouse ? T.surface : T.panel
                RowLayout {
                    anchors { fill: parent; margins: 15 }
                    spacing: 10
                    Glyph { name: modelData[2] }
                    LabelText { text: modelData[0]; color: T.sub; Layout.fillWidth: true; font.pixelSize: 13 }
                    LabelText { text: modelData[1]; font { pixelSize: 18; weight: Font.DemiBold } }
                }
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Store.go(modelData[3]) }
            }
        }
    }
    HistoryTools { visible: !history.overview; Layout.fillWidth: true }
    SplitView {
        Layout.fillHeight: true
        Layout.fillWidth: true
        orientation: Qt.Vertical
        handle: Handle { vertical: true }
        Timeline {
            id: graph
            SplitView.minimumHeight: 176
            SplitView.preferredHeight: parent.height * 0.49
        }
        SplitView {
            id: inspector
            SplitView.fillHeight: true
            SplitView.minimumHeight: 220
            handle: Handle {}
            CommitDetails {
                SplitView.preferredWidth: Math.max(305, inspector.width*0.325)
                SplitView.minimumWidth: 272
                SplitView.maximumWidth: inspector.width * 0.6
            }
            PatchViewer { SplitView.fillWidth: true; SplitView.minimumWidth: 250 }
            Connections { target: Store; function onShowDetailsChanged() { reveal.restart() } }
            NumberAnimation { id: reveal; target: inspector; property: "opacity"; duration: T.graphMs; easing.type: T.curve; from: 0.55; to: 1 }
        }
    }
}
