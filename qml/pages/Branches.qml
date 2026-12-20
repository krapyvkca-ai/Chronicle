import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"
import "../components"

Panel {
    id: branches
    property string section: "Branches & tags"
    onSectionChanged: switchTab.restart()
    NumberAnimation { id: switchTab; target: refs; property: "opacity"; from: 0.5; to: 1; duration: T.pageMs; easing.type: T.curve }
    ColumnLayout {
        anchors { fill: parent; margins: 17 }
        spacing: 12
        RowLayout {
            spacing: 5
            Repeater {
                model: ["Branches & tags", "Remotes", "Stashes"]
                ActionButton {
                    required property string modelData
                    text: modelData
                    active: branches.section === modelData
                    quiet: true
                    onClicked: branches.section = modelData
                }
            }
            Item { Layout.fillWidth: true }
            ActionButton {
                symbol: "add"
                text: branches.section === "Remotes" ? "Add remote" : branches.section === "Stashes" ? "Stash" : "New tag"
                enabled: !Store.busy && (branches.section === "Remotes" || !!Store.repo.head)
                onClicked: {
                    if (branches.section === "Remotes") Store.confirm("Add remote", "Use HTTPS without credentials, SSH or an absolute local path.", "addRemote", "")
                    else if (branches.section === "Stashes") Store.confirm("Stash all changes?", "Save staged, unstaged and untracked files, then remove these changes from the working tree.", "stash", "")
                    else Store.confirm("New tag", "Create a lightweight tag at HEAD.", "tag", "")
                }
            }
        }
        Rule { Layout.fillWidth: true }
        LabelText {
            Layout.fillWidth: true
            color: T.sub
            font.pixelSize: 13
            text: (Store.repo.branch || "Detached HEAD") + (Store.repo.upstream ? "   →   " + Store.repo.upstream +
                   "      ·      " + Store.repo.ahead + " ahead     " + Store.repo.behind + " behind" : "    ·    No upstream")
        }
        ListView {
            id: refs
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: branches.section === "Remotes" ? Store.remotes : branches.section === "Stashes" ? Store.stashes : Store.refs
            ScrollBar.vertical: ScrollBar {}
            delegate: Loader {
                required property var modelData
                required property int index
                property var entry: modelData
                property int position: index
                width: refs.width - 8
                height: 66
                sourceComponent: branches.section === "Remotes" ? remoteRow : branches.section === "Stashes" ? stashRow : branchRow
            }
            LabelText {
                visible: !refs.count
                anchors.centerIn: parent
                text: branches.section === "Remotes" ? "Add a remote to fetch, pull and push." :
                      branches.section === "Stashes" ? "No stashes saved" : "Create your first commit to see branches."
                color: T.sub
            }
        }
    }
    Component {
        id: remoteRow
        RowLayout {
            property string remote: parent.entry
            Glyph { name: "folder" }
            ColumnLayout {
                Layout.fillWidth: true
                LabelText { Layout.fillWidth: true; text: parent.parent.remote; font.weight: Font.DemiBold }
                LabelText {
                    Layout.fillWidth: true; elide: Text.ElideMiddle
                    text: Store.endpoints[parent.parent.remote]?.fetch || ""
                    color: T.sub; font.pixelSize: 12
                }
            }
            ActionButton { text: "Fetch"; onClicked: Store.request("fetch", parent.remote) }
            ActionButton { text: "Pull"; onClicked: Store.confirm("Pull from " + parent.remote + "?", "Fetch the upstream and fast-forward the current branch. A clean worktree is required.", "pull", parent.remote) }
            ActionButton {
                text: "Push"
                enabled: !!Store.repo.branch && !!Store.repo.head
                onClicked: Store.confirm("Push branch?", "Publish " + Store.repo.branch + " to " + parent.remote + "/" + Store.repo.branch + " and set it as upstream?\n\n" + Store.endpoints[parent.remote].push, "push", parent.remote)
            }
        }
    }
    Component {
        id: stashRow
        RowLayout {
            property int n: parent.position
            Glyph { name: "changes" }
            LabelText { Layout.fillWidth: true; text: "stash@{" + parent.n + "}    " + parent.parent.entry.title }
            ActionButton { text: "Apply"; onClicked: Store.confirm("Apply stash?", "Restore this stash and keep the saved copy.", "apply", parent.n) }
            ActionButton { text: "Pop"; onClicked: Store.confirm("Pop stash?", "Restore this stash and remove the saved copy if Git succeeds.", "pop", parent.n) }
        }
    }
    Component {
        id: branchRow
        Rectangle {
            id: item
            property var refData: parent.entry
            property bool local: refData.kind === "heads"
            property bool current: local && refData.name === Store.repo.branch
            radius: 8
            color: current ? T.tint : "transparent"
            TapHandler { acceptedButtons: Qt.RightButton; enabled: item.local; onTapped: menu.open() }
            RowLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 12
                Glyph { name: item.refData.kind === "tags" ? "tag" : "branch" }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    LabelText {
                        Layout.fillWidth: true
                        text: item.refData.name + (item.current ? "    ·    HEAD" : "") + (item.refData.upstream ? "   →   " + item.refData.upstream : "")
                        color: item.current ? T.accent : T.text
                        font.weight: Font.DemiBold
                    }
                    LabelText { Layout.fillWidth: true; text: item.refData.title || ""; color: T.sub; font.pixelSize: 12 }
                }
                LabelText { color: T.sub; text: item.local ? "Local" : item.refData.kind === "tags" ? "Tag" : "Remote"; font.pixelSize: 12 }
                ActionButton { text: item.refData.oid?.slice(0,8) || ""; symbol: "history"; quiet: true; tip: "Show commit"; onClicked: Store.jump(item.refData.oid) }
                ActionButton {
                    visible: item.local
                    enabled: !item.current && !Store.busy
                    text: item.current ? "Active" : "Switch"
                    Layout.preferredWidth: 84
                    onClicked: Store.confirm("Switch branch?", "Switch to " + item.refData.name + "?"
                              + (!Store.repo.branch ? "\n\nDetached commits can become unreachable. Create a branch first to keep them." : "")
                              + (Store.dirty ? "\n\nLocal changes may carry over. Git will refuse conflicting changes." : ""),
                              "switch", item.refData.name)
                }
                ActionButton { text: "•••"; visible: item.local; tip: "Branch actions"; onClicked: menu.open() }
            }
            ActionMenu {
                id: menu
                x: item.width - width
                y: 42
                actions: item.current ? ["Rename"] : ["Merge into HEAD","Rename","Delete merged branch"]
                onPicked: action => {
                    let name = item.refData.name
                    if (action === "Rename") Store.confirm("Rename branch", "New local name for " + name, "rename", name)
                    else if (action === "Merge into HEAD") Store.confirm("Merge branches?", "Merge " + name + " into " + Store.repo.branch + "? A merge commit may be created.", "merge", name)
                    else Store.confirm("Delete branch?", "Delete local branch " + name + " only if fully merged into HEAD?", "delete", name)
                }
            }
        }
    }
}
