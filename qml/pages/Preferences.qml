import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../themes"

Item {
    id: prefs
    ColumnLayout {
        width: Math.min(parent.width, 760)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 14
        RowLayout {
            Layout.topMargin: 12
            ActionButton { symbol: "back"; quiet: true; tip: "Go back"; onClicked: Store.go(Store.previous) }
            LabelText { text: "Settings"; font { pixelSize: 23; weight: Font.Bold } }
        }
        Panel {
            Layout.fillWidth: true
            Layout.preferredHeight: 248
            ColumnLayout {
                anchors { fill: parent; margins: 22 }
                spacing: 10
                LabelText { text: "Appearance"; font { pixelSize: 17; weight: Font.DemiBold } }
                RowLayout {
                    LabelText { text: "Color theme"; Layout.fillWidth: true }
                    ActionButton { text: "Dark"; active: !T.light; onClicked: T.light = false }
                    ActionButton { text: "Light"; active: T.light; onClicked: T.light = true }
                }
                Rule { Layout.fillWidth: true }
                RowLayout {
                    LabelText { text: "Animations"; Layout.fillWidth: true }
                    ActionButton { text: T.motion ? "Enabled" : "Disabled"; active: T.motion; onClicked: T.motion = !T.motion }
                }
                Rule { Layout.fillWidth: true }
                RowLayout {
                    LabelText { text: "Interface scale"; Layout.fillWidth: true }
                    Repeater {
                        model: [0.9,1,1.1,1.25]
                        ActionButton {
                            required property real modelData
                            text: Math.round(modelData * 100) + "%"
                            active: T.scale === modelData
                            onClicked: T.scale = modelData
                        }
                    }
                }
            }
        }
        Panel {
            Layout.fillWidth: true
            Layout.preferredHeight: 86
            RowLayout {
                anchors { fill: parent; margins: 22 }
                ColumnLayout {
                    Layout.fillWidth: true
                    LabelText { text: "Recent repositories"; font.weight: Font.DemiBold }
                    LabelText { text: "Removes saved paths, pins and groups."; color: T.sub; font.pixelSize: 13 }
                }
                ActionButton {
                    text: "Clear list"
                    enabled: Store.recent.length > 0
                    onClicked: Store.confirm("Clear recent repositories?", "This removes saved paths, pins and groups. Files on disk are unaffected.", "clear", "")
                }
            }
        }
        LabelText { text: "Chronicle    /    Foundation    /    " + Qt.application.version + "    ·    MIT"; color: T.sub; font.pixelSize: 12 }
    }
}
