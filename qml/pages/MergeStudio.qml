import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../themes"
import "../components"

ColumnLayout {
    id: studio
    property var view: Store.conflict.view || ({})
    property int position: 0
    property var blocks: parse(result.text)
    spacing: 10
    Binding { target: Store; property: "editingMerge"; value: result.text !== (studio.view.result || "") }
    function parse(text) {
        let re = /^<<<<<<< [^\n]*\n([\s\S]*?)^=======\n([\s\S]*?)^>>>>>>> [^\n]*(?:\n|$)/gm
        let found = [], m
        while ((m = re.exec(text)) !== null)
            found.push({start:m.index, end:re.lastIndex, local:m[1].split(/^\|{7} [^\n]*\n/m)[0], incoming:m[2]})
        return found
    }
    function use(which) {
        let b = blocks[position]
        if (!b) return
        result.text = result.text.slice(0,b.start) + b[which] + result.text.slice(b.end)
        position = 0
    }
    Connections {
        target: Store
        function onConflictChanged() {
            result.text = Store.conflict.view?.result || ""
            studio.position = 0
        }
    }
    RowLayout {
        LabelText { text: "Merge Studio"; font { pixelSize: 21; weight: Font.Bold } }
        LabelText { text: Store.conflicts.length + (Store.conflicts.length === 1 ? " unresolved file" : " unresolved files"); Layout.fillWidth: true; color: T.sub }
        ActionButton {
            visible: Store.operation === "Merge"
            text: "Abort merge"
            onClicked: Store.confirm("Abort merge?", "Git will try to restore the pre-merge state. Edits made during resolution can be lost. Back them up before continuing.", "abort", "")
        }
        ActionButton {
            visible: Store.operation === "Merge"
            text: "Finish merge"
            primary: true
            enabled: !Store.conflicts.length
            onClicked: Store.confirm("Finish merge?", "Commit all staged resolutions using the Git merge message?", "finish", "")
        }
    }
    ListView {
        visible: count > 0
        Layout.fillWidth: true
        Layout.preferredHeight: 44
        clip: true
        orientation: ListView.Horizontal
        spacing: 8
        model: Store.conflicts
        ScrollBar.horizontal: ScrollBar {}
        delegate: ActionButton {
            required property var modelData
            property int idx: Store.changes.findIndex(f => f.code === "U" && f.path === modelData.path)
            text: modelData.path
            active: idx === Store.conflict.index
            onClicked: {
                if (result.text !== (studio.view.result || ""))
                    Store.confirm("Discard editor draft?", "Loading another file clears unsaved editor text.", "conflict", idx)
                else Store.request("conflict", idx)
            }
        }
    }
    Panel {
        visible: !studio.view.result
        Layout.fillHeight: true
        Layout.fillWidth: true
        LabelText {
            anchors.centerIn: parent
            text: Store.conflicts.length ? "Select a file to review its three versions." :
                  Store.operation === "Merge" ? "All conflicts staged. Review Changes before finishing." : "No unresolved conflicts"
            color: T.sub
        }
    }
    RowLayout {
        visible: !!studio.view.result
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 9
        Repeater {
            model: ["Base","Local","Incoming"]
            CodePane {
                required property string modelData
                required property int index
                title: index === 0 && studio.view.addedBoth ? "No base · Both added" : modelData
                ink: [T.sub,T.accent,T.green][index]
                text: studio.view[modelData.toLowerCase()] || ""
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                Layout.preferredHeight: 1
            }
        }
    }
    RowLayout {
        visible: !!studio.view.result
        LabelText { text: studio.blocks.length + (studio.blocks.length === 1 ? " block left" : " blocks left"); Layout.fillWidth: true; color: T.sub }
        ActionButton {
            text: "Next block"
            enabled: studio.blocks.length > 0
            onClicked: {
                studio.position = (studio.position + 1) % studio.blocks.length
                let b = studio.blocks[studio.position]
                result.showRange(b.start,b.end)
            }
        }
        ActionButton {
            text: "Discard"
            visible: Store.editingMerge
            onClicked: Store.confirm("Discard editor draft?", "Reload the working file and discard the unsaved result?", "conflict", Store.conflict.index)
        }
        ActionButton { text: "Use local"; enabled: !!studio.blocks[studio.position]; onClicked: studio.use("local") }
        ActionButton { text: "Use incoming"; enabled: !!studio.blocks[studio.position]; onClicked: studio.use("incoming") }
        ActionButton {
            text: "Save & stage"
            primary: true
            enabled: !studio.blocks.length && !Store.busy
            onClicked: Store.confirm("Save resolution?", "Replace the working file with the edited result and stage it?", "resolve", {index:Store.conflict.index, text:result.text})
        }
    }
    CodePane {
        id: result
        visible: !!studio.view.result
        title: "Result    ·    Edit before saving"
        readOnly: false
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 1
    }
}
