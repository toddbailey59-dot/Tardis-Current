import QtQuick

Rectangle {
    id: row

    property string label: ""
    // Array of { label, value }
    property var options: []
    property string value: ""
    property var settings
    property int fieldWidth: 260
    property bool expanded: false

    signal selected(string newValue)

    function labelFor(v) {
        for (let i = 0; i < options.length; ++i) {
            if (options[i].value === v)
                return options[i].label
        }
        return v && v.length > 0 ? v : "Default"
    }

    height: 42 + (expanded ? optionList.height + 6 : 0)
    color: "transparent"

    Behavior on height {
        enabled: row.settings ? row.settings.animate : false
        NumberAnimation { duration: row.settings ? row.settings.fastDuration : 0 }
    }

    Text {
        anchors {
            left: parent.left
            verticalCenter: selector.verticalCenter
        }
        text: row.label
        color: row.settings ? row.settings.text : "#efe5c6"
        font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
        font.pixelSize: Math.max(7, Math.round(12 * (row.settings ? row.settings.fontScale : 1)))
    }

    Rectangle {
        id: selector
        anchors {
            right: parent.right
            top: parent.top
            topMargin: 7
        }
        width: row.fieldWidth
        height: 28
        radius: row.settings ? Math.max(5, row.settings.cornerRadius - 6) : 6
        color: row.settings ? row.settings.bg : "#0a1424"
        border.width: 1
        border.color: row.expanded
            ? (row.settings ? row.settings.accentColor : "#e5b64c")
            : (row.settings ? row.settings.border : "#22558f")

        Text {
            anchors {
                left: parent.left
                right: chevron.left
                verticalCenter: parent.verticalCenter
                leftMargin: 7
                rightMargin: 4
            }
            text: row.labelFor(row.value)
            color: row.settings ? row.settings.cream : "#efe5c6"
            elide: Text.ElideRight
            font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
            font.pixelSize: Math.max(7, Math.round(11 * (row.settings ? row.settings.fontScale : 1)))
        }

        Text {
            id: chevron
            anchors {
                right: parent.right
                rightMargin: 7
                verticalCenter: parent.verticalCenter
            }
            text: row.expanded ? "▴" : "▾"
            color: row.settings ? row.settings.muted : "#9aa8c0"
            font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
            font.pixelSize: Math.max(7, Math.round(10 * (row.settings ? row.settings.fontScale : 1)))
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: row.expanded = !row.expanded
        }
    }

    Rectangle {
        id: optionList
        anchors {
            top: selector.bottom
            right: parent.right
            topMargin: 4
        }
        width: row.fieldWidth
        height: optionColumn.implicitHeight + 8
        radius: row.settings ? Math.max(5, row.settings.cornerRadius - 6) : 6
        color: row.settings ? row.settings.bg : "#0a1424"
        border.width: 1
        border.color: row.settings ? row.settings.border : "#22558f"
        visible: row.expanded

        Column {
            id: optionColumn
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 4
            }

            Repeater {
                model: row.options

                delegate: Rectangle {
                    width: optionColumn.width
                    height: 24
                    radius: 4
                    color: optionArea.containsMouse
                        ? (row.settings ? row.settings.panelSoft : "#123a6b")
                        : "transparent"

                    Text {
                        anchors {
                            left: parent.left
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                            leftMargin: 6
                            rightMargin: 6
                        }
                        text: (modelData.value === row.value ? "✓ " : "   ") + modelData.label
                        color: modelData.value === row.value
                            ? (row.settings ? row.settings.accentColor : "#e5b64c")
                            : (row.settings ? row.settings.text : "#efe5c6")
                        elide: Text.ElideRight
                        font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(10 * (row.settings ? row.settings.fontScale : 1)))
                    }

                    MouseArea {
                        id: optionArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            row.selected(modelData.value)
                            row.expanded = false
                        }
                    }
                }
            }
        }
    }
}
