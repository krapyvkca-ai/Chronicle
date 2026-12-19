import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../themes"

ColumnLayout {
    spacing: 14
    RowLayout {
        LabelText { text: "Contributors"; font { pixelSize: 22; weight: Font.Bold } Layout.fillWidth: true }
        ActionButton { symbol: "refresh"; text: "Recalculate"; onClicked: Store.request("contributors") }
    }
    LabelText {
        text: "Each credited author receives the full commit totals. Merge commits count toward activity only."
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
        model: Store.people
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
                    LabelText { text: person.modelData.name; font {pixelSize: 16; weight: Font.Bold} Layout.fillWidth: true }
                    LabelText { text: person.modelData.commits + " commits    ·    " + person.modelData.coauthored + " co-authored"; Layout.fillWidth: true; color: T.sub; font.pixelSize: 13 }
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
                        Store.request("filter", {ref:"",author:person.modelData.name})
                    }
                }
            }
        }
        LabelText { anchors.centerIn: parent; visible: !people.count; color: T.sub; text: Store.busy ? "Reading commit metadata…" : "No contributors loaded" }
    }
}
