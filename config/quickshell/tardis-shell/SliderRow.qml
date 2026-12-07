import QtQuick

Rectangle {
    id: row
    property string label: ""
    property real value: 0
    property real minimum: 0
    property real maximum: 100
    property real step: 1
    property bool integer: true
    property string suffix: ""
    property var settings

    signal changed(real newValue)

    height: 46
    color: "transparent"

    Text {
        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
        }
        text: row.label
        color: row.settings ? row.settings.text : "#efe5c6"
        font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
        font.pixelSize: Math.max(7, Math.round(12 * (row.settings ? row.settings.fontScale : 1)))
    }

    Rectangle {
        id: track
        anchors {
            right: parent.right
            rightMargin: 62
            verticalCenter: parent.verticalCenter
        }
        width: Math.max(80, parent.width * 0.42)
        height: 8
        radius: 4
        color: row.settings ? row.settings.bg : "#0a1424"
        border.width: 1
        border.color: row.settings ? row.settings.border : "#22558f"

        Rectangle {
            width: Math.max(0, Math.min(track.width,
                (row.value - row.minimum) / Math.max(0.0001, row.maximum - row.minimum) * track.width))
            height: track.height
            radius: track.radius
            color: row.settings ? row.settings.accentColor : "#22558f"
            opacity: 0.8
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -7
            cursorShape: Qt.PointingHandCursor

            function apply(xPos) {
                const frac = Math.max(0, Math.min(1, (xPos - 7) / track.width))
                const raw = row.minimum + frac * (row.maximum - row.minimum)
                const stepped = Math.round(raw / row.step) * row.step
                const clamped = Math.max(row.minimum, Math.min(row.maximum, stepped))
                row.changed(row.integer ? Math.round(clamped) : Math.round(clamped * 100) / 100)
            }

            onPressed: apply(mouse.x)
            onPositionChanged: { if (pressed) apply(mouse.x) }
        }
    }

    Text {
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        width: 54
        horizontalAlignment: Text.AlignRight
        text: (row.integer ? Math.round(row.value) : row.value.toFixed(2)) + row.suffix
        color: row.settings ? row.settings.cream : "#efe5c6"
        font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
        font.pixelSize: Math.max(7, Math.round(12 * (row.settings ? row.settings.fontScale : 1)))
    }
}
