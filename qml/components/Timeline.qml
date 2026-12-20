import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

Panel {
    id: timeline
    objectName: "timeline"
    property var dataSet: Store.graph
    property int count: dataSet.nodes.length
    property string lastPath
    property bool resetting: false
    property real zoom: 1
    property real scrollX: 0
    property real topOffset: 0
    property real step: zoom * 164
    property bool fitting: false
    property real pitch: Math.min(112 * Math.min(1.5, Math.sqrt(zoom) * 1.2),
                                  Math.max(fitting ? 0 : 68, plot.height / Math.max(1, dataSet.lanes)))
    property real strip: (count - 1) * step + 190
    property real totalHeight: Math.max(1, dataSet.lanes) * pitch
    property real pulse: 1
    property bool animatePan: true
    property int hoverIndex: -1
    property real pivot: 0
    property real anchorPosition: 0
    property bool zooming: false
    function xAt(i) { return 95 + i * step - scrollX + Math.max(0, (plot.width - strip) / 2) }
    function yAt(lane) {
        return (lane + 0.5) * pitch - topOffset + Math.max(0, (plot.height - totalHeight) / 2)
    }
    function clampX(val) { return Math.max(0, Math.min(val, strip - plot.width)) }
    function clampY(val) { return Math.max(0, Math.min(val, totalHeight - plot.height)) }
    function focusOn(i) {
        if (i < 0 || !dataSet.nodes[i]) return
        animatePan = true
        scrollX = clampX(95 + i * step - plot.width * 0.62)
        topOffset = clampY((dataSet.nodes[i].lane + 0.5) * pitch - plot.height * 0.5)
    }
    function fit() {
        scaleTo(Math.min(1.3, (plot.width - 190) / Math.max(1, (count - 1) * 164)),
                plot.width / 2, true)
    }
    function scaleTo(z, px, fitAll = false) {
        fitting = fitAll
        if (fitAll) topOffset = 0
        hoverIndex = -1
        pivot = px
        anchorPosition = (px - xAt(0)) / step
        zooming = true
        animatePan = false
        zoom = Math.max(0.000001, Math.min(2.3, z))
        endZoom.restart()
    }
    Timer {
        id: endZoom
        interval: T.graphMs + 20
        onTriggered: { timeline.zooming = false; timeline.animatePan = true }
    }
    function hit(x, y) {
        let i = Math.round((x - xAt(0)) / step)
        if (i < 0 || i >= count) return -1
        let dy = y - yAt(dataSet.nodes[i].lane)
        return Math.abs(xAt(i) - x) < Math.min(78, step * 0.49 + 5)
                && dy > -Math.min(42, pitch/2) && dy < Math.min(53, pitch/2) ? i : -1
    }
    Behavior on zoom { enabled: !timeline.resetting; NumberAnimation { duration: T.graphMs; easing.type: T.curve } }
    Behavior on scrollX { enabled: timeline.animatePan; NumberAnimation { duration: T.graphMs; easing.type: T.curve } }
    Behavior on topOffset { enabled: timeline.animatePan; NumberAnimation { duration: T.graphMs; easing.type: T.curve } }
    onScrollXChanged: { hoverIndex = -1; plot.requestPaint() }
    onTopOffsetChanged: { hoverIndex = -1; plot.requestPaint() }
    onPulseChanged: plot.requestPaint()
    onHoverIndexChanged: plot.requestPaint()
    onZoomChanged: {
        if (zooming) {
            scrollX = clampX(95 + anchorPosition * step - pivot)
            topOffset = clampY(topOffset)
        }
        plot.requestPaint()
    }
    onPitchChanged: plot.requestPaint()
    onDataSetChanged: {
        if (Store.repo.path && lastPath !== Store.repo.path) {
            lastPath = Store.repo.path
            resetting = true
            fitting = false
            zoom = 1
            resetting = false
        }
        hoverIndex = -1
        plot.requestPaint()
    }
    Connections {
        target: Store
        function onLocate(index) {
            center.index = index
            center.restart()
        }
        function onSelectedChanged() { selection.restart(); plot.requestPaint() }
    }
    Timer {
        id: center
        property int index
        interval: 45
        onTriggered: {
            if (timeline.count > 0 && timeline.zoom <= 1 && timeline.count <= 12 && timeline.dataSet.lanes <= 2) {
                let fitX = (plot.width - 190) / Math.max(1, (timeline.count-1) * 164)
                if (fitX >= 0.57 && fitX < 1) {
                    timeline.scaleTo(fitX, plot.width / 2)
                    return
                }
            }
            timeline.focusOn(index)
        }
    }
    Connections { target: T; function onAccentChanged() { plot.requestPaint() } }
    NumberAnimation { id: selection; target: timeline; property: "pulse"; from: 0; to: 1; duration: T.graphMs; easing.type: T.curve }
    RowLayout {
        id: toolbar
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; topMargin: 10 }
        height: 36
        spacing: 5
        LabelText { text: (Store.repo.author || Store.repo.filterRef?.replace(/^refs\/(heads|remotes)\//, "")) || "Commit history"; Layout.maximumWidth: 145; font { pixelSize: 16; weight: Font.DemiBold } }
        LabelText { text: timeline.count + (Store.repo.more ? "+" : ""); color: T.sub; Layout.leftMargin: 5 }
        ActionButton {
            visible: !!Store.repo.more
            text: "Earlier"
            quiet: true
            onClicked: Store.request("more")
        }
        ActionButton { visible: !!Store.repo.offset; text: "Newer"; quiet: true; onClicked: Store.request("newer") }
        Item { Layout.fillWidth: true }
        ActionButton { symbol: "minus"; tip: "Zoom out"; quiet: true; onClicked: timeline.scaleTo(timeline.zoom / 1.25, plot.width / 2) }
        ActionButton {
            text: timeline.zoom < 0.01 ? "<1%" : Math.round(timeline.zoom * 100) + "%"
            tip: "Reset Zoom"
            quiet: true
            size: 12
            Layout.preferredWidth: 56
            onClicked: timeline.scaleTo(1, plot.width / 2)
        }
        ActionButton { symbol: "add"; tip: "Zoom in"; quiet: true; onClicked: timeline.scaleTo(timeline.zoom * 1.25, plot.width / 2) }
        Rule { Layout.preferredHeight: 20; Layout.leftMargin: 5; Layout.rightMargin: 5 }
        ActionButton { symbol: "fit"; tip: "Fit to View"; quiet: true; onClicked: timeline.fit() }
        ActionButton {
            text: "HEAD"
            symbol: "target"
            enabled: !!Store.repo.head
            onClicked: {
                if (timeline.dataSet.headIndex < 0) Store.request("atHead")
                else { Store.pick(timeline.dataSet.headIndex); timeline.focusOn(timeline.dataSet.headIndex) }
            }
        }
    }
    Rule { anchors { top: toolbar.bottom; topMargin: 10; left: parent.left; right: parent.right } }
    Canvas {
        id: plot
        property string mode: Config.data.mode
        antialiasing: mode !== "Performance"
        onModeChanged: requestPaint()
        objectName: "graphPlot"
        anchors { left: parent.left; right: parent.right; top: toolbar.bottom; bottom: parent.bottom
                  margins: 2; topMargin: 12; bottomMargin: mini.visible ? 39 : 10 }
        onWidthChanged: {
            if (timeline.fitting && timeline.count > 0) Qt.callLater(timeline.fit)
            else if (timeline.xAt(Store.selected) > width - 84) {
                center.index = Store.selected
                center.restart()
            }
            else if (timeline.scrollX > timeline.clampX(timeline.scrollX))
                timeline.scrollX = timeline.clampX(timeline.scrollX)
            requestPaint()
        }
        onHeightChanged: { timeline.topOffset = timeline.clampY(timeline.topOffset); requestPaint() }
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            let ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = T.alpha(T.sub, 0.17)
            for (let x = 12; mode !== "Performance" && x < width; x += 24)
                for (let y = 14; y < height; y += 24) ctx.fillRect(x, y, 1.25, 1.25)
            let d = timeline.dataSet, nodes = d.nodes, len = nodes.length
            if (!len) return
            let gap = timeline.step, h = timeline.pitch
            let x0 = timeline.xAt(0), y0 = timeline.yAt(0)
            let first = Math.max(0, Math.floor((-100 - x0) / gap))
            let last = Math.min(len - 1, Math.ceil((width + 100 - x0) / gap))
            let palette = [0,1,2,3,4,5].map(i => T.lane(i))
            ctx.lineCap = "round"
            ctx.lineWidth = gap < 6 ? 1 : 2.6
            function edge(e) {
                let a = e[0], b = e[1]
                if (b < first || a > last) return
                let u = nodes[a].lane, v = nodes[b].lane
                let x1 = x0 + a * gap, x2 = x0 + b * gap
                let y1 = y0 + u * h, y2 = y0 + v * h
                if (Math.min(y1, y2) > height || Math.max(y1, y2) < 0) return
                ctx.strokeStyle = palette[nodes[e[2] ? a : b].color]
                ctx.beginPath()
                ctx.moveTo(x1, y1)
                if (u !== v) {
                    let span = Math.min(gap, 200)
                    let curve = span * 0.58
                    let start = e[2] ? x2 - 0.79 * span : x1 + 0.21 * span
                    ctx.lineTo(start, y1)
                    ctx.bezierCurveTo(start + curve * 0.57, y1, start + curve * 0.43, y2,
                                      start + curve, y2)
                }
                ctx.lineTo(x2, y2)
                ctx.stroke()
            }
            let seen = new Set()
            for (let k = Math.floor(first / 64); k <= Math.floor(last / 64); k++) {
                for (let id of d.bins[k] || []) {
                    if (!seen.has(id)) { edge(d.edges[id]); seen.add(id) }
                }
            }
            d.longEdges.forEach(edge)
            function circle(x, y, r, ink) {
                ctx.fillStyle = ink
                ctx.beginPath()
                ctx.arc(x, y, r, 0, 2 * Math.PI)
                ctx.fill()
            }
            function shorten(text, space) {
                if (ctx.measureText(text).width <= space) return text
                let s = text.slice(0, Math.floor(space / 4))
                while (s && ctx.measureText(s + "…").width > space) s = s.slice(0, -1)
                return s + "…"
            }
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            let lastDot = -5
            for (let i = first; i <= last; ++i) {
                let node = nodes[i], x = x0 + i * gap, y = y0 + node.lane * h
                if (y < -60 || y > height+50) continue
                let c = palette[node.color], focus = i === Store.selected
                let hover = i === timeline.hoverIndex
                if (gap < 3 && x < lastDot + 2 && !focus) continue
                lastDot = x
                if (focus || hover) {
                    let p = focus ? timeline.pulse : 0.55
                    circle(x, y, 11 + 7 * p, T.alpha(c, 0.14))
                    circle(x, y, 9 + 3 * p, c)
                    circle(x, y, 7 + 3 * p, T.panel)
                }
                let radius = Math.max(1.8, Math.min(gap / 5, focus ? 7 : 6))
                circle(x, y, radius + 1.9, T.panel)
                circle(x, y, radius, c)
                if (!focus) circle(x, y, radius * 0.52, T.panel)
                if (gap < 80 || h < 65 || x < 8 || x > width-8) continue
                let isHead = i === d.headIndex
                if (isHead || node.refs.length) {
                    let tags = node.refs.slice()
                    if (isHead && tags.includes(Store.repo.branch))
                        tags.unshift(tags.splice(tags.indexOf(Store.repo.branch), 1)[0])
                    let tag = (isHead ? "HEAD" : "") + (isHead && tags.length ? " · " : "")
                              + tags.join(" · ")
                    ctx.font = "bold 11px sans-serif"
                    tag = shorten(tag, Math.min(gap - 24, 158))
                    let w = ctx.measureText(tag).width + 16
                    let by = y - Math.min(34, h/2 - 12)
                    ctx.fillStyle = T.alpha(c, 0.15)
                    ctx.beginPath()
                    ctx.roundedRect(x - w / 2, by - 11, w, 22, 6, 6)
                    ctx.fill()
                    ctx.fillStyle = c
                    ctx.fillText(tag, x, by)
                }
                ctx.font = "13px sans-serif"
                ctx.fillStyle = focus ? c : T.text
                let title = shorten(node.title, Math.min(gap * (focus || d.lanes === 1 ? 0.91 : 0.74), 180))
                ctx.fillText(title, x, y + 25)
                if (h >= 102) {
                    ctx.font = "11px monospace"
                    ctx.fillStyle = T.sub
                    ctx.fillText(node.oid.slice(0, 7), x, y + 43)
                }
            }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            property point origin
            property point offset
            property bool dragged
            cursorShape: pressed ? Qt.ClosedHandCursor : timeline.hoverIndex >= 0 ? Qt.PointingHandCursor : Qt.OpenHandCursor
            onPressed: m => {
                dragged = false
                timeline.animatePan = false
                origin = Qt.point(m.x, m.y)
                offset = Qt.point(timeline.scrollX, timeline.topOffset)
                timeline.hoverIndex = -1
            }
            onPositionChanged: m => {
                if (!pressed) { timeline.hoverIndex = timeline.hit(m.x,m.y); return }
                if (Math.abs(origin.x-m.x)+Math.abs(origin.y-m.y)>4) dragged = true
                if (dragged) {
                    timeline.scrollX = timeline.clampX(offset.x+origin.x-m.x)
                    timeline.topOffset = timeline.clampY(offset.y+origin.y-m.y)
                }
            }
            onReleased: m => {
                timeline.animatePan = true
                if (!dragged) Store.pick(timeline.hit(m.x, m.y))
            }
            onExited: timeline.hoverIndex = -1
            onWheel: w => {
                let delta = w.angleDelta.x || w.angleDelta.y
                timeline.hoverIndex = -1
                if (w.modifiers & Qt.ControlModifier)
                    timeline.scaleTo(timeline.zoom * Math.pow(1.18, delta/120), w.x)
                else if (w.modifiers & Qt.ShiftModifier)
                    timeline.topOffset = timeline.clampY(timeline.topOffset - delta * 0.6)
                else timeline.scrollX = timeline.clampX(timeline.scrollX - (w.pixelDelta.x || w.pixelDelta.y || delta * 0.9))
            }
        }
        ToolTip {
            id: nodeTip
            property var node: timeline.dataSet.nodes[timeline.hoverIndex]
            visible: !!node && !mouse.pressed
            delay: 400
            x: Math.min(parent.width-width-8, mouse.mouseX+10)
            y: mouse.mouseY + 18
            width: Math.min(360, implicitWidth)
            text: node ? node.title + "\n" + ([node.author].concat(node.coauthors).join(", ")) + "  ·  " + Store.date(node.date)
                         + (node.refs.length ? "\n" + node.refs.join("   ") : "") : ""
            contentItem: LabelText { text: nodeTip.text; wrapMode: Text.WrapAnywhere; font.pixelSize: 12 }
            background: Rectangle { radius: 7; color: T.hover; border.color: T.line }
        }
        LabelText {
            anchors.centerIn: parent
            visible: !timeline.count
            color: T.sub
            text: Store.repo.author ? "No matching authors in this window." : "No commits yet. Stage a file in Changes to get started."
        }
    }
    Item {
        id: mini
        visible: Config.data.minimap && timeline.count > 15
        anchors { left: plot.left; right: plot.right; bottom: parent.bottom; bottomMargin: 13; leftMargin: 10; rightMargin: 10 }
        height: 24
        Canvas {
            id: miniMap
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onVisibleChanged: requestPaint()
            Connections { target: timeline; function onDataSetChanged() { miniMap.requestPaint() } }
            Connections { target: T; function onAccentChanged() { miniMap.requestPaint() } }
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const graph = timeline.dataSet
                const palette = [0,1,2,3,4,5].map(i => T.lane(i))
                for (let i=0; i<timeline.count; i++) {
                    const node = graph.nodes[i]
                    ctx.fillStyle = palette[node.color]
                    ctx.fillRect(i*width/timeline.count, (node.lane+0.5)*(height-4)/graph.lanes, 2,4)
                }
            }
        }
        Rectangle {
            x: timeline.scrollX / timeline.strip * mini.width
            width: Math.min(mini.width, Math.max(3,plot.width/timeline.strip * mini.width))
            height: mini.height
            radius: 3
            color: T.alpha(T.accent,0.16)
            border.color: T.accent
        }
        MouseArea {
            anchors.fill: parent
            function seek(x) { timeline.scrollX = timeline.clampX(x/width * timeline.strip - plot.width/2) }
            onPressed: m => seek(m.x)
            onPositionChanged: m => { if (pressed) seek(m.x) }
        }
    }
    ScrollBar {
        orientation: Qt.Horizontal
        anchors { left: plot.left; right: plot.right; bottom: parent.bottom; margins: 4 }
        height: 10
        active: true
        contentItem: Rectangle {
            implicitHeight: 4
            color: parent.pressed ? T.accent : T.alpha(T.sub, 0.43)
            radius: 3
        }
        visible: size < 0.9999
        size: Math.min(1, plot.width / timeline.strip)
        position: timeline.scrollX / timeline.strip
        onPositionChanged: if (pressed) { timeline.animatePan = false; timeline.scrollX = timeline.clampX(position*timeline.strip) }
        onPressedChanged: timeline.animatePan = !pressed
    }
}
