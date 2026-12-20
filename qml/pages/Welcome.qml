import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"
import "../components"

Item {
    id: welcome
    Canvas {
        id: art
        width: parent.width
        height: 218
        y: intro.y - 68
        Connections { target: T; function onLightChanged() { art.requestPaint() } }
        onPaint: {
            let ctx = getContext("2d")
            ctx.reset()
            let mid = width / 2
            for (let flip of [-1,1]) {
                ctx.save()
                ctx.translate(mid,109)
                ctx.scale(flip,1)
                for (let k = -1; k <= 1; k++) {
                    let ink = k === 0 ? T.accent : k === flip ? T.green : T.accent
                    let bend = mid * (0.43 + k * 0.08)
                    let gradient = ctx.createLinearGradient(45,0,mid,0)
                    gradient.addColorStop(0,T.alpha(ink,0.04))
                    gradient.addColorStop(0.42,T.alpha(ink,0.52))
                    gradient.addColorStop(1,T.alpha(ink,0))
                    ctx.strokeStyle = gradient
                    ctx.lineWidth = 2
                    ctx.beginPath()
                    ctx.moveTo(48,0)
                    ctx.lineTo(bend-70,0)
                    ctx.bezierCurveTo(bend,0,bend-5,k*59,bend+65,k*59)
                    ctx.lineTo(mid,k*59)
                    ctx.stroke()
                    for (let x of k ? [bend+78,bend+218] : [mid*0.24,mid*0.52,mid*0.75]) {
                        ctx.beginPath()
                        ctx.arc(x,k*59,5,0,2*Math.PI)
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
        y: Math.max(22, (parent.height-height) * 0.41)
        width: Math.min(490, parent.width-50)
        spacing: 0
        Image {
            source: "../../assets/chronicle.svg"
            sourceSize: Qt.size(200,200)
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 82
            Layout.preferredHeight: 82
        }
        LabelText {
            text: "Chronicle"
            Layout.topMargin: 12
            Layout.alignment: Qt.AlignHCenter
            font { pixelSize: 45; weight: Font.Bold; letterSpacing: -1.5 }
        }
        LabelText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            color: T.sub
            text: "Every commit tells a story. Chronicle brings it to life."
            font.pixelSize: 16
        }
        RowLayout {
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
            Layout.topMargin: 18
            Layout.bottomMargin: 8
            LabelText { text: "Recent Repositories"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            ActionButton { quiet: true; text: "Workspace"; onClicked: Store.go("Workspace") }
            ActionButton { quiet: true; text: "Clone"; symbol: "add"; onClicked: Store.cloneRepo() }
            ActionButton { quiet: true; text: "Agent Hub"; onClicked: Store.go("Agent Hub") }
        }
        Panel {
            Layout.fillWidth: true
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
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
        text: "Foundation    /    " + Qt.application.version
        color: T.sub
        font.pixelSize: 12
    }
    ActionButton {
        anchors { right: parent.right; top: parent.top; margins: 20 }
        symbol: "settings"
        quiet: true
        tip: "Settings"
        onClicked: Store.go("Settings")
    }
    Component.onCompleted: appear.start()
    ParallelAnimation {
        id: appear
        NumberAnimation { target: intro; property: "opacity"; from: 0; to: 1; duration: T.ms }
        NumberAnimation { target: art; property: "opacity"; from: 0; to: 1; duration: T.motion ? 245 : 0 }
        NumberAnimation { target: intro; property: "scale"; from: 0.96; to: 1; duration: T.ms; easing.type: Easing.OutCubic }
    }
}
