import QtQuick
import Quickshell
import Quickshell.Widgets

// Renders a bar icon using the live icon style:
//   glyph   - original unicode symbol in the current font
//   papirus - full colour icon from the system icon theme
//   emoji   - Noto Color Emoji glyph
Item {
    id: barIcon

    property var settings
    property string iconName: ""
    property string glyph: ""
    property string emoji: ""
    property int size: 14
    property color tint: settings ? settings.accentColor : "#e5b64c"

    readonly property string style: settings && settings.iconStyle ? settings.iconStyle : "papirus"
    readonly property bool useImage: style === "papirus" && iconName.length > 0
    readonly property int scaledSize: Math.max(8, Math.round(size * (settings ? settings.fontScale : 1)))

    implicitWidth: useImage ? scaledSize : label.implicitWidth
    implicitHeight: scaledSize

    IconImage {
        anchors.centerIn: parent
        implicitSize: barIcon.scaledSize
        source: Quickshell.iconPath(barIcon.iconName, barIcon.iconName)
        visible: barIcon.useImage
        asynchronous: true
    }

    Text {
        id: label
        anchors.centerIn: parent
        visible: !barIcon.useImage
        text: barIcon.style === "emoji" && barIcon.emoji.length > 0 ? barIcon.emoji : barIcon.glyph
        color: barIcon.tint
        font.family: barIcon.style === "emoji"
            ? "Noto Color Emoji"
            : (barIcon.settings ? barIcon.settings.fontFamily : "JetBrains Mono")
        font.pixelSize: Math.max(7, barIcon.scaledSize)
    }
}
