pragma Singleton
import QtQuick

QtObject {
    property bool light: false
    property bool motion: true
    property real scale: 1
    property bool reduced: false
    property bool pages: true
    property bool graphMotion: true
    property bool startup: true
    property bool spin: true
    property bool lines: true
    property real speed: 1
    readonly property bool animate: motion && !reduced
    readonly property int curve: Easing.OutCubic
    readonly property int ms: animate ? Math.round(180 * speed) : 0
    readonly property int pageMs: pages ? ms : 0
    readonly property int graphMs: graphMotion ? ms : 0
    readonly property int fast: animate ? Math.round(120 * speed) : 0
    readonly property int breath: Math.round(740 * speed)
    readonly property real overshoot: 12
    readonly property int introMs: 2940
    readonly property int settleMs: 1450
    readonly property int convergeMs: 800
    Behavior on bg { ColorAnimation { duration: ms; easing.type: curve } }
    property color bg: light ? "#eff0f6" : "#101217"
    Behavior on rail { ColorAnimation { duration: ms; easing.type: curve } }
    property color rail: light ? "#fafaff" : "#16181f"
    Behavior on panel { ColorAnimation { duration: ms; easing.type: curve } }
    property color panel: light ? "#ffffff" : "#1b1e26"
    Behavior on canvas { ColorAnimation { duration: ms; easing.type: curve } }
    property color canvas: light ? "#fafaff" : "#161920"
    Behavior on surface { ColorAnimation { duration: ms; easing.type: curve } }
    property color surface: light ? "#f1f1fa" : "#242732"
    Behavior on hover { ColorAnimation { duration: ms; easing.type: curve } }
    property color hover: light ? "#e8e8f4" : "#2c303c"
    Behavior on line { ColorAnimation { duration: ms; easing.type: curve } }
    property color line: light ? "#dedeea" : "#2c303b"
    Behavior on text { ColorAnimation { duration: ms; easing.type: curve } }
    property color text: light ? "#222139" : "#e9e5f5"
    Behavior on sub { ColorAnimation { duration: ms; easing.type: curve } }
    property color sub: light ? "#67677c" : "#92939f"
    Behavior on accent { ColorAnimation { duration: ms; easing.type: curve } }
    property string custom
    property color accent: custom || (light ? "#6848c2" : "#b4a0f5")
    Behavior on primaryText { ColorAnimation { duration: ms; easing.type: curve } }
    property color primaryText: (accent.r*0.299+accent.g*0.587+accent.b*0.114 < 0.6) ? "#ffffff" : "#221934"
    Behavior on tint { ColorAnimation { duration: ms; easing.type: curve } }
    property color tint: light ? "#ede8ff" : "#332e46"
    Behavior on green { ColorAnimation { duration: ms; easing.type: curve } }
    property color green: light ? "#137956" : "#79c6a1"
    Behavior on red { ColorAnimation { duration: ms; easing.type: curve } }
    property color red: light ? "#b73e58" : "#e58b98"
    Behavior on gold { ColorAnimation { duration: ms; easing.type: curve } }
    property color gold: light ? "#98621b" : "#e9ba78"
    readonly property string mono: "monospace"
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function lane(n) {
        return [accent, green, gold, light ? "#2376b4" : "#7dbcea", red,
                light ? "#9c4f9a" : "#de99da"][n % 6]
    }
}
