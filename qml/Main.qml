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
    width: prefs.savedWidth
    height: prefs.savedHeight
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
        property string paths: "[]"
    }
    Component.onCompleted: {
        T.light = prefs.light
        T.motion = prefs.animations
        T.scale = prefs.uiScale
        try { Store.recent = JSON.parse(prefs.paths) } catch (e) { Store.recent = [] }
        if (initialPath) Store.request("open", initialPath)
    }
    onClosing: {
        if (visibility === Window.Windowed) {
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
        function onRecentChanged() { prefs.paths = JSON.stringify(Store.recent) }
        function onDispatch(message) { bridge.send(message) }
        function onNotice(message, error) {
            if (error) { modal.present("Git operation failed", message, "", ""); return }
            toast.message = message
            toast.showing = true
            dismiss.restart()
        }
        function onChoose(init) { folder.createRepo = init; folder.open() }
        function onConfirm(heading, detail, op, value) { modal.present(heading, detail, op, value) }
        function onNewBranch() { modal.present("New branch", "Create a local branch at HEAD. Your current branch will stay active.", "create", "") }
        function onPageChanged() { transition.restart() }
    }
    Shortcut { sequence: "Ctrl+O"; onActivated: Store.choose(false) }
    Shortcut { sequence: "Ctrl+R"; enabled: window.workspace; onActivated: Store.request("refresh") }
    Shortcut { sequence: "Ctrl+,"; onActivated: Store.go("Settings") }
    FolderDialog {
        id: folder
        property bool createRepo
        title: createRepo ? "Initialize a Git repository in this folder" : "Open Repository"
        onAccepted: {
            let path = bridge.localPath(selectedFolder)
            if (createRepo) Store.confirm("Initialize repository?", "Create a new Git repository in\n" + path + "?", "init", path)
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
            visible: window.workspace
            width: !visible ? 0 : desktop.width < 1020 ? 64 : 207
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
            x: rail.width + (window.workspace ? 20 : 0)
            y: topbar.height
            width: parent.width - x - (window.workspace ? 20 : 0)
            height: parent.height - y - (window.workspace ? 18 : 0)
            Welcome { anchors.fill: parent; visible: Store.page === "Welcome" }
            History { anchors.fill: parent; visible: ["Overview","History"].includes(Store.page) }
            Changes { anchors.fill: parent; visible: Store.page === "Changes" }
            Branches { anchors.fill: parent; visible: Store.page === "Branches" }
            Preferences { anchors.fill: parent; visible: Store.page === "Settings" }
            NumberAnimation { id: transition; target: pages; property: "opacity"; from: 0.36; to: 1; duration: T.ms }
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
            duration: 1200
            running: T.motion && Store.busy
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
            branchName.clear()
            open()
            if (op === "create") branchName.forceActiveFocus()
        }
        function submit() {
            if (op === "clear") Store.recent = []
            else if (op) Store.request(op, op === "create" ? branchName.text : value)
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
                visible: modal.op === "create"
                color: T.text
                placeholderText: "Branch name"
                placeholderTextColor: T.sub
                padding: 10
                font.pixelSize: 14
                background: Rectangle { color: T.canvas; border.color: T.accent; radius: 7 }
                onAccepted: if (text.trim()) modal.submit()
            }
            RowLayout {
                Item { Layout.fillWidth: true }
                ActionButton { text: "Cancel"; visible: !!modal.op; quiet: true; onClicked: modal.close() }
                ActionButton {
                    text: modal.op ? "Confirm" : "Close"
                    primary: true
                    enabled: modal.op !== "create" || branchName.text.trim()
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
        Behavior on y { NumberAnimation { duration: T.ms; easing.type: Easing.OutCubic } }
        LabelText { id: notification; anchors.centerIn: parent; text: toast.message; font.weight: Font.DemiBold }
        Timer { id: dismiss; interval: 2400; onTriggered: toast.showing = false }
    }
}
