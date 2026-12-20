pragma Singleton
import QtQuick

QtObject {
    id: settings
    // One schema drives search, defaults, reset and serialization.
    readonly property var groups: ({
        General: [
            ["start","Startup page","Welcome",["Welcome","Workspace","Agent Hub","Settings"]],
            ["reopen","Reopen last repository",false],
            ["geometry","Restore window size and position",true],
            ["confirmStage","Confirm every whole-file stage or unstage",false]
        ],
        Appearance: [
            ["theme","Theme","Dark",["Dark","Light","System"]],
            ["accent","Accent color","","color"],
            ["uiScale","Interface scale",1,[0.9,1,1.1,1.25]],
            ["textSize","Text size",0,[-1,0,1,2]],
            ["density","Control spacing","Comfortable",["Compact","Comfortable","Spacious"]]
        ],
        Motion: [
            ["animations","Enable animations",true],
            ["reduced","Reduced Motion",false],
            ["startup","Startup animation",true],
            ["spin","Inertial logo rotation",true],
            ["lines","Draw graph lines",true],
            ["pages","Page transitions",true],
            ["graphMotion","Graph animations",true],
            ["pulse","Agent indicator animations",true],
            ["speed","Animation speed","Normal",["Slow","Normal","Fast"]]
        ],
        Git: [
            ["gitPath","Git executable","","path"],
            ["fetchMinutes","Automatic fetch interval (minutes)",15,[5,15,30,60]],
            ["minimap","Show history minimap",true],
            ["dates","Date and time","Readable",["Readable","ISO","Local"]],
            ["diff","Preferred diff","Unified",["Unified","Split"]]
        ],
        Agents: [
            ["enabled","Local agent integration",true],
            ["indicator","Activity indicator",true],
            ["remember","Save last 20 task summaries locally",false],
            ["codexEnabled","Codex",true],["codexPath","Codex executable","","path"],
            ["claudeEnabled","Claude Code",true],["claudePath","Claude executable","","path"],
            ["opencodeEnabled","OpenCode",true],["opencodePath","OpenCode executable","","path"]
        ],
        Notifications: [
            ["notifyTasks","Agent task results",true],
            ["notifyErrors","Error notifications",true],
            ["notifyGit","Git operation results",true],
            ["internal","In-app notifications",true],
            ["desktop","System notifications",false]
        ],
        Performance: [
            ["mode","Rendering mode","Balanced",["Quality","Balanced","Performance"]],
            ["history","Initial commits on next open",4000,[500,1000,2000,4000]],
            ["cache","Reuse the last history layout",true]
        ],
        About: []
    })
    property var data: defaults()
    property bool loaded: false
    property bool systemLight: Qt.styleHints.colorScheme === Qt.Light
    onSystemLightChanged: if (loaded && data.theme === "System") T.light = systemLight
    function defaults() {
        let result = {fetchApproval:""}
        for (let category of Object.keys(groups))
            for (let item of groups[category]) result[item[0]] = item[2]
        return result
    }
    function load(prefs) {
        let next = defaults()
        next.theme = prefs.light ? "Light" : "Dark"
        next.uiScale = prefs.uiScale
        next.animations = prefs.animations
        let saved = {}
        try { saved = JSON.parse(prefs.options) || {} } catch(e) {}
        for (let category of Object.keys(groups))
            for (let [key,label,base,choices] of groups[category]) {
                let value = saved[key]
                if (typeof value !== typeof base || (Array.isArray(choices) && !choices.includes(value))) continue
                if (key === "accent" && value && !/^#[0-9a-f]{6}$/i.test(value)) continue
                next[key] = value
            }
        if (typeof saved.fetchApproval === "string") next.fetchApproval = saved.fetchApproval
        loaded = true
        data = next
        apply(true)
        Hub.initialize()
    }
    function set(key,value) {
        let next = Object.assign({},data)
        next[key] = value
        data = next
        apply(key === "gitPath" || groups.Agents.some(item => item[0] === key))
        if (key === "remember" && !value) { Hub.archive=[]; Hub.storage.saved="[]" }
    }
    function reset(category) {
        let next = Object.assign({},data)
        for (let [key,label,value] of groups[category]) next[key] = value
        if (category === "Git") next.fetchApproval = ""
        if (category === "Agents") {
            Hub.links = []
            Hub.storage.connections = "[]"
            Hub.clearHistory()
        }
        data = next
        apply(category === "Agents" || category === "Git")
    }
    function apply(discovery) {
        T.motion = data.animations
        T.reduced = data.reduced
        T.light = data.theme === "System" ? systemLight : data.theme === "Light"
        T.custom = data.accent
        T.scale = data.uiScale
        for (let k of ["pages","graphMotion","startup","spin","lines"]) T[k] = data[k]
        T.speed = data.speed === "Slow" ? 1.32 : data.speed === "Fast" ? 0.7 : 1
        for (let k of ["enabled","indicator","pulse","remember","notifyTasks","notifyErrors"]) Hub[k] = data[k]
        if (discovery) {
            let options = {gitPath:data.gitPath}
            for (let entry of groups.Agents) options[entry[0]] = data[entry[0]]
            Hub.send("discover", options)
        }
    }
}
