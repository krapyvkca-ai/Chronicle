pragma Singleton
import QtQuick

QtObject {
    property bool light: false
    property bool motion: true
    property real scale: 1
    readonly property int ms: motion ? 180 : 0
    readonly property color bg: light ? "#eff0f6" : "#101217"
    readonly property color rail: light ? "#fafaff" : "#16181f"
    readonly property color panel: light ? "#ffffff" : "#1b1e26"
    readonly property color canvas: light ? "#fafaff" : "#161920"
    readonly property color surface: light ? "#f1f1fa" : "#242732"
    readonly property color hover: light ? "#e8e8f4" : "#2c303c"
    readonly property color line: light ? "#dedeea" : "#2c303b"
    readonly property color text: light ? "#222139" : "#e9e5f5"
    readonly property color sub: light ? "#67677c" : "#92939f"
    readonly property color accent: light ? "#6848c2" : "#b4a0f5"
    readonly property color primaryText: light ? "#ffffff" : "#221934"
    readonly property color tint: light ? "#ede8ff" : "#332e46"
    readonly property color green: light ? "#137956" : "#79c6a1"
    readonly property color red: light ? "#b73e58" : "#e58b98"
    readonly property color gold: light ? "#98621b" : "#e9ba78"
    readonly property string mono: "monospace"
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function lane(n) {
        return [accent, green, gold, light ? "#2376b4" : "#7dbcea", red,
                light ? "#9c4f9a" : "#de99da"][n % 6]
    }
}
