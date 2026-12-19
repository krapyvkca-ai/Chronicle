import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

RowLayout {
    id: controls
    spacing: 7
    function find(direction) {
        let term = search.text.trim().toLowerCase()
        let nodes = Store.graph.nodes
        for (let step = 1; step <= nodes.length; step++) {
            let i = (Store.selected + direction * step + nodes.length) % nodes.length
            let n = nodes[i]
            if ([n.oid, n.title, n.author, n.date, ...n.coauthors, ...n.refs].join(" ").toLowerCase().includes(term)) {
                Store.pick(i)
                Store.locate(i)
                return
            }
        }
        Store.notice("No match in the loaded history", false)
    }
    Shortcut { sequence: "Ctrl+L"; enabled: controls.visible; onActivated: { search.forceActiveFocus(); search.selectAll() } }
    Field {
        id: search
        Layout.fillWidth: true
        Layout.minimumWidth: 70
        placeholderText: "Find commit, author, date or hash"
        onAccepted: controls.find(-1)
    }
    ActionButton { text: "←"; tip: "Previous match"; onClicked: controls.find(-1) }
    ActionButton { text: "→"; tip: "Next match"; onClicked: controls.find(1) }
    ActionButton {
        text: Store.repo.author || Store.repo.filterRef ? "Clear filter" : "Branches"
        active: !!Store.repo.author || !!Store.repo.filterRef
        tip: Store.repo.author || Store.repo.filterRef || "Filter by branch"
        symbol: "branch"
        onClicked: if (active) Store.request("filter",{ref:"",author:""}); else branches.open()
        Popup {
            id: branches
            width: 262
            y: parent.height + 4
            x: parent.width-width
            height: Math.min(320, list.contentHeight+18)
            background: Panel {}
            contentItem: ListView {
                id: list
                clip: true
                model: Store.refs.filter(r => r.kind !== "tags")
                ScrollBar.vertical: ScrollBar {}
                delegate: ItemDelegate {
                    required property var modelData
                    width: list.width
                    height: 37
                    contentItem: LabelText { text: modelData.name; elide: Text.ElideMiddle }
                    background: Rectangle { color: parent.hovered ? T.hover : T.panel; radius: 6 }
                    onClicked: {
                        branches.close()
                        Store.request("filter",{ref:"refs/"+modelData.kind+"/"+modelData.name,author:""})
                    }
                }
            }
        }
    }
    ActionButton {
        symbol: "clock"
        text: controls.width > 855 ? "Time Machine" : ""
        tip: "Browse the selected snapshot"
        enabled: Store.selected >= 0
        onClicked: Store.request("tree",Store.current.oid)
    }
    ActionButton {
        text: Store.comparison ? "Base " + Store.comparison.slice(0,7) + " ×" : "Compare"
        tip: Store.comparison ? "Clear comparison" : "Use the selected commit as base, then select another node"
        active: !!Store.comparison
        enabled: Store.selected >= 0
        onClicked: Store.request("compare",Store.comparison ? "" : Store.current.oid)
    }
}
