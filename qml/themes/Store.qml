pragma Singleton
import QtQuick

QtObject {
    id: st
    property string page: "Welcome"
    property string previous: "Welcome"
    property bool partial: false
    property string task
    property bool busy: false
    property var repo: ({})
    property var graph: ({nodes: [], lanes: 0, headIndex: -1})
    property var refs: []
    property var local: refs.filter(r => r.kind === "heads")
    property var changes: []
    property var files: []
    property var patch: []
    property var workingPatch: []
    property int fileIndex: -1
    property int workIndex: -1
    property int selected: -1
    property var current: graph.nodes[selected] || ({})
    property string body: ""
    property string draft: ""
    property var recent: []
    property int staged: changes.filter(f => f.area === "staged").length
    property int dirty: new Set(changes.map(f => f.path)).size
    property int showDetails: 0

    signal dispatch(string message)
    signal notice(string message, bool error)
    signal confirm(string heading, string detail, string op, var value)
    signal choose(bool init)
    signal locate(int index)
    signal newBranch()

    function go(name) {
        if (name === page) return
        previous = page
        page = name
        if (name === "Changes" && workIndex < 0 && changes.length && !busy)
            request("working", 0)
    }
    function request(op, value) {
        if (busy) return
        task = op
        busy = true
        dispatch(JSON.stringify({op, value}))
    }
    function pick(i) {
        if (i >= 0 && i < graph.nodes.length && i !== selected)
            request("select", graph.nodes[i].oid)
    }
    function jump(oid) {
        let i = graph.nodes.findIndex(c => c.oid === oid)
        if (i < 0) {
            notice("Commit outside loaded history. Load earlier commits in History.", true)
            return
        }
        go("History")
        pick(i)
        locate(i)
    }
    function toggleFile(i) {
        let f = changes[i]
        if (f.code === "U" || changes.some(other => other !== f && other.path === f.path))
            confirm("Update the index?", "This file has conflicting or partially staged changes. "
                    + (f.area === "staged" ? "Unstage the entire file?" : "Stage the entire working copy?")
                    + "\n\n" + f.path, "stage", i)
        else request("stage", i)
    }
    function accept(message) {
        let data = JSON.parse(message)
        busy = false
        if (data.error) { notice(data.error, true); return }
        let op = data.op
        if (op === "working") {
            partial = data.partial
            workingPatch = data.patch
            workIndex = data.fileIndex
            return
        }
        if (op === "diff") {
            patch = data.patch
            fileIndex = data.fileIndex
            return
        }
        if (data.graph) {
            let opening = op === "open" || op === "init"
            let prev = changes[workIndex]
            repo = {name:data.name, path:data.path, branch:data.branch, head:data.head, more:data.more}
            graph = data.graph
            refs = data.refs
            changes = data.changes
            partial = false
            workIndex = -1
            workingPatch = []
            if (opening) {
                draft = ""
                recent = [{name:data.name, path:data.path}].concat(
                            recent.filter(r => r.path !== data.path)).slice(0, 8)
                go("Overview")
            }
            if (op === "commit") draft = ""
            let notices = {commit:"Commit created", create:"Branch created", switch:"Branch switched",
                           refresh:"Repository refreshed", init:"Repository initialized"}
            if (notices[op]) notice(notices[op], false)
            if (page === "Changes" && changes.length) {
                let index = prev ? changes.findIndex(f => f.path === prev.path) : 0
                request("working", Math.max(0, index))
            }
        }
        selected = graph.nodes.findIndex(c => c.oid === data.selected)
        files = data.files
        body = data.body
        patch = data.patch
        fileIndex = data.fileIndex
        showDetails++
        if (["open", "init", "switch", "commit", "more"].includes(op))
            locate(selected)
    }
    function date(text) {
        if (!text) return ""
        return Qt.formatDateTime(new Date(text), "dd MMM yyyy  ·  HH:mm")
    }
}
