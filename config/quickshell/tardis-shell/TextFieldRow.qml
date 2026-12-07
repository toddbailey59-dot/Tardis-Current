import QtQuick

Rectangle {
    id: row
    property string label: ""
    property string value: ""
    property string hint: ""
    property int fieldWidth: 160
    property var settings

    signal submitted(string newValue)

    height: 42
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
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        width: row.fieldWidth
        height: 28
        radius: row.settings ? Math.max(5, row.settings.cornerRadius - 6) : 6
        color: row.settings ? row.settings.bg : "#0a1424"
        border.width: 1
        border.color: row.settings ? row.settings.border : "#22558f"

        Text {
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                leftMargin: 7
                rightMargin: 7
            }
            text: row.hint
            color: row.settings ? row.settings.muted : "#9aa8c0"
            opacity: input.text.length > 0 ? 0 : 0.6
            elide: Text.ElideRight
            font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
            font.pixelSize: Math.max(7, Math.round(11 * (row.settings ? row.settings.fontScale : 1)))
        }

        TextInput {
            id: input
            anchors {
                fill: parent
                margins: 7
            }
            text: row.value
            color: row.settings ? row.settings.cream : "#efe5c6"
            selectionColor: row.settings ? row.settings.accentColor : "#22558f"
            font.family: row.settings ? row.settings.fontFamily : "JetBrains Mono"
            font.pixelSize: Math.max(7, Math.round(11 * (row.settings ? row.settings.fontScale : 1)))
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true

            onAccepted: {
                row.submitted(input.text)
                focus = false
            }
        }
    }
}
