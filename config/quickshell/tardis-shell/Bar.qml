import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

Variants {
    id: barVariants
    model: Quickshell.screens

    property var shell

    delegate: PanelWindow {
        id: bar
        property var modelData
        property var settings: shell.settings
        property var hyprMonitor: Hyprland.monitorFor(modelData)

        property string tipText: ""
        property real tipAnchorX: 0
        property bool tipShown: false
        property string pendingTipText: ""
        property var pendingTipItem: null
        property real pendingTipX: 0

        property Timer tipTimer: Timer {
            repeat: false
            onTriggered: bar.commitTip()
        }

        function showTip(text, item, localX) {
            if (!settings.showTooltips) return
            pendingTipText = text
            pendingTipItem = item
            pendingTipX = localX
            if (settings.tooltipDelay > 0) {
                tipTimer.interval = settings.tooltipDelay
                tipTimer.restart()
            } else {
                commitTip()
            }
        }

        function commitTip() {
            if (!settings.showTooltips || !pendingTipItem) return
            tipText = pendingTipText
            tipAnchorX = pendingTipItem.mapToItem(tipCoords, pendingTipX, 0).x
            tipShown = true
        }

        function hideTip() {
            tipTimer.stop()
            tipShown = false
            tipText = ""
            pendingTipItem = null
        }

        screen: modelData

        anchors {
            top: settings.barPosition !== "bottom"
            bottom: settings.barPosition === "bottom"
            left: true
            right: true
        }
        margins {
            top: settings.barPosition === "bottom" ? 0 : settings.barMargin
            bottom: settings.barPosition === "bottom" ? settings.barMargin : 0
            left: settings.barMargin
            right: settings.barMargin
        }
        implicitHeight: settings.barHeight
        color: "transparent"
        visible: !settings.barHidden
        focusable: false
        exclusionMode: ExclusionMode.Normal
        // Space reserved from the screen edge: bar margin + bar + the gap to windows.
        exclusiveZone: settings.barHidden ? 0 : settings.barMargin + settings.barHeight + settings.barGap

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "tardis-bar"

        Rectangle {
            anchors.fill: parent
            radius: settings.cornerRadius
            color: settings.bg
            opacity: settings.barOpacity
            border.width: 1
            border.color: settings.border
        }

        // Coordinate space inside the window, used to anchor the tooltip pill.
        Item {
            id: tipCoords
            anchors.fill: parent
        }

        Row {
            anchors {
                left: parent.left
                leftMargin: 8
                verticalCenter: parent.verticalCenter
            }
            spacing: Math.max(2, settings.barSpacing - 4)

            MouseArea {
                id: logoArea
                visible: settings.showLogo
                width: logoRow.implicitWidth
                height: parent.height
                hoverEnabled: true
                onEntered: bar.showTip("TARDIS shell  ·  SUPER+H for keybinds", logoArea, mouseX)
                onExited: bar.hideTip()

                Row {
                    id: logoRow
                    height: parent.height
                    spacing: 4

                    BarIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        settings: bar.settings
                        iconName: "utilities-terminal"
                        glyph: "◈"
                        emoji: "🛸"
                        size: 14
                        tint: settings.accentColor
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "TARDIS"
                        color: settings.accentColor
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(12 * (settings ? settings.fontScale : 1)))
                        font.bold: true
                    }
                }
            }

            Item { width: 6; height: 1 }

            Repeater {
                model: Hyprland.workspaces.values.filter(ws => hyprMonitor && ws.monitor && ws.monitor.id === hyprMonitor.id)

                delegate: Rectangle {
                    required property var modelData
                    property bool isActive: modelData.active
                    property bool isUrgent: modelData.urgent

                    width: settings.showWorkspaceNumbers ? settings.workspaceWidth : 12
                    height: 24
                    radius: Math.max(4, settings.cornerRadius - 6)
                    color: isActive ? settings.accentColor : (isUrgent ? settings.red : "transparent")
                    border.width: isActive ? 0 : 1
                    border.color: settings.border

                    Text {
                        anchors.centerIn: parent
                        visible: settings.showWorkspaceNumbers
                        text: String(modelData.id)
                        color: isActive ? settings.bg : settings.text
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                        font.bold: isActive
                    }

                    MouseArea {
                        id: workspaceArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.activate()
                        onEntered: {
                            const state = isActive ? "active" : (isUrgent ? "urgent" : "idle")
                            bar.showTip("Workspace " + modelData.id + "  ·  " + state + "  ·  click to switch", workspaceArea, mouseX)
                        }
                        onExited: bar.hideTip()
                    }
                }
            }
        }

        Item {
            id: windowTitle
            anchors.centerIn: parent
            visible: settings.showWindowTitle
            width: Math.min(parent.width * 0.42, 520)
            height: Math.max(14, Math.round(16 * (settings ? settings.fontScale : 1)))

            readonly property bool hasWindow: !!(Hyprland.activeToplevel && Hyprland.activeToplevel.title)
            readonly property string liveTitle: hasWindow ? Hyprland.activeToplevel.title : "TARDIS // READY"
            readonly property int titleDuration: settings && settings.animate
                ? Math.max(140, Math.round(settings.fastDuration * 2))
                : 0

            property string lastTitle: liveTitle
            property string previousTitle: ""

            onLiveTitleChanged: {
                previousTitle = lastTitle
                lastTitle = liveTitle
                titleSwap.restart()
            }

            // Softly pulsing accent dot while no window is focused.
            Rectangle {
                id: idleDot
                visible: !windowTitle.hasWindow
                width: 6
                height: 6
                radius: 3
                color: settings.accentColor
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, (windowTitle.width - titleCur.implicitWidth) / 2 - 14)

                SequentialAnimation on opacity {
                    running: idleDot.visible && settings.animate
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                }
            }

            Text {
                id: titlePrev
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: windowTitle.previousTitle
                color: settings.muted
                opacity: 0
                elide: Text.ElideMiddle
                maximumLineCount: 1
                font.family: settings ? settings.fontFamily : "JetBrains Mono"
                font.pixelSize: Math.max(7, Math.round(12 * (settings ? settings.fontScale : 1)))
            }

            Text {
                id: titleCur
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: windowTitle.liveTitle
                color: windowTitle.hasWindow ? settings.accentColor : settings.muted
                elide: Text.ElideMiddle
                maximumLineCount: 1
                font.family: settings ? settings.fontFamily : "JetBrains Mono"
                font.pixelSize: Math.max(7, Math.round(12 * (settings ? settings.fontScale : 1)))
                transform: Translate { id: titleShift; y: 0 }

                Behavior on color {
                    enabled: settings && settings.animate
                    ColorAnimation { duration: windowTitle.titleDuration }
                }
            }

            // Old title fades out while the new one fades in with a tiny lift.
            ParallelAnimation {
                id: titleSwap
                NumberAnimation {
                    target: titlePrev
                    property: "opacity"
                    from: 1
                    to: 0
                    duration: windowTitle.titleDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: titleCur
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: windowTitle.titleDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: titleShift
                    property: "y"
                    from: 3
                    to: 0
                    duration: windowTitle.titleDuration
                    easing.type: Easing.OutCubic
                }
            }

            MouseArea {
                id: titleArea
                anchors.fill: parent
                hoverEnabled: true
                onEntered: bar.showTip("Focused window: " + (Hyprland.activeToplevel && Hyprland.activeToplevel.title ? Hyprland.activeToplevel.title : "none"), titleArea, mouseX)
                onExited: bar.hideTip()
            }
        }

        Row {
            anchors {
                right: parent.right
                rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            spacing: settings.barSpacing

            MouseArea {
                id: weatherArea
                visible: settings.showWeather
                width: weatherRow.implicitWidth
                height: parent.height
                hoverEnabled: true
                cursorShape: settings.popupsEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (!settings.popupsEnabled) return
                    bar.hideTip()
                    shell.toggleWeather()
                }
                onEntered: bar.showTip(
                    shell.stats.weatherDesc + "  ·  " + Math.round(shell.stats.weatherTemp) + "°" + settings.weatherUnit +
                    "  ·  humidity " + shell.stats.weatherHumidity + "%  ·  click for forecast", weatherArea, mouseX)
                onExited: bar.hideTip()

                Row {
                    id: weatherRow
                    height: parent.height
                    spacing: 4

                    BarIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: settings.iconStyle !== "glyph"
                        settings: bar.settings
                        iconName: shell.stats.weatherIconName
                        glyph: shell.stats.weatherIcon
                        emoji: shell.stats.weatherEmoji
                        size: 14
                        tint: settings.accentColor
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: settings.iconStyle === "glyph" ? shell.stats.weatherText : shell.stats.weatherTempText
                        color: settings.accentColor
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                        font.bold: true
                    }
                }
            }

            Text {
                id: sysStats
                anchors.verticalCenter: parent.verticalCenter
                visible: settings.showSysStats
                text: shell.stats.sysText
                color: {
                    if (!settings.warningColors) return settings.muted
                    const hot = shell.stats.barTemp >= 85 || shell.stats.memPct >= 90
                    const warm = shell.stats.barTemp >= 75 || shell.stats.memPct >= 75
                    return hot ? settings.red : (warm ? settings.gold : settings.muted)
                }
                font.family: settings ? settings.fontFamily : "JetBrains Mono"
                font.pixelSize: Math.max(7, Math.round(10 * (settings ? settings.fontScale : 1)))

                MouseArea {
                    id: statsArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: settings.popupsEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!settings.popupsEnabled || !settings.showSysStats) return
                        shell.toggleSystem()
                    }
                    onEntered: bar.showTip(
                        "Load " + shell.stats.loadAvg.toFixed(2) +
                        "  ·  CPU " + shell.stats.cpuTemp + "°  GPU " + shell.stats.gpuTemp + "°" +
                        "  ·  RAM " + shell.stats.gib(shell.stats.memUsedKb) + "/" + shell.stats.gib(shell.stats.memTotalKb) + " GiB (" + shell.stats.memPct + "%)" +
                        "  ·  click for details", statsArea, mouseX)
                    onExited: bar.hideTip()
                }
            }

            MouseArea {
                id: audioArea
                visible: settings.showAudio
                width: audioRow.implicitWidth
                height: parent.height
                hoverEnabled: true
                onEntered: bar.showTip(
                    audio.available
                        ? audio.name + "  ·  " + (audio.muted ? "muted" : Math.round(audio.volume * 100) + "% volume")
                        : "No audio output detected", audioArea, mouseX)
                onExited: bar.hideTip()

                Row {
                    id: audioRow
                    height: parent.height
                    spacing: 4

                    BarIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: settings.iconStyle !== "glyph"
                        settings: bar.settings
                        iconName: audio.muted || !audio.available ? "audio-volume-muted" : "audio-volume-high"
                        glyph: "◌"
                        emoji: audio.muted || !audio.available ? "🔇" : "🔊"
                        size: 14
                        tint: audio.muted ? settings.red : settings.muted
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: settings.iconStyle === "glyph"
                            ? (audio.available ? (audio.muted ? "◌ MUTE" : "◖ " + Math.round(audio.volume * 100) + "%") : "◌ AUDIO")
                            : (audio.available ? (audio.muted ? "MUTE" : Math.round(audio.volume * 100) + "%") : "AUDIO")
                        color: audio.muted ? settings.red : settings.muted
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                    }
                }
            }

            MouseArea {
                id: notifArea
                visible: settings.showNotifications
                width: notifRow.implicitWidth
                height: parent.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: shell.toggleNotifications()
                onEntered: bar.showTip(
                    shell.notificationCount > 0
                        ? shell.notificationCount + " notification" + (shell.notificationCount === 1 ? "" : "s") + "  ·  click to open"
                        : "No notifications", notifArea, mouseX)
                onExited: bar.hideTip()

                Row {
                    id: notifRow
                    height: parent.height
                    spacing: 4

                    BarIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: settings.iconStyle !== "glyph"
                        settings: bar.settings
                        iconName: shell.notificationCount > 0 ? "notifications" : "ayatana-indicator-notification-read"
                        glyph: shell.notificationCount > 0 ? "●" : "○"
                        emoji: shell.notificationCount > 0 ? "🔔" : "🔕"
                        size: 14
                        tint: shell.notificationCount > 0 ? settings.accentColor : settings.muted
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: settings.iconStyle === "glyph" || shell.notificationCount > 0
                        text: settings.iconStyle === "glyph"
                            ? (shell.notificationCount > 0 ? "● " + shell.notificationCount : "○")
                            : String(shell.notificationCount)
                        color: shell.notificationCount > 0 ? settings.accentColor : settings.muted
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                    }
                }
            }

            Text {
                id: clockText
                visible: settings.showClock
                anchors.verticalCenter: parent.verticalCenter
                text: settings.clockFormat.length > 0
                    ? Qt.formatDateTime(clock.date, settings.clockFormat)
                    : Qt.formatTime(clock.date, settings.clock24h ? "HH:mm" : "h:mm ap") +
                      (settings.clockSeconds ? ":" + Qt.formatTime(clock.date, "ss") : "") +
                      (settings.clockShowDate ? "  " + Qt.formatDate(clock.date, "ddd d MMM") : "")
                color: settings.cream
                font.family: settings ? settings.fontFamily : "JetBrains Mono"
                font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))

                MouseArea {
                    id: clockArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: settings.popupsEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!settings.popupsEnabled) return
                        bar.hideTip()
                        shell.toggleCalendar()
                    }
                    onEntered: bar.showTip(Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy  ·  " + (settings.clock24h ? "HH:mm:ss" : "h:mm:ss ap")) + "  ·  click for calendar", clockArea, mouseX)
                    onExited: bar.hideTip()
                }
            }

            Rectangle {
                id: gear
                visible: settings.showGear
                width: 24
                height: 24
                radius: 7
                color: settings.panelSoft
                border.width: 1
                border.color: settings.border

                BarIcon {
                    anchors.centerIn: parent
                    settings: bar.settings
                    iconName: "preferences-system"
                    glyph: "⚙"
                    emoji: "⚙️"
                    size: 14
                    tint: settings.accentColor
                }

                MouseArea {
                    id: gearArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shell.toggleSettings()
                    onEntered: bar.showTip("TARDIS settings  ·  click to open", gearArea, mouseX)
                    onExited: bar.hideTip()
                }
            }
        }

        SystemClock {
            id: clock
            precision: SystemClock.Seconds
        }

        Audio {
            id: audio
        }

        // Pill-shaped tooltip, floating just below the bar on its own layer.
        PanelWindow {
            id: tipWindow
            screen: modelData

            anchors {
                top: settings.barPosition !== "bottom"
                bottom: settings.barPosition === "bottom"
                left: true
                right: true
            }
            margins {
                top: settings.barPosition === "bottom" ? 0 : settings.barHeight + settings.barMargin + 10
                bottom: settings.barPosition === "bottom" ? settings.barHeight + settings.barMargin + 10 : 0
                left: settings.barMargin
                right: settings.barMargin
            }
            implicitHeight: 30
            color: "transparent"
            visible: bar.tipShown && bar.tipText.length > 0 && !settings.barHidden
            focusable: false
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "tardis-bar-tooltip"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                id: pill
                anchors.verticalCenter: parent.verticalCenter
                height: 28
                width: Math.min(tipLabel.implicitWidth + 28, tipWindow.width - 8)
                radius: height / 2
                color: settings.panel
                opacity: settings.panelOpacity
                border.width: 1
                border.color: settings.border
                x: Math.min(Math.max(4, bar.tipAnchorX - width / 2), tipWindow.width - width - 4)

                Text {
                    id: tipLabel
                    anchors.centerIn: parent
                    text: bar.tipText
                    color: settings.cream
                    font.family: settings ? settings.fontFamily : "JetBrains Mono"
                    font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                }
            }
        }
    }
}
