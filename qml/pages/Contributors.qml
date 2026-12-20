import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../themes"

ColumnLayout {
    id: contributors
    property string role: "all"
    spacing: 14
    RowLayout {
        LabelText { text: "Contributors"; font { pixelSize: 22; weight: Font.Bold } Layout.fillWidth: true }
        Repeater {
            model: ["all","author","coauthor"]
            ActionButton {
                required property string modelData
                text: ({"all":"All credits","author":"Authors","coauthor":"Co-authors"})[modelData]
                active: contributors.role === modelData
                onClicked: contributors.role = modelData
            }
        }
        ActionButton { symbol: "refresh"; text: "Recalculate"; onClicked: Store.request("contributors") }
    }
    LabelText {
        text: "Totals include all credits. Merges count as activity only. Trailer identities are unverified."
        color: T.sub
        font.pixelSize: 13
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
    }
    ListView {
        id: people
        clip: true
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 9
        model: Store.people.filter(p => contributors.role === "all" ||
                             (contributors.role === "author" ? p.commits > p.coauthored : p.coauthored > 0))
        ScrollBar.vertical: ScrollBar {}
        delegate: Panel {
            id: person
            required property var modelData
            width: people.width - 8
            height: 116
            RowLayout {
                anchors { fill: parent; margins: 15 }
                spacing: 18
                Rectangle {
                    implicitWidth: 42; implicitHeight: 42; radius: 21; color: T.tint
                    LabelText { anchors.centerIn: parent; font.pixelSize: 20; text: person.modelData.name.charAt(0); color: T.accent }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    LabelText { text: person.modelData.name + (person.modelData.codex ? "  ·  Codex trailer × " + person.modelData.codex : ""); font {pixelSize: 16; weight: Font.Bold} Layout.fillWidth: true }
                    LabelText { text: person.modelData.commits + (person.modelData.commits === 1 ? " commit" : " commits") + "    ·    " + person.modelData.coauthored + " co-authored"; Layout.fillWidth: true; color: T.sub; font.pixelSize: 13 }
                    LabelText { text: person.modelData.first + "    →    " + person.modelData.last; color: T.sub; font.pixelSize: 12 }
                }
                Stats { files: [person.modelData] }
                ListView {
                    visible: person.width > 760
                    Layout.preferredWidth: 204
                    Layout.preferredHeight: 68
                    clip: true
                    model: Object.keys(person.modelData.months).sort().reverse()
                    ScrollBar.vertical: ScrollBar {}
                    delegate: RowLayout {
                        required property string modelData
                        width: ListView.view.width - 14
                        height: 22
                        LabelText { text: modelData; color: T.sub; font.pixelSize: 12 }
                        Rectangle {
                            implicitHeight: 6
                            radius: 3
                            color: T.accent
                            Layout.preferredWidth: Math.max(3, 80 * person.modelData.months[modelData] / person.modelData.commits)
                        }
                        LabelText { text: person.modelData.months[modelData]; font.pixelSize: 12; Layout.fillWidth: true }
                    }
                }
                ActionButton {
                    symbol: "history"
                    text: "History"
                    onClicked: {
                        Store.go("History")
                        Store.request("filter", {ref:"",author:person.modelData.name,contact:person.modelData.contact,role:contributors.role})
                    }
                }
            }
        }
        LabelText { anchors.centerIn: parent; visible: !people.count; color: T.sub; text: Store.busy ? "Reading commit metadata…" : "No contributors loaded" }
    }
}
