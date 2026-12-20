import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../themes"

AbstractButton {
    id: button
    visible: Hub.enabled && Hub.indicator
    property var current: Hub.latest
    property var agent: Hub.agents.find(a => a.path)
    property string status: current ? current.status : agent ? "Idle" : "Offline"
    property string caption: current ? current.name + " · " + current.repo :
                            agent ? agent.name + (Hub.links.some(l => l.path === Store.repo.path && l.key === agent.key) ? " · " + Store.repo.name : "") : "Agents"
    implicitWidth: Math.min(230, label.implicitWidth+92)
    implicitHeight: 34
    hoverEnabled: true
    ToolTip.visible: hovered
    ToolTip.text: caption + " · " + status + "  —  Open Agent Hub"
    Accessible.name: ToolTip.text
    onClicked: Store.go("Agent Hub")
    background: Rectangle { radius: 17; color: button.hovered ? T.hover : T.surface }
    contentItem: RowLayout {
        spacing: 7
        AgentLight { status: button.status; Layout.leftMargin: 12 }
        LabelText {
            id: label
            Layout.fillWidth: true
            text: button.caption
            font.pixelSize: 12
            visible: button.width > 116
        }
        LabelText {
            Layout.rightMargin: 12
            font.pixelSize: 12
            text: (Hub.running.length > 1 ? Hub.running.length + " " : "") + button.status
            color: Hub.ink(button.status)
        }
    }
}
