import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"
import "../components"

SplitView {
    id: changesPage
    handle: Handle {}
    Panel {
        SplitView.minimumWidth: 274
        SplitView.preferredWidth: Math.max(326, changesPage.width*0.34)
        SplitView.maximumWidth: changesPage.width * 0.57
        ColumnLayout {
            anchors { fill: parent; margins: 15 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                LabelText { text: "Changes"; font { pixelSize: 18; weight: Font.DemiBold } Layout.fillWidth: true }
                Stats { files: Store.changes }
            }
            FileList {
                Layout.fillHeight: true
                Layout.fillWidth: true
                working: true
                LabelText { visible: !Store.dirty; text: "Working tree clean"; color: T.green; anchors.centerIn: parent }
            }
            Rule { Layout.fillWidth: true }
            LabelText { text: "Commit message"; font { weight: Font.DemiBold; pixelSize: 13 } Layout.topMargin: 6 }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 100
                TextArea {
                    id: message
                    text: Store.draft
                    onTextChanged: Store.draft = text
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    color: T.text
                    padding: 11
                    font.pixelSize: 14
                    placeholderText: "Describe the staged changes…"
                    placeholderTextColor: T.sub
                    background: Rectangle { radius: 8; color: T.canvas; border.color: message.activeFocus ? T.accent : T.line }
                }
            }
            ActionButton {
                primary: true
                text: "Commit staged  (" + Store.staged + ")"
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                enabled: Store.staged && Store.draft.trim() && !Store.busy
                onClicked: Store.confirm("Create commit?", "Commit all staged changes to "
                         + (Store.repo.branch || "detached HEAD") + "?\n\n" + Store.draft, "commit", Store.draft)
            }
        }
    }
    PatchViewer { working: true; SplitView.fillWidth: true }
}
