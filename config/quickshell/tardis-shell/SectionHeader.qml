import QtQuick

Rectangle {
    id: section
    property string label: ""
    property var settings

    width: 100
    height: 32
    color: "transparent"

    Row {
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        spacing: 8

        Text {
            id: sectionLabel
            anchors.verticalCenter: parent.verticalCenter
            text: section.label
            color: section.settings ? section.settings.accentColor : "#e5b64c"
            font.family: section.settings ? section.settings.fontFamily : "JetBrains Mono"
            font.pixelSize: Math.max(7, Math.round(11 * (section.settings ? section.settings.fontScale : 1)))
            font.bold: true
            font.letterSpacing: 1.5
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(8, section.width - sectionLabel.width - 16)
            height: 1
            color: section.settings ? section.settings.border : "#22558f"
        }
    }
}
