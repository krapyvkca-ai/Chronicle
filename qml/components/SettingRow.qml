import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

ColumnLayout {
    id: row
    required property var entry
    readonly property string key: entry[0]
    readonly property var value: Config.data[key]
    readonly property var choices: entry[3]
    readonly property bool isPath: choices === "path" || choices === "color"
    readonly property bool unavailable: key === "desktop" && !Hub.desktop
    readonly property var agent: Hub.agents.find(a => a.key+"Path" === key)
    function update(next) {
        if (key === "gitPath" && next)
            Store.confirm("Use this Git executable?", "Chronicle will run this program for Git operations. Choose a trusted binary.\n\n"+next, "setting", {key,data:next})
        else if ((key === "enabled" || key.endsWith("Enabled")) && !next && Hub.running.length)
            Store.confirm("Disable integration?", "Running sessions for this integration will stop.", "setting", {key,data:next})
        else Config.set(key,next)
    }
    function label(option) {
        if (key === "uiScale") return Math.round(option*100) + "%"
        if (key === "textSize") return option === 0 ? "Default" : (option > 0 ? "+" : "")+option
        return String(option)
    }
    spacing: 8
    RowLayout {
        Layout.minimumHeight: 37
        spacing: 6
        LabelText {
            text: row.entry[1] + (row.unavailable ? "  ·  Unavailable" : "")
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.weight: Font.Medium
        }
        AbstractButton {
            id: toggle
            visible: typeof row.value === "boolean"
            enabled: !row.unavailable
            implicitWidth: 40
            implicitHeight: 23
            Accessible.name: row.entry[1]
            Accessible.role: Accessible.CheckBox
            Accessible.checked: onState
            property bool onState: !!row.value && enabled
            background: Rectangle {
                color: toggle.onState ? T.accent : T.hover
                border.color: toggle.visualFocus ? T.text : toggle.onState ? T.accent : T.line
                radius: 12
                Behavior on color { ColorAnimation { duration: T.fast } }
                Rectangle {
                    y: 4; x: toggle.onState ? 21 : 4; width: 15; height: 15; radius: 8
                    color: toggle.onState ? T.primaryText : T.sub
                    Behavior on x { NumberAnimation { duration: T.fast; easing.type: T.curve } }
                }
            }
            onClicked: row.update(!row.value)
        }
        Repeater {
            model: row.choices && !row.isPath ? row.choices : []
            ActionButton {
                required property var modelData
                active: row.value === modelData
                quiet: true
                size: 12
                text: row.label(modelData)
                onClicked: row.update(modelData)
            }
        }
        Repeater {
            model: row.key === "accent" ? ["#b4a0f5","#79c6a1","#74acf2","#e58b98","#e9ba78"] : []
            AbstractButton {
                required property string modelData
                implicitWidth: 24
                implicitHeight: 24
                Accessible.name: modelData
                background: Rectangle { radius: 12; color: parent.modelData; border.color: row.value === parent.modelData ? T.text : T.line; border.width: 2 }
                onClicked: row.update(modelData)
            }
        }
    }
    RowLayout {
        visible: row.isPath
        Field {
            id: input
            Layout.fillWidth: true
            text: row.isPath ? row.value : ""
            placeholderText: row.key === "accent" ? "Theme default · #rrggbb" :
                             row.agent ? row.agent.path || "Unavailable · absolute path" : "System Git · absolute path"
            onAccepted: if (apply.enabled) apply.clicked()
        }
        ActionButton {
            id: apply
            text: "Apply"
            enabled: !Store.busy && input.text.trim() !== row.value && (!input.text.trim() ||
                     (row.key === "accent" ? /^#[0-9a-f]{6}$/i.test(input.text.trim()) : input.text.trim().startsWith("/")))
            onClicked: row.update(input.text.trim())
        }
    }
    Rule { Layout.fillWidth: true }
}
