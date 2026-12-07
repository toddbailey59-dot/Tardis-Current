import QtQuick
import Quickshell
import Quickshell.Wayland

// Memory / temperature card opened by clicking the stats widget in the bar.
PanelWindow {
    id: popup
    property var shell
    property var settings: shell.settings
    property var stats: shell.stats

    readonly property real ui: 1.15
    readonly property int popupWidth: Math.round(460 * ui)
    readonly property int popupHeight: Math.round(420 * ui)

    readonly property real memUsedRatio: stats.memTotalKb > 0 ? stats.memUsedKb / stats.memTotalKb : 0
    readonly property real memCacheRatio: stats.memTotalKb > 0 ? stats.memCacheKb / stats.memTotalKb : 0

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
    visible: shell.systemOpen
    focusable: shell.systemOpen
    exclusionMode: ExclusionMode.Ignore
    screen: shell.currentScreen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "tardis-system"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    function tempTint(value) {
        if (value >= 85) return settings.red
        if (value >= 75) return settings.gold
        return settings.green
    }

    function memTint() {
        if (stats.memPct >= 90) return settings.red
        if (stats.memPct >= 75) return settings.gold
        return settings.green
    }

    onVisibleChanged: {
        if (visible) {
            stats.refreshSys()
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
                shell.closeSystem()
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
                spacing: 8

                Item {
                    width: parent.width
                    height: 28

                    Text {
                        anchors {
                            left: parent.left
                            verticalCenter: parent.verticalCenter
                        }
                        text: "SYSTEM"
                        color: settings.accentColor
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(12 * settings.fontScale))
                        font.bold: true
                        font.letterSpacing: 2
                    }

                    Text {
                        anchors {
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                        }
                        text: "UP " + stats.uptimeText
                        color: settings.muted
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                    }
                }

                Item {
                    width: parent.width
                    height: 14

                    Text {
                        anchors {
                            left: parent.left
                            verticalCenter: parent.verticalCenter
                        }
                        text: "MEMORY"
                        color: settings.accentColor
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                        font.bold: true
                        font.letterSpacing: 1.5
                    }

                    Text {
                        anchors {
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                        }
                        text: stats.memPct + "% USED"
                        color: popup.memTint()
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                        font.bold: true
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 16
                    radius: 8
                    color: settings.panelSoft
                    border.width: 1
                    border.color: settings.border

                    Item {
                        id: memTrack
                        anchors.fill: parent
                        anchors.margins: 3

                        Rectangle {
                            width: Math.max(0, memTrack.width * popup.memUsedRatio)
                            height: parent.height
                            radius: 5
                            color: settings.accentColor
                        }

                        Rectangle {
                            x: Math.max(0, memTrack.width * popup.memUsedRatio)
                            width: Math.max(0, Math.min(memTrack.width - x, memTrack.width * popup.memCacheRatio))
                            height: parent.height
                            radius: 5
                            color: settings.muted
                            opacity: 0.45
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: stats.gib(stats.memUsedKb) + " / " + stats.gib(stats.memTotalKb) + " GiB used  ·  " +
                          stats.gib(stats.memCacheKb) + " cache  ·  " +
                          stats.gib(stats.memAvailKb) + " available"
                    color: settings.muted
                    font.family: settings.fontFamily
                    font.pixelSize: Math.max(7, Math.round(9 * settings.fontScale))
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: stats.swapTotalKb > 0
                    text: "SWAP " + stats.gib(stats.swapUsedKb) + " / " + stats.gib(stats.swapTotalKb) + " GiB"
                    color: settings.muted
                    font.family: settings.fontFamily
                    font.pixelSize: Math.max(7, Math.round(9 * settings.fontScale))
                }

                Text {
                    text: "TEMPERATURE"
                    color: settings.accentColor
                    font.family: settings.fontFamily
                    font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                    font.bold: true
                    font.letterSpacing: 1.5
                }

                Grid {
                    width: parent.width
                    columns: 2
                    spacing: 6

                    Repeater {
                        model: stats.sensors

                        delegate: Rectangle {
                            required property var modelData
                            width: (parent.width - 6) / 2
                            height: 26
                            radius: Math.max(4, settings.cornerRadius - 6)
                            color: settings.panelSoft
                            border.width: 1
                            border.color: settings.border

                            Text {
                                anchors {
                                    left: parent.left
                                    leftMargin: 8
                                    verticalCenter: parent.verticalCenter
                                }
                                text: stats.sourceLabel(modelData.source) + " · " + modelData.label
                                color: settings.text
                                font.family: settings.fontFamily
                                font.pixelSize: Math.max(7, Math.round(9 * settings.fontScale))
                            }

                            Text {
                                anchors {
                                    right: parent.right
                                    rightMargin: 8
                                    verticalCenter: parent.verticalCenter
                                }
                                text: modelData.value + "°"
                                color: popup.tempTint(modelData.value)
                                font.family: settings.fontFamily
                                font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                                font.bold: true
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: "LOAD  " + stats.loadAvg.toFixed(2) + "  ·  " +
                          stats.load5.toFixed(2) + "  ·  " + stats.load15.toFixed(2)
                    color: settings.muted
                    font.family: settings.fontFamily
                    font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                }

                Text {
                    text: "TOP MEMORY"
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
                        model: stats.processes

                        delegate: Item {
                            required property var modelData
                            width: parent.width
                            height: 18

                            Text {
                                anchors {
                                    left: parent.left
                                    verticalCenter: parent.verticalCenter
                                }
                                width: parent.width - 70
                                text: modelData.name
                                color: settings.text
                                font.family: settings.fontFamily
                                font.pixelSize: Math.max(7, Math.round(10 * settings.fontScale))
                                elide: Text.ElideRight
                            }

                            Text {
                                anchors {
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                }
                                text: stats.gib(modelData.rss) + " GiB"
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
