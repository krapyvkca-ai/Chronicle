import QtQuick
import QtQuick.Layouts
import "../themes"

RowLayout {
    spacing: 12
    LabelText {
        text: Store.repo.name || ""
        font { pixelSize: 21; weight: Font.Bold; letterSpacing: -0.4 }
        Layout.maximumWidth: parent.width * 0.29
    }
    Rule { Layout.preferredHeight: 22; Layout.leftMargin: 3; Layout.rightMargin: 3 }
    Glyph { name: "branch" }
    LabelText {
        text: Store.repo.branch || "Detached HEAD"
        color: T.accent
        Layout.maximumWidth: parent.width * 0.23
        font.weight: Font.DemiBold
    }
    LabelText {
        visible: !!Store.repo.upstream && parent.width > 820
        text: "↑ " + Store.repo.ahead + "   ↓ " + Store.repo.behind
        color: T.sub; font.pixelSize: 12
    }
    Item { Layout.fillWidth: true }
    AgentIndicator { Layout.maximumWidth: parent.width < 850 ? 100 : 225 }
    Rectangle { implicitWidth: 7; implicitHeight: 7; radius: 4; color: Store.dirty ? T.gold : T.green }
    LabelText {
        visible: parent.width > 640
        text: Store.operation || (Store.dirty ? Store.dirty + (Store.dirty === 1 ? " change" : " changes") : "Clean")
        color: T.sub
        font.pixelSize: 13
    }
    ActionButton { symbol: "refresh"; tip: "Refresh  ·  Ctrl+R"; onClicked: Store.request("refresh") }
    ActionButton {
        text: "+  New branch"
        primary: true
        enabled: !!Store.repo.head && !Store.busy
        onClicked: Store.newBranch()
    }
}
