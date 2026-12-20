import QtQuick
import QtQuick.Controls
import "../themes"

AbstractButton {
    id: btn
    property string symbol
    property string tip
    property bool primary: false
    property bool quiet: false
    property bool active: false
    property int size: 13
    property color ink: primary ? T.primaryText : active ? T.accent : T.text
    implicitHeight: Config.data.density === "Compact" ? 30 : Config.data.density === "Spacious" ? 38 : 34
    implicitWidth: Math.max(34, contentItem.implicitWidth + (text ? 26 : 12))
    opacity: enabled ? 1 : 0.45
    scale: down ? 0.96 : 1
    hoverEnabled: true
    Accessible.name: text || tip
    ToolTip.text: tip
    ToolTip.visible: tip && hovered
    ToolTip.delay: 550
    Behavior on scale { NumberAnimation { duration: T.fast } }
    background: Rectangle {
        radius: 8
        color: btn.primary ? (btn.hovered ? Qt.lighter(T.accent, 1.08) : T.accent)
             : btn.active ? T.tint : btn.hovered ? T.hover : btn.quiet ? "transparent" : T.surface
        border.width: btn.visualFocus || (!btn.quiet && !btn.primary && !btn.active) ? 1 : 0
        border.color: btn.visualFocus ? T.accent : T.line
        Behavior on color { ColorAnimation { duration: T.ms } }
    }
    contentItem: Item {
        implicitWidth: row.implicitWidth
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Glyph { visible: !!btn.symbol; name: btn.symbol; anchors.verticalCenter: parent.verticalCenter }
            LabelText {
                visible: !!btn.text
                text: btn.text
                color: btn.ink
                font.pixelSize: btn.size + Config.data.textSize
                font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
