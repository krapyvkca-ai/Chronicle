import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"
import "../components"

Item {
    id: welcome
    readonly property real axis: intro.y + 41
    property real elapsed: T.introMs
    property bool playing: clock.running || fade.running
    readonly property real front: T.reduced ? 1 : !T.lines ? Number(elapsed >= T.settleMs) : ease((elapsed-T.settleMs)/T.convergeMs)
    readonly property real angle: {
        if (!T.spin || T.reduced) return -360
        if (elapsed <= 200) return -90
        if (elapsed < 1120) return -90 - (270 + T.overshoot)*ease((elapsed-200)/920)
        return -360 - T.overshoot*(1-ease((elapsed-1120)/(T.settleMs-1120)))
    }
    function ease(t) {
        t = Math.max(0, Math.min(1,t))
        return t*t*t*(10 + t*(6*t-15))
    }
    function reveal(i) {
        return ease((elapsed - 2240 - i*76)/244)
    }
    component Lift: Translate {
        required property int phase
        y: 8*(1-welcome.reveal(phase))
    }
    function finish() {
        clock.stop()
        fade.stop()
        elapsed = T.introMs
        opacity = 1
    }
    function play() {
        finish()
        if (!T.motion) return
        if (T.reduced) fade.start()
        else {
            elapsed = 0
            clock.start()
        }
    }
    onVisibleChanged: if (!visible && playing) finish()
    Shortcut { sequence: "Escape"; enabled: welcome.playing && welcome.visible; onActivated: welcome.finish() }
    NumberAnimation {
        id: clock
        target: welcome; property: "elapsed"; from: 0; to: T.introMs
        duration: T.introMs*T.speed
    }
    NumberAnimation { id: fade; target: welcome; property: "opacity"; from: 0; to: 1; duration: 150 }
    onFrontChanged: art.requestPaint()
    function tip(half) { return half - (half-48)*front }
    function nodeSize(x, half) { return 5*ease((x-tip(half))/13) }
    Canvas {
        id: art
        width: parent.width
        height: 218
        y: intro.y - 68
        onWidthChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        Connections { target: T; function onAccentChanged() { art.requestPaint() } }
        onPaint: {
            let ctx = getContext("2d")
            ctx.reset()
            let mid = width/2, head = welcome.tip(mid)
            if (!welcome.front || mid <= 190) return
            // Local coordinates run from the outer edge (mid) inward to 48.
            // Split the original cubic at the moving tip using de Casteljau.
            for (let flip of [-1,1]) {
                ctx.save()
                ctx.translate(mid,109)
                ctx.scale(flip,1)
                for (let k = -1; k <= 1; k++) {
                    let ink = k === flip ? T.green : T.accent
                    let bend = Math.max(118,mid*(0.43+k*0.08))
                    let y = k*59, start = bend+65, end = bend-70
                    let gradient = ctx.createLinearGradient(45,0,mid,0)
                    gradient.addColorStop(0,T.alpha(ink,0.10))
                    gradient.addColorStop(0.42,T.alpha(ink,0.52))
                    gradient.addColorStop(1,T.alpha(ink,0.10))
                    ctx.strokeStyle = gradient
                    ctx.lineWidth = 2
                    ctx.lineCap = "round"
                    ctx.beginPath()
                    ctx.moveTo(mid,y)
                    ctx.lineTo(Math.max(head,start),y)
                    if (head < start) {
                        let t = Math.min(1,(start-head)/(start-end))
                        let mix = (a,b) => a+(b-a)*t
                        let a = mix(start,bend-5), b = mix(bend-5,bend), c = mix(bend,end)
                        let d = mix(a,b), e = mix(b,c)
                        ctx.bezierCurveTo(a,y,d,y*(1-t*t),mix(d,e),y*(1-t*t*(3-2*t)))
                        if (head < end) ctx.lineTo(head,0)
                    }
                    ctx.stroke()
                    let nodes = k ? [start+13,start+(mid-start)*0.68] : [mid*0.24,mid*0.52,mid*0.75]
                    for (let x of nodes) {
                        let r = welcome.nodeSize(x,mid)
                        if (!r || x > mid-6) continue
                        ctx.beginPath()
                        ctx.arc(x,y,r,0,2*Math.PI)
                        ctx.fillStyle = T.bg
                        ctx.fill()
                        ctx.stroke()
                    }
                }
                ctx.restore()
            }
        }
    }
    ColumnLayout {
        id: intro
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(8, (parent.height-height) * 0.41)
        width: Math.min(520, parent.width-50)
        spacing: 0
        Image {
            rotation: welcome.angle
            transformOrigin: Item.Center
            smooth: true
            source: "../../assets/chronicle.svg"
            sourceSize: Qt.size(200,200)
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 82
            Layout.preferredHeight: 82
        }
        LabelText {
            opacity: welcome.reveal(0)
            transform: Lift { phase: 0 }
            enabled: opacity > 0.5
            text: "Chronicle"
            Layout.topMargin: 12
            Layout.alignment: Qt.AlignHCenter
            font { pixelSize: 45; weight: Font.Bold; letterSpacing: -1.5 }
        }
        LabelText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            color: T.sub
            opacity: welcome.reveal(1)
            transform: Lift { phase: 1 }
            enabled: opacity > 0.5
            text: "Every commit tells a story. Chronicle brings it to life."
            font.pixelSize: 16
        }
        RowLayout {
            opacity: welcome.reveal(2)
            transform: Lift { phase: 2 }
            enabled: opacity > 0.5
            Layout.topMargin: 32
            Layout.fillWidth: true
            spacing: 12
            ActionButton {
                text: "Open Repository"
                primary: true
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                size: 14
                onClicked: Store.choose(false)
            }
            ActionButton {
                text: "Initialize Repository"
                symbol: "add"
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                size: 14
                onClicked: Store.choose(true)
            }
        }
        RowLayout {
            opacity: welcome.reveal(3)
            transform: Lift { phase: 3 }
            enabled: opacity > 0.5
            Layout.topMargin: 18
            Layout.bottomMargin: 8
            LabelText { text: "Recent Repositories"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            ActionButton { opacity: welcome.reveal(4); transform: Lift { phase: 4 } enabled: opacity > 0.5; quiet: true; text: "Workspace"; onClicked: Store.go("Workspace") }
            ActionButton { opacity: welcome.reveal(4); transform: Lift { phase: 4 } enabled: opacity > 0.5; quiet: true; text: "Clone"; symbol: "add"; onClicked: Store.cloneRepo() }
            ActionButton { opacity: welcome.reveal(4); transform: Lift { phase: 4 } enabled: opacity > 0.5; quiet: true; text: "Agent Hub"; onClicked: Store.go("Agent Hub") }
        }
        Panel {
            Layout.fillWidth: true
            opacity: welcome.reveal(3)
            transform: Lift { phase: 3 }
            enabled: opacity > 0.5
            Layout.preferredHeight: Math.max(76, Math.min(3, Store.recent.length) * 58 + 10)
            LabelText {
                anchors.centerIn: parent
                text: "Your recently opened projects will appear here."
                color: T.sub
                visible: !Store.recent.length
            }
            ListView {
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                model: Store.recent
                ScrollBar.vertical: ScrollBar {}
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 58
                    radius: 8
                    color: hover.containsMouse ? T.hover : "transparent"
                    RowLayout {
                        anchors { fill: parent; margins: 12 }
                        spacing: 14
                        Glyph { name: "folder" }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            LabelText { text: modelData.name; Layout.fillWidth: true; font.weight: Font.DemiBold }
                            LabelText { text: modelData.path; Layout.fillWidth: true; font.pixelSize: 12; color: T.sub; elide: Text.ElideMiddle }
                        }
                        Glyph { name: "right" }
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Store.request("open", modelData.path)
                    }
                }
            }
        }
    }
    LabelText {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: welcome.height < 680 ? 10 : 24 }
        opacity: welcome.reveal(6)
        transform: Lift { phase: 6 }
        enabled: opacity > 0.5
        text: "Nexus    /    " + Qt.application.version
        color: T.sub
        font.pixelSize: 12
    }
    AgentIndicator {
        anchors { left: parent.left; top: parent.top; margins: 20 }
        visible: Hub.enabled && Hub.indicator && !!Hub.latest
        opacity: welcome.reveal(4)
    }
    ActionButton {
        anchors { right: parent.right; top: parent.top; margins: 20 }
        opacity: welcome.reveal(5)
        transform: Lift { phase: 5 }
        enabled: opacity > 0.5
        symbol: "settings"
        quiet: true
        tip: "Settings"
        onClicked: Store.go("Settings")
    }
}
