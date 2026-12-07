import QtQuick
import Quickshell
import Quickshell.Wayland

// Month calendar opened by clicking the clock in the bar.
PanelWindow {
    id: popup
    property var shell
    property var settings: shell.settings

    // The content is laid out at its base size and scaled up as a whole.
    readonly property real ui: 1.15
    readonly property int popupWidth: Math.round(340 * ui)
    readonly property int popupHeight: Math.round(356 * ui)
    readonly property int gridSpacing: 2

    property date viewMonth: new Date()
    property date today: shell.now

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
    visible: shell.calendarOpen
    focusable: shell.calendarOpen
    exclusionMode: ExclusionMode.Ignore
    screen: shell.currentScreen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "tardis-calendar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    function dayAt(index) {
        const first = new Date(viewMonth.getFullYear(), viewMonth.getMonth(), 1)
        const d = new Date(first)
        d.setDate(1 - first.getDay() + index)
        return d
    }

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() &&
               a.getMonth() === b.getMonth() &&
               a.getDate() === b.getDate()
    }

    function shiftMonth(delta) {
        viewMonth = new Date(viewMonth.getFullYear(), viewMonth.getMonth() + delta, 1)
    }

    function goToday() {
        viewMonth = new Date(today.getFullYear(), today.getMonth(), 1)
    }

    onVisibleChanged: {
        if (visible) {
            goToday()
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
                shell.closeCalendar()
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

                    UiButton {
                        anchors {
                            left: parent.left
                            verticalCenter: parent.verticalCenter
                        }
                        width: 30
                        compact: true
                        label: "‹"
                        settings: popup.settings
                        onClicked: popup.shiftMonth(-1)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: Qt.formatDate(popup.viewMonth, "MMMM yyyy").toUpperCase()
                        color: settings.accentColor
                        font.family: settings.fontFamily
                        font.pixelSize: Math.max(7, Math.round(13 * settings.fontScale))
                        font.bold: true
                        font.letterSpacing: 1.5
                    }

                    UiButton {
                        anchors {
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                        }
                        width: 30
                        compact: true
                        label: "›"
                        settings: popup.settings
                        onClicked: popup.shiftMonth(1)
                    }
                }

                Row {
                    width: parent.width
                    spacing: popup.gridSpacing

                    Repeater {
                        model: ["S", "M", "T", "W", "T", "F", "S"]

                        delegate: Text {
                            required property var modelData
                            width: (parent.width - 6 * popup.gridSpacing) / 7
                            text: modelData
                            color: settings.muted
                            font.family: settings.fontFamily
                            font.pixelSize: Math.max(7, Math.round(9 * settings.fontScale))
                            font.bold: true
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }

                Grid {
                    id: grid
                    width: parent.width
                    columns: 7
                    spacing: popup.gridSpacing

                    Repeater {
                        model: 42

                        delegate: Rectangle {
                            required property int index
                            readonly property date day: popup.dayAt(index)
                            readonly property bool inMonth: day.getMonth() === popup.viewMonth.getMonth()
                            readonly property bool isToday: popup.sameDay(day, popup.today)

                            width: (grid.width - 6 * popup.gridSpacing) / 7
                            height: 30
                            radius: 6
                            color: isToday ? settings.accentColor : "transparent"
                            border.width: 1
                            border.color: isToday ? settings.accentColor : (inMonth ? settings.panelSoft : "transparent")

                            Text {
                                anchors.centerIn: parent
                                text: parent.day.getDate()
                                color: parent.isToday
                                    ? settings.bg
                                    : (parent.inMonth ? settings.text : settings.muted)
                                opacity: parent.inMonth || parent.isToday ? 1 : 0.45
                                font.family: settings.fontFamily
                                font.pixelSize: Math.max(7, Math.round(11 * settings.fontScale))
                                font.bold: parent.isToday
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 8

                    UiButton {
                        width: 80
                        label: "TODAY"
                        settings: popup.settings
                        onClicked: popup.goToday()
                    }

                    UiButton {
                        width: parent.width - 88
                        label: "OPEN TARDIS CALENDAR"
                        settings: popup.settings
                        onClicked: {
                            popup.shell.run(["/home/doctor/.local/bin/tardis-actions", "open-calendar"])
                            popup.shell.closeCalendar()
                        }
                    }
                }
            }
        }
    }
}
