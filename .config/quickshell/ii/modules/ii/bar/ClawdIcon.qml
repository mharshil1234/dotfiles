import QtQuick

// Clawd, the Claude Code mascot, drawn from the same blocks as in the terminal (16 x 10 units)
Item {
    id: root
    property real unit: 1.5
    property color color: "#d97757"
    implicitWidth: Math.round(16 * unit)
    implicitHeight: Math.round(10 * unit)
    Repeater {
        model: [ // x, y, width, height
            [2, 0, 12, 2],                             // head
            [2, 2, 2, 2], [5, 2, 6, 2], [12, 2, 2, 2], // eyes are the gaps
            [0, 4, 16, 2],                             // arms
            [2, 6, 12, 2],                             // body
            [3, 8, 1, 2], [5, 8, 1, 2], [10, 8, 1, 2], [12, 8, 1, 2] // legs
        ]
        delegate: Rectangle { // edges on whole pixels, so it stays sharp without seams
            required property var modelData
            x: Math.round(modelData[0] * root.unit)
            y: Math.round(modelData[1] * root.unit)
            width: Math.round((modelData[0] + modelData[2]) * root.unit) - x
            height: Math.round((modelData[1] + modelData[3]) * root.unit) - y
            color: root.color
            antialiasing: false
        }
    }
}
