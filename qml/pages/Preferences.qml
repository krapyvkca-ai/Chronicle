import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../themes"

Item {
    id: prefs
    property string query: search.text.trim().toLowerCase()
    property string category: Store.category
    property var sections: Object.keys(Config.groups)
    property string backend: ["Unknown","Software","OpenVG","OpenGL","Direct3D 11","Vulkan","Metal","Null","Direct3D 12"][GraphicsInfo.api] || "Unknown"
    property string build: bridge.buildInfo()
    property string diagnostic: "Chronicle " + Qt.application.version + " · " + build + " · " + Qt.platform.pluginName + " · " + backend
    readonly property var extra: ({"General":"recent projects clear","Git":"author hooks version automatic fetch origin",
        "Agents":"links repositories sessions history logs paths","Motion":"preview startup animation",
        "Performance":"diagnostics rendering cache backend","About":"license authors github releases build diagnostics"})
    function matches(name) {
        let rows = Config.groups[name]
        if (name.toLowerCase().includes(query) || extra[name]?.includes(query)) return rows
        return rows.filter(item => item[1].toLowerCase().includes(query))
    }
    function select(name) {
        search.clear()
        Store.category = name
        scroll.contentItem.contentY = 0
    }
    function refresh() {
        if (visible && category === "Git" && !Store.busy) Store.request("diagnostics")
    }
    onCategoryChanged: { refresh(); slide.restart() }
    onVisibleChanged: { if (!visible) search.clear(); else refresh() }
    NumberAnimation { id: slide; target: scroll; property: "opacity"; from: 0.58; to: 1; duration: T.pageMs }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Store.repo.name ? 0 : 34
        spacing: 16
        RowLayout {
            spacing: 10
            ActionButton { symbol: "back"; quiet: true; tip: "Go back"; onClicked: Store.go(Store.previous) }
            LabelText { text: "Settings"; font { pixelSize: 24; weight: Font.Bold } Layout.fillWidth: true }
            Field {
                id: search
                Layout.preferredWidth: 265
                placeholderText: "Search settings"
                onTextEdited: {
                    let found = prefs.sections.find(c => prefs.matches(c).length || c.toLowerCase().includes(prefs.query) || prefs.extra[c]?.includes(prefs.query))
                    if (found) Store.category = found
                    scroll.contentItem.contentY = 0
                }
            }
        }
        RowLayout {
            Layout.fillHeight: true
            spacing: 16
            Panel {
                Layout.fillHeight: true
                Layout.preferredWidth: prefs.width < 850 ? 162 : 202
                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 4
                    Repeater {
                        model: prefs.sections
                        ActionButton {
                            required property string modelData
                            required property int index
                            visible: !!prefs.matches(modelData).length || modelData.toLowerCase().includes(prefs.query) || !!prefs.extra[modelData]?.includes(prefs.query)
                            text: modelData
                            symbol: ["settings","overview","clock","branch","code","check","target","commit"][index]
                            quiet: true
                            active: modelData === prefs.category
                            Layout.preferredHeight: 40
                            Layout.fillWidth: true
                            onClicked: prefs.select(modelData)
                        }
                    }
                    Item { Layout.fillHeight: true }
                    LabelText { text: "Nexus  /  " + Qt.application.version; font.pixelSize: 11; color: T.sub; Layout.alignment: Qt.AlignHCenter }
                }
            }
            Panel {
                Layout.fillHeight: true
                Layout.fillWidth: true
                ColumnLayout {
                    anchors { fill: parent; margins: prefs.width < 850 ? 14 : 22 }
                    spacing: 14
                    RowLayout {
                        LabelText { text: prefs.category; Layout.fillWidth: true; font {pixelSize: 20; weight: Font.Bold} }
                        ActionButton {
                            visible: prefs.category !== "About"
                            quiet: true
                            text: "Reset category"
                            ink: T.sub
                            onClicked: Store.confirm("Reset " + prefs.category + "?", "Restore the default settings for this category." +
                                (prefs.category === "Agents" ? " This also clears repository links and saved history." : ""), "resetCategory",prefs.category)
                        }
                    }
                    ScrollView {
                        id: scroll
                        clip: true
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: availableWidth
                        ColumnLayout {
                            width: scroll.availableWidth-10
                            spacing: 12
                            LabelText {
                                visible: !rows.count && !(prefs.category === "About" && ("about "+prefs.extra.About).includes(prefs.query))
                                text: "No matching settings"
                                color: T.sub
                            }
                            Repeater {
                                id: rows
                                model: prefs.matches(prefs.category)
                                SettingRow {
                                    required property var modelData
                                    entry: modelData
                                    Layout.fillWidth: true
                                }
                            }
                            ColumnLayout {
                                visible: rows.count && prefs.category === "General"
                                LabelText { text: "Required safety confirmations stay enabled. Window placement depends on your compositor."; color: T.sub; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                ActionButton { text: "Clear recent projects ("+Store.recent.length+")"; enabled: Store.recent.length>0; onClicked: Store.confirm("Clear recent projects?", "Remove saved paths, pins and groups? Files and agent links are unchanged.", "clear", "") }
                            }
                            Rectangle {
                                visible: rows.count && prefs.category === "Appearance"
                                Layout.preferredHeight: 82
                                Layout.fillWidth: true
                                color: T.canvas; radius: 10
                                RowLayout {
                                    anchors { fill: parent; margins: 18 }
                                    Glyph { name: "branch" }
                                    LabelText { text: "Preview"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                    LabelText { text: "main"; color: T.accent }
                                    LabelText { text: "+24"; color: T.green }
                                    ActionButton { text: "Commit"; primary: true; enabled: false; opacity: 1 }
                                }
                            }
                            ActionButton {
                                visible: rows.count && prefs.category === "Motion"
                                text: "Preview Startup Animation"
                                primary: true
                                enabled: T.motion
                                onClicked: Store.previewIntro()
                            }
                            ColumnLayout {
                                visible: rows.count && prefs.category === "Git"
                                spacing: 11
                                LabelText {
                                    Layout.fillWidth: true
                                    wrapMode: Text.WrapAnywhere
                                    text: (Store.diagnostics.version || "Version unavailable") + "\nConfigured author  ·  " +
                                          (Store.diagnostics.name || "Unavailable") + "  " + (Store.diagnostics.email || "") +
                                          "\nHooks disabled, including policy hooks. Terminal prompts are unavailable."
                                    color: T.sub
                                }
                                RowLayout {
                                    ActionButton { text: "Refresh"; onClicked: prefs.refresh() }
                                    ActionButton {
                                        text: Store.autoFetch ? "Disable auto-fetch" : Config.data.fetchApproval ? "Revoke auto-fetch" : "Allow auto-fetch"
                                        enabled: !!Config.data.fetchApproval || !!Store.fetchKey
                                        onClicked: {
                                            if (Config.data.fetchApproval) Config.set("fetchApproval","")
                                            else Store.confirm("Allow periodic network access?", "Fetch origin while this repository is open, every " + Config.data.fetchMinutes +
                                                " minutes. This permission persists across restarts.\n\n" + Store.repo.path + "\n" + Store.origin,
                                                "setting",{key:"fetchApproval",data:Store.fetchKey})
                                        }
                                    }
                                }
                                LabelText { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: Store.autoFetch ? "Enabled for this origin." : "Off here. Requires an open repository with a supported origin."; color: T.sub }
                            }
                            ColumnLayout {
                                visible: rows.count && prefs.category === "Agents"
                                spacing: 9
                                LabelText { text: "Linked repositories"; font.weight: Font.DemiBold }
                                LabelText { text: "Link worktrees in Agent Hub. Summary storage includes task names, timestamps and paths. Responses stay in memory."; color: T.sub; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                Repeater {
                                    model: Hub.links
                                    RowLayout {
                                        required property var modelData
                                        LabelText { text: modelData.key + "  ·  " + modelData.path; Layout.fillWidth: true; elide: Text.ElideMiddle }
                                        ActionButton { text: "Unlink"; onClicked: Hub.unlink(modelData.key,modelData.path) }
                                    }
                                }
                                RowLayout {
                                    ActionButton { text: "Detect again"; onClicked: Config.apply(true) }
                                    ActionButton { text: "Clear history"; onClicked: Store.confirm("Clear agent history?", "Forget completed sessions and saved summaries.", "clearHistory", "") }
                                }
                            }
                            LabelText {
                                visible: rows.count && prefs.category === "Notifications"
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: "Blocking errors and confirmations always appear. Desktop alerts carry only the event category."
                                color: T.sub
                            }
                            ColumnLayout {
                                visible: rows.count && prefs.category === "Performance"
                                spacing: 10
                                LabelText { text: "Rendering  ·  " + prefs.backend + "  /  " + Qt.platform.pluginName; font.weight: Font.DemiBold }
                                LabelText { text: "Last backend request  ·  " + (Store.timing || "Unavailable"); color: T.sub }
                                LabelText { text: "Quality uses scalable text. Performance skips the timeline grid and plot antialiasing."; wrapMode: Text.WordWrap; Layout.fillWidth: true; color: T.sub }
                                ActionButton { text: "Clear layout cache"; enabled: !Store.busy; onClicked: Store.request("clearCache") }
                            }
                            ColumnLayout {
                                visible: prefs.category === "About" && ("about "+prefs.extra.About).includes(prefs.query)
                                spacing: 15
                                Image { source: "../../assets/chronicle.svg"; sourceSize: Qt.size(144,144); Layout.preferredHeight: 72; Layout.preferredWidth: 72 }
                                LabelText { text: "Chronicle  /  Nexus"; font { pixelSize: 24; weight: Font.Bold } }
                                LabelText { text: "Connect your workflow."; color: T.accent }
                                LabelText { text: Qt.application.version + "   ·   MIT License\n" + prefs.build; color: T.sub }
                                LabelText { text: "Κράπυβα (krapyvkca-ai)   ·   Founder, Project Lead & Lead Designer\nOpenAI Codex   ·   AI Developer & Software Engineering"; Layout.fillWidth: true; wrapMode: Text.WordWrap }
                                RowLayout {
                                    ActionButton { text: "GitHub"; onClicked: Qt.openUrlExternally("https://github.com/krapyvkca-ai/Chronicle") }
                                    ActionButton { text: "Releases"; onClicked: Qt.openUrlExternally("https://github.com/krapyvkca-ai/Chronicle/releases") }
                                    ActionButton { text: "Copy diagnostics"; symbol: "copy"; onClicked: { bridge.copyDiagnostics(prefs.diagnostic); Store.notice("Copied build and renderer information",false) } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
