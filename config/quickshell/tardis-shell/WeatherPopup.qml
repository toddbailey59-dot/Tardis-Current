import QtQuick
import Quickshell
import Quickshell.Wayland

// Forecast card opened by clicking the weather widget in the bar.
PanelWindow {
    id: popup
    property var shell
    property var settings: shell.settings
    property var stats: shell.stats

    // The content is laid out at its base size and scaled up as a whole.
    readonly property real ui: 1.15
    readonly property int popupWidth: Math.round(400 * ui)
    readonly property int popupHeight: Math.round(486 * ui)

    anchors {
        top: true
        left: true
    }
    margins {
        top: Math.round((screen.height - implicitHeight) / 2)
        left: Math.round((screen.width - implicitWidth) / 2)
    }
    implicitWidth: popupWidth
    implicitHeight: popupHeight
    color: "transparent"
    visible: shell.weatherOpen
    focusable: shell.weatherOpen
    exclusionMode: ExclusionMode.Ignore
    screen: shell.currentScreen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "tardis-weather"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    onVisibleChanged: {
        if (visible) {
            stats.refreshWeather()
            card.forceActiveFocus()
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        focus: true
        radius: settings.cornerRadius
        color: settings.panel
        opacity: settings.panelOpacity
        border.width: 2
        border.color: settings.border

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                shell.closeWeather()
                event.accepted = true
            }
        }

        Item {
            id: stage
            anchors.centerIn: parent
            width: Math.round(parent.width / popup.ui)
            height: Math.round(parent.height / popup.ui)
            scale: popup.ui

            Column {
                anchors {
                    fill: parent
                    margins: Math.max(10, settings.panelPadding)
                }
                spacing: 9

                Item {
                    width: parent.width
                    height: 28

                    Text {
                        anchors {
                            left: parent.left
                            verticalCenter: parent.verticalCenter
                        }
                        text: "WEATHER // " + (stats.weatherValid ? stats.weatherDesc.toUpperCase() : "NO DATA")
                        color: settings.accentColor
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(12 * settings.fontScale))
                        font.bold: true
                        font.letterSpacing: 1.5
                        elide: Text.ElideRight
                        width: parent.width - 92
                    }

                    UiButton {
                        anchors {
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                        }
                        width: 80
                        compact: true
                        label: "REFRESH"
                        settings: popup.settings
                        onClicked: popup.stats.refreshWeather()
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 78
                    radius: Math.max(6, settings.cornerRadius - 4)
                    color: settings.bg
                    border.width: 1
                    border.color: settings.border

                    BarIcon {
                        id: currentIcon
                        anchors {
                            left: parent.left
                            leftMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        settings: popup.settings
                        iconName: stats.weatherIconName
                        glyph: stats.weatherIcon
                        emoji: stats.weatherEmoji
                        size: 34
                        tint: settings.accentColor
                    }

                    Column {
                        anchors {
                            left: currentIcon.right
                            leftMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: 1

                        Text {
                            text: stats.weatherValid ? Math.round(stats.weatherTemp) + "°" + settings.weatherUnit : "--"
                            color: settings.cream
                            font.family: settings.fontFamily
                            font.pixelSize: Math.max(7, Math.round(24 * settings.fontScale))
                            font.bold: true
                        }

                        Text {
                            text: stats.weatherDesc
                            color: settings.muted
                            font.family: settings.fontFamily
                            font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                        }
                    }

                    Column {
                        anchors {
                            right: parent.right
                            rightMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: 2

                        Text {
                            text: "FEELS " + Math.round(stats.weatherFeels) + "°"
                            color: settings.text
                            font.family: settings.fontFamily
                            font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                        }

                        Text {
                            text: "HUMIDITY " + stats.weatherHumidity + "%"
                            color: settings.muted
                            font.family: settings.fontFamily
                            font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                        }

                        Text {
                            text: "WIND " + Math.round(stats.weatherWind) + " km/h"
                            color: settings.muted
                            font.family: settings.fontFamily
                            font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 18

                    Text {
                        text: "☀ RISE " + stats.clockLabel(stats.weatherSunrise)
                        color: settings.muted
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                    }

                    Text {
                        text: "☾ SET " + stats.clockLabel(stats.weatherSunset)
                        color: settings.muted
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                    }
                }

                Text {
                    text: "NEXT HOURS"
                    color: settings.accentColor
                    font.family: settings.fontFamily
                    font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                    font.bold: true
                    font.letterSpacing: 1.5
                }

                Row {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: stats.upcomingHours(6)

                        delegate: Rectangle {
                            required property var modelData
                            width: (parent.width - 5 * 6) / 6
                            height: 62
                            radius: Math.max(4, settings.cornerRadius - 6)
                            color: settings.panelSoft
                            border.width: 1
                            border.color: settings.border

                            Column {
                                anchors.centerIn: parent
                                spacing: 1

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: stats.hourLabel(modelData.time)
                                    color: settings.muted
                                    font.family: settings.fontFamily
                                    font.pixelSize: Math.max(7, Math.round(9 * settings.fontScale))
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: stats.iconFor(modelData.code)
                                    color: settings.accentColor
                                    font.family: settings.fontFamily
                                    font.pixelSize: Math.max(7, Math.round(14 * settings.fontScale))
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Math.round(modelData.temp) + "°"
                                    color: settings.text
                                    font.family: settings.fontFamily
                                    font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                                    font.bold: true
                                }
                            }
                        }
                    }
                }

                Text {
                    text: "7-DAY"
                    color: settings.accentColor
                    font.family: settings.fontFamily
                    font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                    font.bold: true
                    font.letterSpacing: 1.5
                }

                Column {
                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: stats.weatherDaily

                        delegate: Item {
                            required property var modelData
                            required property int index
                            width: parent.width
                            height: 22

                            Text {
                                anchors {
                                    left: parent.left
                                    verticalCenter: parent.verticalCenter
                                }
                                width: 84
                                text: index === 0 ? "Today" : stats.dayLabel(modelData.date)
                                color: settings.text
                                font.family: settings.fontFamily
                                font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                                elide: Text.ElideRight
                            }

                            Text {
                                anchors {
                                    left: parent.left
                                    leftMargin: 90
                                    verticalCenter: parent.verticalCenter
                                }
                                text: stats.iconFor(modelData.code)
                                color: settings.accentColor
                                font.family: settings.fontFamily
                                font.pixelSize: Math.max(7, Math.round(12 * settings.fontScale))
                            }

                            Text {
                                anchors {
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                }
                                text: (modelData.precip > 0 ? "☂ " + modelData.precip + "%   " : "") +
                                      Math.round(modelData.min) + "° / " + Math.round(modelData.max) + "°"
                                color: settings.muted
                                font.family: settings.fontFamily
                                font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                            }
                        }
                    }
                }
            }
        }
    }
}
