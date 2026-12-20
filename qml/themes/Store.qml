pragma Singleton
import QtQuick

QtObject {
    id: st
    property string page: "Welcome"
    property string category: "General"
    property string creditsTarget
    function codexCredits(path) {
        if (busy || editingMerge) { notice("Finish the active operation or merge draft first.", false); return }
        if (path !== repo.path) {
            creditsTarget = path
            request("open",path)
        } else {
            go("History")
            request("filter",{ref:"",author:"Codex trailers",role:"codex"})
        }
    }
    property string changesTarget
    function openChanges(path) {
        if (busy || editingMerge) { notice("Finish the active operation or merge draft first.", false); return }
        changesTarget = path
        request("open", path)
    }
    property string previous: "Welcome"
    property bool partial: false
    property var diagnostics: ({})
    property string timing
    readonly property string origin: endpoints.origin?.fetch || ""
    readonly property string fetchKey: origin && !["Unsupported address","Multiple destinations (unsupported)"].includes(origin) ? JSON.stringify([repo.path,origin]) : ""
    readonly property bool autoFetch: !!fetchKey && Config.data.fetchApproval === fetchKey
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
    property var projects: ({})
    property var drafts: ({})
    property var tree: ({})
    property var blob: ({})
    property var historicalPatch: []
    signal exportFolder(bool archive)
    property string comparison
    property var people: []
    property var stashes: []
    property var remotes: []
    property var endpoints: ({})
    property bool editingMerge: false
    property string operation: repo.operation || ""
    property var conflict: ({})
    property var conflicts: changes.filter(f => f.code === "U")
    function updateProject(path, props) {
        recent = recent.map(r => r.path === path ? Object.assign({}, r, props) : r)
    }
    function survey() {
        if (recent.length) request("survey", recent.map(r => r.path))
    }
    property int staged: changes.filter(f => f.area === "staged").length
    property int dirty: new Set(changes.map(f => f.path)).size
    property int showDetails: 0

    signal previewIntro()
    signal dispatch(string message)
    signal notice(string message, bool error)
    signal confirm(string heading, string detail, string op, var value)
    signal choose(bool init)
    signal cloneRepo()
    signal locate(int index)
    signal newBranch()

    function go(name) {
        if (name === page) return
        if (name === "Contributors") request("contributors")
        if (name === "Workspace") survey()
        previous = page
        page = name
        if (name === "Changes" && workIndex < 0 && changes.length && !busy)
            request("working", 0)
    }
    function request(op, value) {
        if (busy) return
        if (editingMerge && !["conflict","resolve","select","diff","working","compare","tree","folder","blob","compareFile","export","survey","contributors","diagnostics","clearCache"].includes(op)) {
            Qt.callLater(() => notice("Save or discard the draft in Merge Studio before continuing.", true))
            return
        }
        task = op
        busy = true
        let cfg = Config.data
        dispatch(JSON.stringify({op, value, options:{gitPath:cfg.gitPath,cache:cfg.cache,history:cfg.history}}))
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
        else if (Config.data.confirmStage) confirm("Update the index?", f.path, "stage", i)
        else request("stage", i)
    }
    function accept(message) {
        let data = JSON.parse(message)
        if (data.hub) { Hub.accept(data); return }
        busy = false
        if (data.error) { changesTarget = ""; creditsTarget = ""; notice(data.error, true); return }
        let op = data.op
        if (op === "diagnostics") { diagnostics = data; return }
        if (op === "clearCache") { notice("History cache cleared",false); return }
        if (data.elapsed !== undefined) timing = op + "  ·  " + data.elapsed + " ms"
        if (data.miss) { notice(op === "findOlder" ? "No older matches" : "No match in the loaded history",false); return }
        if (data.tree) { tree = data.tree; blob = {}; historicalPatch = []; go("Time Machine"); return }
        if (data.blob) { blob = data.blob; historicalPatch = []; return }
        if (op === "compareFile") { historicalPatch = data.historicalPatch; return }
        if (op === "export") { notice("Export complete",false); return }
        if (op === "contributors") { people = data.people; return }
        if (op === "conflict") { conflict = data; return }
        if (op === "survey") { projects = data.projects; return }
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
            let opening = ["open", "init", "clone"].includes(op)
            if (opening) { people = []; tree = {}; blob = {}; historicalPatch = [] }
            if (opening && repo.path) drafts[repo.path] = draft
            conflict = {}
            stashes = data.stashes
            endpoints = data.endpoints
            remotes = data.remotes
            let prev = changes[workIndex]
            repo = {name:data.name, path:data.path, branch:data.branch, head:data.head, more:data.more,
                    upstream:data.upstream, ahead:data.ahead, behind:data.behind, operation:data.operation, filterRef:data.filterRef, author:data.author, offset:data.offset}
            graph = data.graph
            refs = data.refs
            changes = data.changes
            partial = false
            workIndex = -1
            workingPatch = []
            if (opening) {
                draft = drafts[data.path] || ""
                let existing = recent.find(r => r.path === data.path) || {}
                recent = [Object.assign({}, existing, {name:data.name, path:data.path})].concat(
                            recent.filter(r => r.path !== data.path))
                go(changesTarget === data.path ? "Changes" : "Overview")
                changesTarget = ""
            }
            let project = Object.assign({}, projects)
            project[data.path] = Object.assign({}, repo, {dirty:dirty, date:graph.nodes[graph.headIndex]?.date})
            projects = project
            if (op === "commit") { draft = ""; drafts[data.path] = "" }
            let notices = {commit:"Commit created", create:"Branch created", switch:"Branch switched",
                           refresh:"Repository refreshed", init:"Repository initialized", clone:"Clone complete",
                           push:"Branch pushed", pull:"Branch synchronized", fetch:"Fetch complete",
                           resolve:"Resolution saved and staged", merge:"Merge complete", rename:"Branch renamed", delete:"Merged branch deleted",
                           tag:"Tag created", addRemote:"Remote added", stash:"Changes stashed",
                           apply:"Stash applied", pop:"Stash popped", finish:"Merge committed", abort:"Merge aborted"}
            if (data.warning) notice(data.warning, true)
            else if (notices[op] && Config.data.notifyGit) {
                notice(notices[op], false)
                Hub.notify("Git operation finished")
            }
            if (page === "Changes" && changes.length) {
                let index = prev ? changes.findIndex(f => f.path === prev.path) : 0
                request("working", Math.max(0, index))
            }
        }
        comparison = data.comparison || ""
        selected = graph.nodes.findIndex(c => c.oid === data.selected)
        files = data.files
        body = data.body
        patch = data.patch
        fileIndex = data.fileIndex
        showDetails++
        if (op === "open" && creditsTarget) {
            let path = creditsTarget
            creditsTarget = ""
            if (path === repo.path) codexCredits(path)
        }
        if (["open", "clone", "init", "switch", "commit", "more", "newer", "find", "findOlder", "atHead", "filter", "pull", "merge", "finish"].includes(op))
            locate(selected)
    }
    function date(text) {
        if (!text) return ""
        let stamp = new Date(text)
        if (Config.data.dates === "ISO") return Qt.formatDateTime(stamp,"yyyy-MM-dd HH:mm")
        if (Config.data.dates === "Local") return stamp.toLocaleString(Qt.locale(), Locale.ShortFormat)
        return Qt.formatDateTime(stamp, "dd MMM yyyy  ·  HH:mm")
    }
}
