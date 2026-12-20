import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

Rectangle {
    id: side
    color: T.rail
    property bool compact: width < 135
    property var pages: ["Workspace","Overview","History","Changes","Branches","Merge Studio","Contributors","Agent Hub"]
    Rule { height: parent.height; anchors.right: parent.right }
    ColumnLayout {
        anchors { fill: parent; margins: side.compact ? 9 : 15; topMargin: 20 }
        spacing: 0
        RowLayout {
            spacing: 9
            Layout.leftMargin: side.compact ? 5 : 4
            Image { source: "../../assets/chronicle.svg"; sourceSize: Qt.size(78,78); Layout.preferredWidth: 33; Layout.preferredHeight: 33 }
            LabelText { visible: !side.compact; text: "Chronicle"; font { pixelSize: 20; weight: Font.Bold; letterSpacing: -0.5 } }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 43
            Layout.topMargin: 24
            radius: 9
            color: repoMouse.containsMouse ? T.hover : T.surface
            border.color: T.line
            RowLayout {
                anchors {fill: parent; margins: 12}
                spacing: 8
                Glyph { name: "folder" }
                LabelText {
                    visible: !side.compact
                    Layout.fillWidth: true
                    text: Store.repo.name || "Repository"
                    font { pixelSize: 13; weight: Font.DemiBold }
                }
                Glyph { name: "down"; visible: !side.compact; Layout.preferredWidth: 14 }
            }
            MouseArea {
                id: repoMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                onClicked: chooser.open()
            }
            Popup {
                enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: T.fast } }
                exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: T.fast } }
                id: chooser
                y: parent.height+6
                width: 242
                padding: 7
                background: Panel {}
                contentItem: Column {
                    spacing: 4
                    ActionButton { text: "Open Repository"; symbol: "folder"; width: parent.width; quiet: true; onClicked: { chooser.close(); Store.choose(false) } }
                    ActionButton { text: "Initialize Repository"; symbol: "add"; width: parent.width; quiet: true; onClicked: { chooser.close(); Store.choose(true) } }
                    Rule { width: parent.width }
                    Repeater {
                        model: Store.recent.slice(0, 6)
                        ActionButton {
                            required property var modelData
                            text: modelData.name.length > 22 ? modelData.name.slice(0,22) + "…" : modelData.name
                            tip: modelData.path
                            width: parent.width
                            quiet: true
                            onClicked: { chooser.close(); Store.request("open",modelData.path) }
                        }
                    }
                    ActionButton { text: "Welcome screen"; width: parent.width; quiet: true; onClicked: { chooser.close(); Store.go("Welcome") } }
                }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.topMargin: 25
            Layout.preferredHeight: side.pages.length * 42
            Rectangle {
                width: parent.width
                height: 40
                radius: 8
                opacity: side.pages.includes(Store.page) ? 1 : 0
                y: Math.max(0,side.pages.indexOf(Store.page))*42
                color: T.tint
                Behavior on y { NumberAnimation { duration: T.ms; easing.type: T.curve } }
                Behavior on opacity { NumberAnimation { duration: T.ms } }
                Rectangle { width: 3; height: 18; radius: 2; color: T.accent; anchors.verticalCenter: parent.verticalCenter }
            }
            Repeater {
                model: side.pages
                Item {
                    required property int index
                    required property string modelData
                    property bool active: Store.page === modelData
                    width: parent.width
                    height: 40
                    y: index*42
                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: navMouse.containsMouse && !parent.active ? T.surface : "transparent"
                        Behavior on color { ColorAnimation { duration: T.ms } }
                    }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 13; rightMargin: 9 }
                        spacing: 12
                        Glyph { name: ["folder","overview","history","changes","branch","merge","people","code"][index] }
                        LabelText {
                            visible: !side.compact
                            Layout.fillWidth: true
                            text: modelData
                            color: Store.page === modelData ? T.accent : T.text
                            font.weight: Store.page === modelData ? Font.DemiBold : Font.Normal
                        }
                        Rectangle {
                            visible: !side.compact && modelData === "Changes" && Store.dirty > 0
                            radius: 6
                            color: T.hover
                            implicitWidth: badge.implicitWidth + 12
                            implicitHeight: 21
                            LabelText { id: badge; anchors.centerIn: parent; text: Store.dirty; font.pixelSize: 12 }
                        }
                    }
                    MouseArea {
                        id: navMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Store.go(modelData)
                        ToolTip.visible: side.compact && containsMouse
                        ToolTip.text: modelData
                    }
                }
            }
        }
        Rule { visible: !side.compact && side.height > 650; Layout.fillWidth: true; Layout.topMargin: 16 }
        LabelText {
            visible: !side.compact && side.height > 650
            text: "LOCAL BRANCHES"
            font { pixelSize: 10; letterSpacing: 1.2; weight: Font.Bold }
            color: T.sub
            Layout.leftMargin: 11
            Layout.topMargin: 22
            Layout.bottomMargin: 8
        }
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: side.compact || side.height <= 650 ? [] : Store.local
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                required property var modelData
                property bool current: Store.repo.branch === modelData.name
                width: ListView.view.width
                height: 34
                color: brMouse.containsMouse ? T.surface : "transparent"
                radius: 7
                RowLayout {
                    anchors {fill: parent; leftMargin: 13; rightMargin: 10}
                    spacing: 10
                    Rectangle {
                        implicitWidth: 7; implicitHeight: 7; radius: 4
                        property int pos: Store.graph.nodes.findIndex(c => c.oid === modelData.oid)
                        color: pos < 0 ? T.sub : T.lane(Store.graph.nodes[pos]?.color || 0)
                    }
                    LabelText { text: modelData.name; Layout.fillWidth: true; color: current ? T.text : T.sub; font.pixelSize: 13 }
                    Glyph { visible: current; name: "check"; Layout.preferredWidth: 16 }
                }
                MouseArea {
                    id: brMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: Store.jump(modelData.oid)
                    ToolTip.visible: containsMouse
                    ToolTip.delay: 600
                    ToolTip.text: "Show " + modelData.name + " in history"
                }
            }
        }
        ActionButton {
            quiet: true
            active: Store.page === "Settings"
            symbol: "settings"
            text: side.compact ? "" : "Settings"
            tip: "Settings"
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            onClicked: Store.go("Settings")
        }
        LabelText {
            visible: !side.compact
            text: "v" + Qt.application.version
            color: T.sub
            font.pixelSize: 11
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            Layout.bottomMargin: 5
        }
    }
}
