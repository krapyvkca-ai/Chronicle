import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../themes"

Item {
    id: page
    property string key: "codex"
    property var agent: Hub.agents.find(a => a.key === key) || ({})
    property var session: Hub.history.find(s => s.id === Hub.selection)
    property string chosen
    property string path: chosen || Store.repo.path || ""
    property bool linked: Hub.links.some(l => l.key === key && l.path === path)
    function select(key) {
        page.key = key
        Hub.selection = ""
        writable.checked = false
    }
    function launch() {
        let access = key === "codex" ? (writable.checked ? "Workspace write" : "Read only") : "Plan mode"
        Store.confirm("Run " + agent.name + "?", task.text + "\n" + agent.path + "\n" + path +
            "\n\n" + access + ". Only use trusted projects and executables. The CLI may use its tools, send project data to its provider and incur charges. Review its permissions first.",
            "launch", {key, binary:agent.path, path, title:task.text, prompt:prompt.text,
                       write:writable.checked, confirmed:true})
    }
    onSessionChanged: if (session && !session.end) writable.checked = false
    onVisibleChanged: if (!visible) { prompt.clear(); writable.checked = false }
    onPathChanged: if (writable) writable.checked = false
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Store.repo.name ? 0 : 30
        spacing: 16
        RowLayout {
            ActionButton { visible: !Store.repo.name; symbol: "back"; onClicked: Store.go("Welcome") }
            LabelText { text: "Agent Hub"; font { pixelSize: 24; weight: Font.Bold } }
            LabelText { text: "Connect your workflow."; color: T.sub; Layout.leftMargin: 8; Layout.fillWidth: true }
            AgentLight { status: Hub.running.length ? "Working" : "Offline" }
            LabelText { text: Hub.running.length + " active"; color: T.sub; Layout.rightMargin: 10 }
            ActionButton { symbol: "settings"; text: "Agents"; onClicked: { Store.category="Agents"; Store.go("Settings") } }
        }
        RowLayout {
            Layout.fillHeight: true
            Layout.fillWidth: true
            spacing: 16
            ColumnLayout {
                Layout.preferredWidth: Math.min(306,page.width*0.32)
                Layout.maximumWidth: Math.min(306,page.width*0.34)
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 9
                LabelText { text: "Local agents"; font.weight: Font.DemiBold; color: T.sub }
                Repeater {
                    model: Hub.agents
                    Panel {
                        id: card
                        required property var modelData
                        property bool picked: page.key === modelData.key && !page.session
                        Layout.fillWidth: true
                        Layout.preferredHeight: picked ? 85 : 60
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: T.ms; easing.type: T.curve } }
                        color: picked ? T.tint : hit.containsMouse ? T.hover : T.panel
                        border.color: picked ? T.accent : T.line
                        ColumnLayout {
                            anchors { fill: parent; margins: 14 }
                            RowLayout {
                                spacing: 9
                                Glyph { name: "code" }
                                LabelText { text: card.modelData.name; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                AgentLight { status: Hub.state(card.modelData) }
                                LabelText { text: Hub.state(card.modelData); color: Hub.ink(text); font.pixelSize: 12 }
                            }
                            LabelText {
                                visible: card.picked
                                Layout.fillWidth: true
                                font.pixelSize: 12
                                color: T.sub
                                text: !card.modelData.enabled ? "Integration disabled" : !card.modelData.path ? "Executable unavailable" :
                                      card.modelData.launch ? Hub.links.filter(l => l.key === card.modelData.key).length + " linked repositories" : "Discovery only"
                            }
                        }
                        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.select(card.modelData.key) }
                    }
                }
                LabelText { text: "Sessions  ·  " + Hub.history.length; font.weight: Font.DemiBold; color: T.sub; Layout.topMargin: 10 }
                ListView {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    clip: true
                    spacing: 6
                    model: Hub.history
                    ScrollBar.vertical: ScrollBar {}
                    LabelText {
                        anchors { top: parent.top; topMargin: 8 }
                        width: parent.width
                        wrapMode: Text.WordWrap
                        visible: !Hub.history.length
                        text: "Tasks started here will appear with their repository and duration."
                        color: T.sub
                        font.pixelSize: 13
                    }
                    delegate: Rectangle {
                        required property var modelData
                        width: ListView.view.width
                        height: 72
                        color: modelData.id === Hub.selection ? T.tint : mouse.containsMouse ? T.hover : T.panel
                        radius: 9
                        Column {
                            anchors { fill: parent; margins: 9 }
                            spacing: 2
                            LabelText { width: parent.width; text: modelData.title; font.weight: Font.DemiBold }
                            LabelText { width: parent.width; text: modelData.name + " · " + modelData.repo; font.pixelSize: 12; color: T.sub }
                            LabelText { text: modelData.status + "  ·  " + Hub.duration(modelData); color: Hub.ink(modelData.status); font.pixelSize: 12 }
                        }
                        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: Hub.selection = modelData.id }
                    }
                }
            }
            Panel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ScrollView {

                    id: scroll
                    anchors { fill: parent; margins: 22 }
                    contentWidth: availableWidth
                    clip: true
                    ColumnLayout {
                        width: scroll.availableWidth-10
                        spacing: 15
                        RowLayout {
                            Glyph { name: page.session ? "clock" : "code" }
                            LabelText {
                                text: page.session ? page.session.title : (page.agent.name || "Local CLI")
                                font { pixelSize: 21; weight: Font.Bold }
                                Layout.fillWidth: true
                            }
                            ActionButton { visible: !!page.session; text: "New task"; symbol: "add"; onClicked: page.select(page.session.key) }
                        }
                        Rule { Layout.fillWidth: true }
                        ColumnLayout {
                            visible: !page.session
                            Layout.fillWidth: true
                            spacing: 13
                            LabelText {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                color: T.sub
                                text: !page.agent.enabled ? "Enable this integration in Settings → Agents." :
                                      !page.agent.path ? "CLI unavailable. Install it separately or set an executable path in Settings → Agents." :
                                      !page.agent.launch ? "CLI detected. Session data and launch are unavailable for this adapter." :
                                      "Start a task in a trusted worktree. Only sessions launched here can be tracked."
                            }
                            LabelText { text: "Repository"; font.weight: Font.DemiBold; Layout.topMargin: 7 }
                            RowLayout {
                                ActionButton {
                                    Layout.fillWidth: true
                                    text: page.path ? page.path.split("/").pop().slice(0,24) : "Select repository"
                                    symbol: "folder"
                                    tip: page.path
                                    onClicked: projects.open()
                                    Popup {
                                        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: T.fast } }
                                        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: T.fast } }
                                        id: projects
                                        y: parent.height+4
                                        width: parent.width
                                        height: Math.min(225, list.contentHeight+16)
                                        background: Panel {}
                                        contentItem: ListView {
                                            id: list
                                            clip: true
                                            model: Store.recent
                                            delegate: ActionButton {
                                                required property var modelData
                                                width: ListView.view.width
                                                text: modelData.name.slice(0,22)
                                                tip: modelData.path
                                                onClicked: { page.chosen=modelData.path; projects.close() }
                                            }
                                        }
                                    }
                                }
                                ActionButton { symbol: "add"; tip: "Open repository"; onClicked: { page.chosen=""; Store.choose(false) } }
                                ActionButton {
                                    text: page.linked ? "Unlink" : "Link"
                                    enabled: !!page.path && !!page.agent.path && page.agent.launch
                                    onClicked: page.linked ? Hub.unlink(page.key,page.path) : Hub.link(page.key,page.path)
                                }
                            }
                            ActionButton {
                                visible: page.key === "codex" && !!page.path
                                text: "Browse Codex co-author trailers"
                                symbol: "history"
                                quiet: true
                                tip: "Git metadata only. Identity and session links are unverified."
                                onClicked: Store.codexCredits(page.path)
                            }
                            Field { id: task; Layout.fillWidth: true; placeholderText: "Task name"; maximumLength: 100 }
                            ScrollView {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.max(100,Math.min(180,page.height*0.23))
                                TextArea {
                                    id: prompt
                                    textFormat: TextEdit.PlainText
                                    placeholderText: "Describe the task…"
                                    placeholderTextColor: T.sub
                                    wrapMode: TextEdit.Wrap
                                    color: T.text
                                    padding: 14
                                    font.pixelSize: 14
                                    background: Rectangle { color: T.canvas; radius: 8; border.color: prompt.activeFocus ? T.accent : T.line }
                                }
                            }
                            RowLayout {
                                ActionButton {
                                    id: writable
                                    visible: page.key === "codex"
                                    checkable: true
                                    active: checked
                                    text: checked ? "Workspace write" : "Read only"
                                    tip: "Toggle write access for this Codex task"
                                }
                                Item { Layout.fillWidth: true }
                                ActionButton {
                                    text: "Review launch"
                                    primary: true
                                    enabled: page.linked && !!page.agent.path && page.agent.launch && !!task.text.trim() && !!prompt.text.trim() && !Store.busy && !Hub.pending
                                    onClicked: page.launch()
                                }
                            }
                            LabelText {
                                color: T.sub
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                                text: page.linked ? "The CLI may send data to its provider. Each launch requires confirmation." :
                                                    "Link a repository to prepare a task. Linking stores the path locally."
                            }
                        }
                        Loader {
                            active: !!page.session
                            Layout.fillWidth: true
                            sourceComponent: ColumnLayout {
                                property var s: page.session || ({})
                                spacing: 12
                                LabelText { text: (s.name || "") + "  ·  " + (s.status || "") + "  ·  " + Hub.duration(s); color: Hub.ink(s.status) }
                                LabelText { Layout.fillWidth: true; text: s.path || ""; color: T.sub; elide: Text.ElideMiddle }
                                LabelText { text: Store.date(s.start); color: T.sub }
                                RowLayout {
                                    ActionButton { text: "Changes"; enabled: !Store.busy; onClicked: Store.openChanges(s.path) }
                                    ActionButton { visible: s.key === "codex"; text: "Git credits"; onClicked: Store.codexCredits(s.path) }
                                    ActionButton { visible: !s.end; text: "Stop"; ink: T.red; onClicked: Store.confirm("Stop task?", "Edits may remain in the worktree.", "stop", s.id) }
                                }
                                LabelText { Layout.fillWidth: true; wrapMode: Text.WrapAnywhere; text: "Reported files  ·  " + (s.files?.join(", ") || "Unavailable") + "\nSession commits  ·  Unavailable"; color: T.sub }
                                LabelText { text: "Response"; font.weight: Font.DemiBold }
                                TextEdit {
                                    Layout.fillWidth: true
                                    readOnly: true
                                    selectByMouse: true
                                    wrapMode: TextEdit.Wrap
                                    color: T.text
                                    textFormat: TextEdit.PlainText
                                    text: s.answer || "Unavailable"
                                }
                                LabelText { text: "Activity"; font.weight: Font.DemiBold }
                                LabelText { visible: !s.events?.length; text: "Unavailable"; color: T.sub }
                                Repeater {
                                    model: parent.s.events || []
                                    RowLayout {
                                        required property var modelData
                                        AgentLight { status: "Idle" }
                                        LabelText { text: Qt.formatTime(new Date(modelData.time),"HH:mm:ss"); color: T.sub }
                                        LabelText { text: modelData.text; Layout.fillWidth: true }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
