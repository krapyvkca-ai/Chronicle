import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

Panel {
    id: details
    ColumnLayout {
        anchors { fill: parent; margins: 14 }
        spacing: 6
        RowLayout {
            spacing: 9
            LabelText {
                text: Store.current.oid?.slice(0, 8) || "No commit selected"
                font { family: T.mono; pixelSize: 13; bold: true }
                color: T.accent
            }
            Item { Layout.fillWidth: true }
            LabelText { text: Store.date(Store.current.date); font.pixelSize: 11; color: T.sub; Layout.maximumWidth: details.width-135 }
        }
        LabelText {
            Layout.fillWidth: true
            text: Store.current.title || ""
            font { pixelSize: 16; weight: Font.DemiBold }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                ToolTip.visible: containsMouse
                ToolTip.text: parent.text + (Store.body ? "\n" + Store.body : "")
                ToolTip.delay: 350
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Rectangle {
                implicitWidth: 23; implicitHeight: 23; radius: 12; color: T.tint
                LabelText { text: Store.current.author?.charAt(0).toUpperCase() || ""; anchors.centerIn: parent; color: T.accent; font { pixelSize: 12; bold: true } }
            }
            LabelText { Layout.fillWidth: true; text: [Store.current.author || ""].concat(Store.current.coauthors || []).join("  ·  "); font.pixelSize: 13; color: T.sub }
            ActionButton {
                text: "Details"
                quiet: true
                size: 12
                enabled: Store.selected >= 0
                Layout.preferredHeight: 26
                onClicked: metadata.open()
            }
        }
        Rule { Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4 }
        RowLayout {
            Layout.fillWidth: true
            LabelText { text: "Files changed   " + Store.files.length; font { pixelSize: 13; weight: Font.DemiBold } Layout.fillWidth: true }
            Stats { files: Store.files }
        }
        FileList { Layout.fillHeight: true; Layout.fillWidth: true }
    }
    Popup {
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: T.fast } }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: T.fast } }
        id: metadata
        anchors.centerIn: Overlay.overlay
        modal: true
        width: Math.min(580, Overlay.overlay.width - 48)
        height: 360
        padding: 20
        background: Panel {}
        contentItem: ColumnLayout {
            RowLayout {
                LabelText { text: "Commit details"; font.pixelSize: 18; Layout.fillWidth: true }
                ActionButton { quiet: true; symbol: "close"; onClicked: metadata.close() }
            }
            Row {
                spacing: 5
                Repeater {
                    model: Store.current.parents || []
                    ActionButton {
                        required property string modelData
                        text: "↰  " + modelData.slice(0,7)
                        onClicked: { metadata.close(); Store.jump(modelData) }
                    }
                }
            }
            ScrollView {
                Layout.fillHeight: true
                Layout.fillWidth: true
                TextArea {
                    readOnly: true
                    textFormat: TextEdit.PlainText
                    selectByMouse: true
                    color: T.text
                    wrapMode: TextEdit.Wrap
                    text: [Store.current.codex ? "Codex co-author trailer · identity unverified" : "Agent attribution unavailable", Store.current.oid,Store.current.author,Store.current.coauthors?.join(", "),Store.current.date,
                           Store.current.refs?.join("    "), "", Store.current.title, Store.body, "",
                           "Parents", Store.current.parents?.join("\n") || "Root commit"].join("\n")
                }
            }
        }
    }
}
