import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import "themes"
import "components"
import "pages"

ApplicationWindow {
    id: window
    title: (Store.repo.name && workspace ? Store.repo.name + "  —  " : "") + "Chronicle"
    visible: true
    width: 1280
    height: 800
    minimumWidth: 820
    minimumHeight: 590
    color: T.bg
    font.family: "sans-serif"
    property bool workspace: !!Store.repo.name && Store.page !== "Welcome" &&
                             !(Store.page === "Settings" && Store.previous === "Welcome")
    property real factor: Math.min(T.scale, width / 820, height / 590)
    Settings {
        id: prefs
        category: "desktop"
        property int savedWidth: 1280
        property int savedHeight: 800
        property bool light: false
        property real uiScale: 1
        property bool animations: true
        property int savedX: -100000
        property int savedY: -100000
        property string options: "{}"
        property string paths: "[]"
    }
    Component.onCompleted: {
        Config.load(prefs)
        if (Config.data.geometry) {
            width = prefs.savedWidth
            height = prefs.savedHeight
            if (Qt.platform.pluginName !== "wayland" && Qt.application.screens.some(s =>
                    prefs.savedX >= s.virtualX && prefs.savedX < s.virtualX+s.width-64 &&
                    prefs.savedY >= s.virtualY && prefs.savedY < s.virtualY+s.height-64)) {
                x = prefs.savedX
                y = prefs.savedY
            }
        }
        try { Store.recent = JSON.parse(prefs.paths).filter(r => r && typeof r.path === "string").map(r => Object.assign({name:r.path.split("/").pop()}, r)) } catch (e) { Store.recent = [] }
        let path = initialPath || (Config.data.reopen ? Store.recent[0]?.path : "")
        if (path) Store.request("open", path)
        else if (Config.data.start !== "Welcome") Store.go(Config.data.start)
        else if (T.startup) welcomeView.play()
    }
    Timer {
        interval: Config.data.fetchMinutes*60000
        repeat: true
        running: Store.autoFetch
        onTriggered: if (Store.autoFetch && !Store.busy && !Store.editingMerge && !modal.visible && !Hub.running.length)
            Store.request("fetch","origin")
    }
    Connections {
        target: Config
        function onDataChanged() { if (Config.loaded) prefs.options = JSON.stringify(Config.data) }
    }
    property bool closeApproved: false
    onClosing: event => {
        if (Store.busy) {
            event.accepted = false
            Store.notice("Wait for the active operation or cancel it first.", false)
            return
        }
        if (Hub.running.length && !closeApproved) {
            event.accepted = false
            Store.confirm("Quit Chronicle?", "Stop active agent processes and discard any unsaved merge draft?", "quit", "")
            return
        }
        if (Store.editingMerge && !closeApproved) {
            event.accepted = false
            Store.confirm("Close Chronicle?", "Discard the unsaved merge draft?", "quit", "")
            return
        }
        if (Config.data.geometry && visibility === Window.Windowed) {
            prefs.savedX = x
            prefs.savedY = y
            prefs.savedWidth = width
            prefs.savedHeight = height
        }
        prefs.sync()
    }
    Connections {
        target: T
        function onMotionChanged() { prefs.animations = T.motion }
        function onScaleChanged() { prefs.uiScale = T.scale }
        function onLightChanged() { prefs.light = T.light }
    }
    Connections {
        target: bridge
        function onReceived(message) { Store.accept(message) }
    }
    Connections {
        target: Store
        function onRepoChanged() { toast.showing = false }
        function onRecentChanged() { prefs.paths = JSON.stringify(Store.recent) }
        function onDispatch(message) { bridge.send(message) }
        function onNotice(message, error) {
            if (error) {
                if (Config.data.notifyErrors) Hub.notify("Operation failed")
                modal.present("Operation failed", message, "", "")
                return
            }
            if (!Config.data.internal) return
            toast.message = message
            toast.showing = true
            dismiss.restart()
        }
        function onChoose(init) { folder.createRepo = init; folder.cloning = false; folder.open() }
        function onExportFolder(archive) { destination.archive = archive; destination.open() }
        function onCloneRepo() { folder.cloning = true; folder.open() }
        function onConfirm(heading, detail, op, value) { modal.present(heading, detail, op, value) }
        function onNewBranch() { modal.present("New branch", "Create a local branch at HEAD. Your current branch will stay active.", "create", "") }
        function onPreviewIntro() { Store.go("Welcome"); transition.stop(); pages.opacity=1; welcomeView.play() }
        function onPageChanged() { transition.restart() }
    }
    Shortcut { sequence: "Ctrl+J"; onActivated: Store.go("Agent Hub") }
    Shortcut { sequence: "Ctrl+O"; onActivated: Store.choose(false) }
    Shortcut { sequence: "Ctrl+R"; enabled: window.workspace; onActivated: Store.request("refresh") }
    Shortcut { sequence: "Ctrl+,"; onActivated: Store.go("Settings") }
    Shortcut { sequence: "Ctrl+K"; onActivated: Store.go("Workspace") }
    Shortcut { sequence: "Ctrl+1"; enabled: window.workspace; onActivated: Store.go("Overview") }
    Shortcut { sequence: "Ctrl+2"; enabled: window.workspace; onActivated: Store.go("History") }
    Shortcut { sequence: "Ctrl+3"; enabled: window.workspace; onActivated: Store.go("Changes") }
    FolderDialog {
        id: destination
        property bool archive
        title: "Export to a folder outside the repository"
        onAccepted: Store.request("export", {folder:bridge.localPath(selectedFolder),archive:archive})
    }
    FolderDialog {
        id: folder
        property bool createRepo
        property bool cloning
        title: cloning ? "Choose an empty folder for the clone" : createRepo ? "Initialize a Git repository in this folder" : "Open Repository"
        onAccepted: {
            let path = bridge.localPath(selectedFolder)
            if (cloning) Store.confirm("Clone into this empty folder?", path + "\n\nUse HTTPS without credentials, SSH or an absolute local path.", "clone", path)
            else if (createRepo) Store.confirm("Initialize repository?", "Create a new Git repository in\n" + path + "?", "init", path)
            else Store.request("open", path)
        }
    }
    Item {
        id: desktop
        width: window.width/window.factor
        height: window.height/window.factor
        scale: window.factor
        transformOrigin: Item.TopLeft
        Sidebar {
            id: rail
            opacity: window.workspace ? 1 : 0
            enabled: window.workspace
            visible: opacity > 0
            width: desktop.width < 1020 ? 64 : 207
            transform: Translate { x: (rail.opacity-1)*18 }
            Behavior on opacity { NumberAnimation { duration: T.pageMs; easing.type: T.curve } }
            height: parent.height
        }
        Topbar {
            id: topbar
            visible: window.workspace
            x: rail.width+20
            width: parent.width-x-20
            height: visible ? 74 : 0
        }
        Item {
            id: pages
            x: window.workspace ? rail.width + 20 : 0
            y: topbar.height
            width: parent.width - x - (window.workspace ? 20 : 0)
            height: parent.height - y - (window.workspace ? 18 : 0)
            Workspace { id: workspaceView; anchors.fill: parent; visible: Store.page === "Workspace" }
            Welcome { id: welcomeView; anchors.fill: parent; visible: Store.page === "Welcome" }
            History { anchors.fill: parent; visible: ["Overview","History"].includes(Store.page) }
            Changes { anchors.fill: parent; visible: Store.page === "Changes" }
            Branches { id: branchView; anchors.fill: parent; visible: Store.page === "Branches" }
            TimeMachine { anchors.fill: parent; visible: Store.page === "Time Machine" }
            Contributors { anchors.fill: parent; visible: Store.page === "Contributors" }
            MergeStudio { id: studioView; anchors.fill: parent; visible: Store.page === "Merge Studio" }
            AgentHub { id: hubView; anchors.fill: parent; visible: Store.page === "Agent Hub" }
            Preferences { id: preferences; anchors.fill: parent; visible: Store.page === "Settings" }
            NumberAnimation { id: transition; target: pages; property: "opacity"; from: 0.62; to: 1; duration: T.pageMs; easing.type: T.curve }
        }
    }
    Rectangle {
        id: busyBar
        visible: Store.busy
        height: 2
        width: parent.width*0.32
        color: T.accent
        NumberAnimation on x {
            from: -busyBar.width; to: window.width; loops: Animation.Infinite
            duration: 1200*T.speed
            running: T.animate && Store.busy
        }
    }
    Panel {
        id: activity
        visible: Store.busy && delayElapsed
        property bool delayElapsed: false
        width: busyText.implicitWidth + 36
        height: 48
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 17
        border.color: T.accent
        Timer { interval: 240; running: Store.busy; onTriggered: activity.delayElapsed = true }
        Connections { target: Store; function onBusyChanged() { if (!Store.busy) activity.delayElapsed = false } }
        Row {
            id: busyText
            anchors.centerIn: parent
            spacing: 12
            LabelText { height: 34; text: "Working  ·  " + Store.task + "…" }
            ActionButton { visible: ["fetch","survey","contributors","findOlder"].includes(Store.task); text: "Cancel"; onClicked: Store.dispatch("cancel") }
        }
    }
    Popup {
        id: modal
        anchors.centerIn: Overlay.overlay
        width: 440
        padding: 22
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape
        property string op
        property var value
        function present(heading, detail, action, payload) {
            op = action
            value = payload
            headingText.text = heading
            detailText.text = detail
            branchName.text = action === "group" ? (payload.group || "") : action === "rename" ? payload : ""
            remoteUrl.clear()
            open()
            if (branchName.visible) branchName.forceActiveFocus()
        }
        function submit() {
            if (op === "quit") { window.closeApproved = true; window.close() }
            else if (op === "launch" || op === "stop") { Hub.send(op,value); value = null }
            else if (op === "setting") Config.set(value.key,value.data)
            else if (op === "resetCategory") Config.reset(value)
            else if (op === "clearHistory") Hub.clearHistory()
            else if (op === "clear") Store.recent = []
            else if (op === "group") Store.updateProject(value.path, {group:branchName.text.trim()})
            else if (op === "forget") Store.recent = Store.recent.filter(r => r.path !== value)
            else if (op === "clone") Store.request(op, {path:value, url:branchName.text.trim()})
            else if (op === "rename") Store.request(op, {old:value, name:branchName.text.trim()})
            else if (op === "addRemote") Store.request(op, {name:branchName.text.trim(), url:remoteUrl.text.trim()})
            else if (op) Store.request(op, branchName.visible ? branchName.text.trim() : value)
            close()
        }
        background: Panel {}
        Overlay.modal: Rectangle { color: "#8507080c" }
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: T.ms } }
        contentItem: ColumnLayout {
            spacing: 16
            LabelText { id: headingText; font {pixelSize: 19; weight: Font.DemiBold} }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(220, detailText.implicitHeight)
                contentWidth: availableWidth
                LabelText { id: detailText; width: parent.width; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone }
            }
            TextField {
                id: branchName
                Layout.fillWidth: true
                visible: ["create","rename","stash","tag","clone","addRemote","group"].includes(modal.op)
                color: T.text
                placeholderText: ({tag:"Tag name", clone:"Repository URL", stash:"Optional stash message", group:"Group name", addRemote:"Remote name"})[modal.op] || "Branch name"
                placeholderTextColor: T.sub
                padding: 10
                font.pixelSize: 14
                background: Rectangle { color: T.canvas; border.color: T.accent; radius: 7 }
                onAccepted: if (submitButton.enabled) modal.submit()
            }
            Field {
                id: remoteUrl
                visible: modal.op === "addRemote"
                placeholderText: "Remote URL without credentials"
                Layout.fillWidth: true
                onAccepted: if (submitButton.enabled) modal.submit()
            }
            RowLayout {
                Item { Layout.fillWidth: true }
                ActionButton { text: "Cancel"; visible: !!modal.op; quiet: true; onClicked: modal.close() }
                ActionButton {
                    id: submitButton
                    text: modal.op ? "Confirm" : "Close"
                    primary: true
                    enabled: !Store.busy && (!branchName.visible || !!branchName.text.trim() || ["group","stash"].includes(modal.op))
                             && (!remoteUrl.visible || !!remoteUrl.text.trim())
                    onClicked: modal.submit()
                }
            }
        }
    }
    Rectangle {
        id: toast
        property string message
        property bool showing: false
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - (showing ? 72 : 58)
        height: 42
        width: notification.implicitWidth + 36
        radius: 11
        color: T.tint
        border.color: T.accent
        opacity: showing ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: T.ms } }
        Behavior on y { NumberAnimation { duration: T.ms; easing.type: T.curve } }
        LabelText { id: notification; anchors.centerIn: parent; text: toast.message; font.weight: Font.DemiBold }
        Timer { id: dismiss; interval: 2400; onTriggered: toast.showing = false }
    }
}
