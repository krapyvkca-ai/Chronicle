import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../themes"

Panel {
    id: viewer
    property bool working: false
    property var file: working ? Store.changes[Store.workIndex] : Store.files[Store.fileIndex]
    property var lines: working ? Store.workingPatch : Store.patch
    property bool split: Config.data.diff === "Split"
    property string preference: Config.data.diff
    onPreferenceChanged: split = preference === "Split"
    property bool canEdit: working && Store.partial && !split
    property int widest: lines.reduce((m, line) => Math.max(m, line[3].length), 0)
    property bool untracked: file?.code === "?"
    property var totals: untracked ? [{added:lines.filter(l => l[0] === "+").length, removed:0}] : file ? [file] : []
    property int matchIndex: -1
    property var pairs: split ? pairLines(lines) : []
    function pairLines(input) {
        let result = [], i = 0
        while (i < input.length) {
            if (!["+", "-"].includes(input[i][0])) {
                result.push([i,i])
                i++
                continue
            }
            let old = [], current = []
            while (i < input.length && ["+", "-"].includes(input[i][0])) {
                if (input[i][0] === "-") old.push(i)
                else current.push(i)
                i++
            }
            for (let n = 0; n < Math.max(old.length, current.length); n++)
                result.push([old[n] ?? -1, current[n] ?? -1])
        }
        return result
    }
    function findNext(direction) {
        let query = search.text.toLowerCase()
        if (!query) { matchIndex = -1; return }
        for (let n = 1; n <= code.count; n++) {
            let index = ((matchIndex < 0 && direction < 0 ? 0 : matchIndex) + n * direction + code.count) % code.count
            let indexes = split ? pairs[index] : [index]
            if (indexes.some(i => i >= 0 && lines[i][3].toLowerCase().includes(query))) {
                matchIndex = index
                code.positionViewAtIndex(index, ListView.Center)
                return
            }
        }
        matchIndex = -1
    }
    function highlight(text) {
        let safe = text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        if (!text.trim()) return ""
        return safe.replace(/(#[^\n]*|\/\/[^\n]*|"[^"]*"|'[^']*'|\b(?:import|class|from|return|if|else|true|false|def|function|const|let|var|for|in|async|await|try|except|while|int|void|None|True|False)\b)/g,
            token => "<font color='" + (token[0] === "#" || token[0] === "/" ? T.sub : token[0] === "'" || token[0] === '"' ? T.gold : T.accent) + "'>" + token + "</font>")
            .replace(/(^|>)( +)/g, (_, start, spaces) => start + " ".repeat(spaces.length))
    }
    Shortcut { sequence: "Ctrl+F"; enabled: viewer.visible; onActivated: { search.forceActiveFocus(); search.selectAll() } }
    ColumnLayout {
        anchors { fill: parent; margins: 1; bottomMargin: 9 }
        spacing: 0
        RowLayout {
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.preferredHeight: 45
            spacing: 9
            Glyph { name: "code" }
            LabelText {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                text: viewer.file?.label || "Diff"
                font { pixelSize: 13; weight: Font.DemiBold }
            }
            Stats { visible: !!viewer.file; files: viewer.totals }
        }
        RowLayout {
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.bottomMargin: 9
            spacing: 5
            Field {
                id: search
                Layout.fillWidth: true
                Layout.minimumWidth: 48
                Layout.preferredHeight: 30
                placeholderText: "Find in diff"
                onTextEdited: { viewer.matchIndex = -1; viewer.findNext(1) }
                onAccepted: viewer.findNext(1)
            }
            ActionButton { text: "↑"; quiet: true; tip: "Previous match"; visible: search.text.length > 0; onClicked: viewer.findNext(-1) }
            ActionButton { text: "↓"; quiet: true; tip: "Next match"; visible: search.text.length > 0; onClicked: viewer.findNext(1) }
            ActionButton {
                text: viewer.split ? "Unified" : "Side by side"
                size: 12
                Layout.preferredHeight: 30
                onClicked: viewer.split = !viewer.split
            }
        }
        Rule { Layout.fillWidth: true }
        ListView {
            id: code
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: viewer.split ? viewer.pairs.length : viewer.lines.length
            contentWidth: Math.max(width, (viewer.widest * metrics.averageCharacterWidth + (viewer.split ? 78 : 145)) * (viewer.split ? 2 : 1))
            flickableDirection: Flickable.AutoFlickDirection
            boundsBehavior: Flickable.StopAtBounds
            Connections {
                target: viewer
                function onLinesChanged() { code.contentX = 0; code.positionViewAtBeginning(); viewer.matchIndex = -1 }
                function onSplitChanged() { code.contentX = 0; viewer.matchIndex = -1 }
            }
            ScrollBar.vertical: ScrollBar {}
            ScrollBar.horizontal: ScrollBar {}
            FontMetrics { id: metrics; font.family: T.mono; font.pixelSize: 13 + Config.data.textSize }
            delegate: Row {
                id: row
                required property int index
                property var ids: viewer.split ? (viewer.pairs[index] || []) : [index]
                height: viewer.lines[ids[0]]?.[0] === "@" ? 30 : 24
                width: code.contentWidth
                Repeater {
                    model: viewer.split ? 2 : 1
                    Rectangle {
                        id: cell
                        required property int index
                        property var line: viewer.lines[row.ids[index]] || ["", "", "", ""]
                        property string mark: line[0]
                        property color ink: mark === "+" ? T.green : mark === "-" ? T.red : mark === "@" ? T.accent : T.text
                        property bool actionable: viewer.canEdit && (mark === "+" || mark === "-" || line[3].startsWith("@@ "))
                        height: row.height
                        width: row.width / (viewer.split ? 2 : 1)
                        color: row.index === viewer.matchIndex ? T.alpha(T.gold, 0.22) : mark === " " || !mark ? "transparent" : T.alpha(ink, 0.095)
                        Rule { visible: cell.index === 1; height: parent.height; width: 1 }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            Item {
                                width: viewer.canEdit ? 31 : 0
                                height: row.height
                                ActionButton {
                                    anchors.centerIn: parent
                                    visible: cell.actionable
                                    width: 25; height: 21
                                    symbol: viewer.file?.area === "staged" ? "minus" : "add"
                                    tip: (viewer.file?.area === "staged" ? "Unstage " : "Stage ") + (cell.mark === "@" ? "hunk" : "line")
                                    enabled: !Store.busy
                                    onClicked: Store.request("partial", {index: Store.workIndex, row: row.index})
                                }
                            }
                            LabelText { visible: !viewer.split || cell.index === 0; width: 42; text: cell.line[1]; font.family: T.mono; font.pixelSize: 11; color: T.sub; horizontalAlignment: Text.AlignRight }
                            LabelText { visible: !viewer.split || cell.index === 1; width: 42; text: cell.line[2]; font.family: T.mono; font.pixelSize: 11; color: T.sub; horizontalAlignment: Text.AlignRight }
                            LabelText { width: 29; text: cell.mark === "@" ? "" : cell.mark; font: metrics.font; color: cell.ink; horizontalAlignment: Text.AlignHCenter }
                            LabelText {
                                leftPadding: cell.mark === "@" ? 0 : cell.line[3].match(/^ */)[0].length * metrics.averageCharacterWidth
                                text: cell.mark === "@" ? cell.line[3] : viewer.highlight(cell.line[3].replace(/^ +/, ""))
                                textFormat: cell.mark === "@" ? Text.PlainText : Text.StyledText
                                font: metrics.font
                                color: cell.ink
                            }
                        }
                    }
                }
            }
        }
    }
    LabelText {
        visible: !viewer.lines.length
        text: viewer.file ? "No textual changes" : "Select a file to view its diff"
        color: T.sub
        anchors.centerIn: parent
    }
}
