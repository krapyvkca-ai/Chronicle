pragma Singleton
import QtQuick
import QtCore

QtObject {
    id: hub
    property var agents: []
    property var sessions: []
    property var running: sessions.filter(s => !s.end)
    property var latest: running[0] || sessions[0] || null
    property bool desktop: false
    property bool pending: false
    function notify(message) {
        if (Config.data.desktop && desktop) send("notify", message)
    }
    property string selection
    property double now: Date.now()
    property var links: []
    property bool enabled: true
    property bool indicator: true
    property bool pulse: true
    property bool notifyTasks: true
    property bool notifyErrors: true
    property bool remember: false
    property var archive: []
    property var history: sessions.concat(archive.filter(a => !sessions.some(s => s.id === a.id)))
    property Settings storage: Settings {
        category: "hub"
        property string saved: "[]"
        property string connections: "[]"
    }
    function initialize() {
        try {
            links = JSON.parse(storage.connections)
            if (remember) archive = JSON.parse(storage.saved)
        } catch(e) { archive = []; links = [] }
    }
    function link(key, path) {
        if (!links.some(l => l.key === key && l.path === path))
            links = links.concat([{key, path}])
        storage.connections = JSON.stringify(links)
    }
    function unlink(key, path) {
        links = links.filter(l => l.key !== key || l.path !== path)
        storage.connections = JSON.stringify(links)
    }
    property Timer clock: Timer {
        interval: 650
        repeat: true
        running: hub.running.length > 0
        onTriggered: {
            hub.now = Date.now()
            if (!hub.pending) hub.send("poll")
        }
    }
    function send(action, value) {
        pending = true
        Store.dispatch(JSON.stringify({hub:action, value:value}))
    }
    function accept(data) {
        pending = false
        if (data.desktop !== undefined) desktop = data.desktop
        if (data.hub === "notify") { if (data.error) desktop = false; return }
        if (data.error) Store.notice(data.error, true)
        if (data.agents) agents = data.agents
        if (!data.sessions) return
        now = Date.now()
        for (let item of data.sessions) {
            if (item.end && !sessions.some(s => s.id === item.id && s.end)) {
                if (remember) {
                    archive = [Object.assign({},item,{answer:"",files:[],events:[]})].concat(archive).slice(0,20)
                    storage.saved = JSON.stringify(archive)
                }
                if (item.status === "Failed" ? notifyErrors : notifyTasks) {
                    notify(item.status === "Failed" ? "Operation failed" : "Agent task finished")
                    Store.notice(item.name + "  ·  " + item.repo + "  ·  " + item.status, false)
                }
            }
        }
        sessions = data.sessions
        if (data.hub === "launch" && !data.error && sessions.length) selection = sessions[0].id
    }
    function clearHistory() {
        archive = []
        storage.saved = "[]"
        send("clear")
    }
    function duration(s) {
        let t = Math.max(0, Math.floor(((s.end || now)-s.start)/1000))
        return Math.floor(t/60) + "m " + (t%60) + "s"
    }
    function state(a) {
        let live = running.find(s => s.key === a.key)
        return live ? live.status : a.path ? "Idle" : "Offline"
    }
    function ink(status) {
        return ({"Working":T.green,"Completed":T.green,"Failed":T.red,
                 "Waiting for approval":T.gold,"Idle":T.accent})[status] || T.sub
    }
}
