import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../themes"

Item {
    id: space
    property bool hidePaths: false
    property string query: search.text.toLowerCase()
    property var filtered: Store.recent.filter(r => (r.name + " " + r.path + " " + (r.group || "")).toLowerCase().includes(query))
            .map(r => Object.assign({},r,{section: r.pinned ? "Pinned" : r.group || "Recent"}))
            .sort((a,b) => Number(!!b.pinned) - Number(!!a.pinned) || a.section.localeCompare(b.section))
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Store.repo.name ? 0 : 30
        spacing: 14
        RowLayout {
            spacing: 9
            ActionButton { visible: !Store.repo.name; symbol: "back"; onClicked: Store.go("Welcome") }
            LabelText { text: "Workspace"; font { pixelSize: 23; weight: Font.Bold } Layout.fillWidth: true }
            ActionButton { text: space.hidePaths ? "Show paths" : "Hide paths"; quiet: true; onClicked: space.hidePaths = !space.hidePaths }
            ActionButton { symbol: "refresh"; tip: "Refresh saved worktrees"; onClicked: Store.survey() }
            ActionButton { text: "Initialize"; symbol: "add"; onClicked: Store.choose(true) }
            ActionButton { text: "Clone"; onClicked: Store.cloneRepo() }
            ActionButton { text: "Open repository"; primary: true; onClicked: Store.choose(false) }
        }
        Field {
            id: search
            Layout.fillWidth: true
            Layout.preferredHeight: 39
            placeholderText: "Search by name, path or group"
            onAccepted: if (space.filtered.length) Store.request("open", space.filtered[0].path)
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: space.filtered
            spacing: 8
            ScrollBar.vertical: ScrollBar {}
            delegate: Column {
                id: entry
                required property int index
                required property var modelData
                property var info: Store.projects[modelData.path] || ({})
                property bool current: Store.repo.path === modelData.path
                width: list.width - 9
                LabelText {
                    visible: entry.index === 0 || space.filtered[entry.index-1]?.section !== entry.modelData.section
                    text: entry.modelData.section
                    width: parent.width
                    height: 37
                    color: T.sub
                    font.weight: Font.DemiBold
                }
                Panel {
                    width: parent.width
                    height: 98
                    border.color: entry.current ? T.accent : T.line
                    color: hover.containsMouse ? T.surface : T.panel
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Store.request("open", entry.modelData.path)
                    }
                    RowLayout {
                        anchors { fill: parent; margins: 17 }
                        spacing: 15
                        Glyph { name: "folder" }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            LabelText {
                                text: entry.modelData.name + (entry.current ? "  ·  Active" : "")
                                Layout.fillWidth: true
                                font { weight: Font.DemiBold; pixelSize: 16 }
                            }
                            LabelText { text: space.hidePaths ? entry.modelData.group || "Local repository" : entry.modelData.path; Layout.fillWidth: true; elide: Text.ElideMiddle; font.pixelSize: 12; color: T.sub }
                            LabelText {
                                Layout.fillWidth: true
                                color: T.accent
                                font.pixelSize: 13
                                text: entry.info.unavailable ? "Unavailable" : entry.info.dirty === undefined ? "Waiting for refresh" :
                                    (entry.info.branch || "Detached HEAD") + "    ·    " +
                                    (entry.info.operation || (entry.info.dirty ? entry.info.dirty + " changed" : "Clean")) +
                                    (entry.info.upstream ? "    ↑ " + entry.info.ahead + "   ↓ " + entry.info.behind : "    ·    No upstream")
                            }
                        }
                        LabelText {
                            visible: entry.width > 800
                            text: entry.info.date ? "Last commit\n" + Store.date(entry.info.date) : ""
                            color: T.sub
                            font.pixelSize: 12
                        }
                        ActionButton {
                            text: entry.modelData.pinned ? "Unpin" : "Pin"
                            active: !!entry.modelData.pinned
                            onClicked: Store.updateProject(entry.modelData.path, {pinned: !entry.modelData.pinned})
                        }
                        ActionButton {
                            text: "Group"
                            tip: entry.modelData.group || "Assign a group"
                            onClicked: Store.confirm("Project group", "Enter a group name or clear it to return to Recent.", "group", entry.modelData)
                        }
                        ActionButton {
                            symbol: "close"
                            quiet: true
                            tip: "Forget project"
                            onClicked: Store.confirm("Forget project?", "Remove this entry from Workspace. Files stay on disk.", "forget", entry.modelData.path)
                        }
                    }
                }
            }
            LabelText { anchors.centerIn: parent; visible: !list.count; color: T.sub; text: space.query ? "No matching projects" : "Open or clone a project to get started." }
        }
    }
}
