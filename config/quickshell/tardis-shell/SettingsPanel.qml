import QtQuick

Modal {
    id: settingsPanel
    title: "TARDIS SHELL SETTINGS"
    cardWidth: 660
    cardHeight: 680
    open: shell ? shell.settingsOpen : false
    scrimOpacity: shell && shell.settingsPreview ? 0.1 : (settings ? settings.scrimOpacity : 0.6)
    onCloseRequested: shell.closeSettings()
    onOpenChanged: { if (!open && shell) shell.settingsPreview = false }

    property var shell
    property var settings: shell ? shell.settings : null

    Flickable {
        anchors.fill: parent
        contentHeight: contentColumn.implicitHeight + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: contentColumn
            width: parent.width
            spacing: 6

            Text {
                width: parent.width
                text: "Changes apply instantly and save to settings.json."
                color: settings ? settings.muted : "#9aa8c0"
                font.family: settings ? settings.fontFamily : "JetBrains Mono"
                font.pixelSize: Math.max(7, Math.round(10 * (settings ? settings.fontScale : 1)))
            }

            // ---------------------------------------------------------- APPEARANCE
            SectionHeader {
                width: parent.width
                label: "APPEARANCE"
                settings: settingsPanel.settings
            }

            Rectangle {
                width: parent.width
                height: 48
                radius: settings ? Math.max(6, settings.cornerRadius - 4) : 8
                color: settings ? settings.bg : "#0a1424"
                border.width: 1
                border.color: settings ? settings.border : "#22558f"

                Row {
                    anchors {
                        fill: parent
                        margins: 8
                    }
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        text: "ACCENT"
                        color: settings ? settings.text : "#efe5c6"
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                    }

                    Repeater {
                        model: ["blue", "gold", "green", "red"]

                        delegate: Rectangle {
                            width: 32
                            height: 28
                            radius: 7
                            color: {
                                if (modelData === "blue") return settings ? settings.blue : "#22558f"
                                if (modelData === "gold") return settings ? settings.gold : "#e5b64c"
                                if (modelData === "green") return settings ? settings.green : "#c3e88d"
                                return settings ? settings.red : "#f07178"
                            }
                            border.width: settings && settings.accent === modelData && !settings.accentCustom ? 3 : 1
                            border.color: settings ? settings.cream : "#efe5c6"

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    settings.accent = modelData
                                    settings.accentCustom = ""
                                    settings.save()
                                }
                            }
                        }
                    }
                }
            }

            TextFieldRow {
                width: parent.width
                label: "Custom accent"
                value: settings ? settings.accentCustom : ""
                hint: "#rrggbb or #rrggbbaa (empty = preset)"
                fieldWidth: 230
                settings: settingsPanel.settings
                onSubmitted: newValue => settings.set("accentCustom", newValue)
            }

            Rectangle {
                width: parent.width
                height: 44
                radius: settings ? Math.max(6, settings.cornerRadius - 4) : 8
                color: settings ? settings.bg : "#0a1424"
                border.width: 1
                border.color: settings ? settings.border : "#22558f"

                Row {
                    anchors {
                        fill: parent
                        margins: 8
                    }
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        text: "THEME"
                        color: settings ? settings.text : "#efe5c6"
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                    }

                    UiButton {
                        width: (parent.width - 60 - 16) / 4
                        compact: true
                        label: "TARDIS"
                        active: settings && settings.theme === "tardis"
                        settings: settingsPanel.settings
                        onClicked: settings.applyTheme("tardis")
                    }
                    UiButton {
                        width: (parent.width - 60 - 16) / 4
                        compact: true
                        label: "MIDNIGHT"
                        active: settings && settings.theme === "midnight"
                        settings: settingsPanel.settings
                        onClicked: settings.applyTheme("midnight")
                    }
                    UiButton {
                        width: (parent.width - 60 - 16) / 4
                        compact: true
                        label: "EMBER"
                        active: settings && settings.theme === "ember"
                        settings: settingsPanel.settings
                        onClicked: settings.applyTheme("ember")
                    }
                    UiButton {
                        width: (parent.width - 60 - 16) / 4
                        compact: true
                        label: "NORD"
                        active: settings && settings.theme === "nord"
                        settings: settingsPanel.settings
                        onClicked: settings.applyTheme("nord")
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 44
                radius: settings ? Math.max(6, settings.cornerRadius - 4) : 8
                color: settings ? settings.bg : "#0a1424"
                border.width: 1
                border.color: settings ? settings.border : "#22558f"

                Row {
                    anchors {
                        fill: parent
                        margins: 8
                    }
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        text: "ICONS"
                        color: settings ? settings.text : "#efe5c6"
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                    }

                    UiButton {
                        width: (parent.width - 60 - 8) / 3
                        compact: true
                        label: "GLYPH"
                        active: settings && settings.iconStyle === "glyph"
                        settings: settingsPanel.settings
                        onClicked: { settings.iconStyle = "glyph"; settings.save() }
                    }
                    UiButton {
                        width: (parent.width - 60 - 8) / 3
                        compact: true
                        label: "PAPIRUS"
                        active: settings && settings.iconStyle === "papirus"
                        settings: settingsPanel.settings
                        onClicked: { settings.iconStyle = "papirus"; settings.save() }
                    }
                    UiButton {
                        width: (parent.width - 60 - 8) / 3
                        compact: true
                        label: "EMOJI"
                        active: settings && settings.iconStyle === "emoji"
                        settings: settingsPanel.settings
                        onClicked: { settings.iconStyle = "emoji"; settings.save() }
                    }
                }
            }

            SliderRow {
                width: parent.width
                label: "Bar opacity"
                value: settings ? settings.barOpacity * 100 : 52
                minimum: 40
                maximum: 100
                step: 1
                suffix: "%"
                settings: settingsPanel.settings
                onChanged: newValue => { settings.barOpacity = newValue / 100; settings.save() }
            }

            SliderRow {
                width: parent.width
                label: "Panel opacity"
                value: settings ? settings.panelOpacity * 100 : 97
                minimum: 35
                maximum: 100
                step: 1
                suffix: "%"
                settings: settingsPanel.settings
                onChanged: newValue => { settings.panelOpacity = newValue / 100; settings.save() }
            }

            SliderRow {
                width: parent.width
                label: "Backdrop dim"
                value: settings ? settings.scrimOpacity * 100 : 60
                minimum: 10
                maximum: 90
                step: 1
                suffix: "%"
                settings: settingsPanel.settings
                onChanged: newValue => { settings.scrimOpacity = newValue / 100; settings.save() }
            }

            TextFieldRow {
                width: parent.width
                label: "Font family"
                value: settings ? settings.fontFamily : "JetBrains Mono"
                hint: "JetBrains Mono"
                fieldWidth: 230
                settings: settingsPanel.settings
                onSubmitted: newValue => settings.set("fontFamily", newValue)
            }

            SliderRow {
                width: parent.width
                label: "Font scale"
                value: settings ? settings.fontScale : 1
                minimum: 0.8
                maximum: 1.5
                step: 0.05
                integer: false
                settings: settingsPanel.settings
                onChanged: newValue => { settings.fontScale = newValue; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Panel padding"
                value: settings ? settings.panelPadding : 14
                minimum: 6
                maximum: 28
                step: 2
                settings: settingsPanel.settings
                onChanged: newValue => { settings.panelPadding = newValue; settings.save() }
            }

            // ------------------------------------------------------- BAR & TOOLTIPS
            SectionHeader {
                width: parent.width
                label: "BAR & TOOLTIPS"
                settings: settingsPanel.settings
            }

            StepperRow {
                width: parent.width
                label: "Bar height"
                value: settings ? settings.barHeight : 34
                minimum: 24
                maximum: 56
                step: 2
                settings: settingsPanel.settings
                onChanged: newValue => { settings.barHeight = newValue; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Corner radius"
                value: settings ? settings.cornerRadius : 12
                minimum: 0
                maximum: 24
                step: 2
                settings: settingsPanel.settings
                onChanged: newValue => { settings.cornerRadius = newValue; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Bar margin"
                value: settings ? settings.barMargin : 8
                minimum: 0
                maximum: 24
                step: 2
                settings: settingsPanel.settings
                onChanged: newValue => { settings.barMargin = newValue; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Bar → window gap"
                value: settings ? settings.barGap : 8
                minimum: 0
                maximum: 32
                step: 2
                settings: settingsPanel.settings
                onChanged: newValue => { settings.barGap = newValue; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Widget spacing"
                value: settings ? settings.barSpacing : 10
                minimum: 4
                maximum: 24
                step: 2
                settings: settingsPanel.settings
                onChanged: newValue => { settings.barSpacing = newValue; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Workspace button width"
                value: settings ? settings.workspaceWidth : 30
                minimum: 12
                maximum: 60
                step: 2
                settings: settingsPanel.settings
                onChanged: newValue => { settings.workspaceWidth = newValue; settings.save() }
            }

            Rectangle {
                width: parent.width
                height: 42
                radius: settings ? Math.max(6, settings.cornerRadius - 4) : 8
                color: settings ? settings.bg : "#0a1424"
                border.width: 1
                border.color: settings ? settings.border : "#22558f"

                Row {
                    anchors {
                        fill: parent
                        margins: 8
                    }
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        text: "BAR SIDE"
                        color: settings ? settings.text : "#efe5c6"
                        font.family: settings ? settings.fontFamily : "JetBrains Mono"
                        font.pixelSize: Math.max(7, Math.round(11 * (settings ? settings.fontScale : 1)))
                    }

                    UiButton {
                        width: (parent.width - 60 - 4) / 2
                        compact: true
                        label: "TOP"
                        active: settings && settings.barPosition === "top"
                        settings: settingsPanel.settings
                        onClicked: { settings.barPosition = "top"; settings.save() }
                    }
                    UiButton {
                        width: (parent.width - 60 - 4) / 2
                        compact: true
                        label: "BOTTOM"
                        active: settings && settings.barPosition === "bottom"
                        settings: settingsPanel.settings
                        onClicked: { settings.barPosition = "bottom"; settings.save() }
                    }
                }
            }

            ToggleRow {
                width: parent.width
                label: "Hide the bar"
                checked: settings ? settings.barHidden : false
                settings: settingsPanel.settings
                onToggled: { settings.barHidden = !settings.barHidden; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show logo"
                checked: settings ? settings.showLogo : true
                settings: settingsPanel.settings
                onToggled: { settings.showLogo = !settings.showLogo; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show audio"
                checked: settings ? settings.showAudio : true
                settings: settingsPanel.settings
                onToggled: { settings.showAudio = !settings.showAudio; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show notifications"
                checked: settings ? settings.showNotifications : true
                settings: settingsPanel.settings
                onToggled: { settings.showNotifications = !settings.showNotifications; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show settings gear"
                checked: settings ? settings.showGear : true
                settings: settingsPanel.settings
                onToggled: { settings.showGear = !settings.showGear; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Click bar widgets to open popups"
                checked: settings ? settings.popupsEnabled : true
                settings: settingsPanel.settings
                onToggled: { settings.popupsEnabled = !settings.popupsEnabled; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Warning colours (temp / memory)"
                checked: settings ? settings.warningColors : true
                settings: settingsPanel.settings
                onToggled: { settings.warningColors = !settings.warningColors; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show tooltips"
                checked: settings ? settings.showTooltips : true
                settings: settingsPanel.settings
                onToggled: { settings.showTooltips = !settings.showTooltips; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Tooltip delay (ms)"
                value: settings ? settings.tooltipDelay : 0
                minimum: 0
                maximum: 1000
                step: 50
                settings: settingsPanel.settings
                onChanged: newValue => { settings.tooltipDelay = newValue; settings.save() }
            }

            // --------------------------------------------------------------- CLOCK
            SectionHeader {
                width: parent.width
                label: "CLOCK"
                settings: settingsPanel.settings
            }

            ToggleRow {
                width: parent.width
                label: "Show clock"
                checked: settings ? settings.showClock : true
                settings: settingsPanel.settings
                onToggled: { settings.showClock = !settings.showClock; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show date"
                checked: settings ? settings.clockShowDate : true
                settings: settingsPanel.settings
                onToggled: { settings.clockShowDate = !settings.clockShowDate; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "24-hour clock"
                checked: settings ? settings.clock24h : true
                settings: settingsPanel.settings
                onToggled: { settings.clock24h = !settings.clock24h; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show seconds"
                checked: settings ? settings.clockSeconds : false
                settings: settingsPanel.settings
                onToggled: { settings.clockSeconds = !settings.clockSeconds; settings.save() }
            }

            DropdownRow {
                width: parent.width
                label: "Clock format"
                value: settings ? settings.clockFormat : ""
                fieldWidth: 260
                settings: settingsPanel.settings
                options: [
                    { label: "Default (use toggles)", value: "" },
                    { label: "Mon Dec 7 12:35am", value: "ddd MMM d h:mmap" },
                    { label: "Mon 7 Dec 12:35 am", value: "ddd d MMM h:mm ap" },
                    { label: "12:35am", value: "h:mmap" },
                    { label: "12:35 am", value: "h:mm ap" },
                    { label: "Mon Dec 7 00:35", value: "ddd MMM d HH:mm" },
                    { label: "00:35", value: "HH:mm" },
                    { label: "00:35:00", value: "HH:mm:ss" },
                    { label: "Dec 7 12:35am", value: "MMM d h:mmap" },
                    { label: "Mon Dec 7", value: "ddd MMM d" },
                    { label: "2026-12-07 00:35", value: "yyyy-MM-dd HH:mm" }
                ]
                onSelected: newValue => settings.set("clockFormat", newValue)
            }

            TextFieldRow {
                width: parent.width
                label: "Custom format"
                value: settings ? settings.clockFormat : ""
                hint: "Qt pattern, e.g. HH:mm · ddd d MMM (empty = use toggles)"
                fieldWidth: 260
                settings: settingsPanel.settings
                onSubmitted: newValue => settings.set("clockFormat", newValue)
            }

            // ----------------------------------------------------------- BEHAVIOUR
            SectionHeader {
                width: parent.width
                label: "BEHAVIOUR"
                settings: settingsPanel.settings
            }

            StepperRow {
                width: parent.width
                label: "Launcher columns"
                value: settings ? settings.launcherColumns : 4
                minimum: 2
                maximum: 6
                step: 1
                settings: settingsPanel.settings
                onChanged: newValue => { settings.launcherColumns = newValue; settings.save() }
            }

            SliderRow {
                width: parent.width
                label: "Notification timeout"
                value: settings ? settings.popupTimeout : 5000
                minimum: 1500
                maximum: 15000
                step: 500
                suffix: "ms"
                settings: settingsPanel.settings
                onChanged: newValue => { settings.popupTimeout = newValue; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show window title"
                checked: settings ? settings.showWindowTitle : true
                settings: settingsPanel.settings
                onToggled: { settings.showWindowTitle = !settings.showWindowTitle; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Show workspace numbers"
                checked: settings ? settings.showWorkspaceNumbers : true
                settings: settingsPanel.settings
                onToggled: { settings.showWorkspaceNumbers = !settings.showWorkspaceNumbers; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Do not disturb"
                checked: settings ? settings.dnd : false
                settings: settingsPanel.settings
                onToggled: { settings.dnd = !settings.dnd; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "UI animations"
                checked: settings ? settings.animate : false
                settings: settingsPanel.settings
                onToggled: { settings.animate = !settings.animate; settings.save() }
            }

            SliderRow {
                width: parent.width
                label: "Animation speed"
                value: settings ? settings.animationSpeed : 1
                minimum: 0.25
                maximum: 3
                step: 0.25
                integer: false
                settings: settingsPanel.settings
                onChanged: newValue => { settings.animationSpeed = newValue; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Volume step (%)"
                value: settings ? settings.volumeStep : 5
                minimum: 1
                maximum: 20
                step: 1
                settings: settingsPanel.settings
                onChanged: newValue => { settings.volumeStep = newValue; settings.save() }
            }

            // -------------------------------------------------------- INTEGRATIONS
            SectionHeader {
                width: parent.width
                label: "INTEGRATIONS"
                settings: settingsPanel.settings
            }

            ToggleRow {
                width: parent.width
                label: "Show weather"
                checked: settings ? settings.showWeather : true
                settings: settingsPanel.settings
                onToggled: { settings.showWeather = !settings.showWeather; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Weather in °F"
                checked: settings ? settings.weatherUnit === "F" : true
                settings: settingsPanel.settings
                onToggled: {
                    settings.weatherUnit = settings.weatherUnit === "F" ? "C" : "F"
                    settings.save()
                }
            }

            StepperRow {
                width: parent.width
                label: "Weather refresh (min)"
                value: settings ? settings.weatherRefresh : 15
                minimum: 1
                maximum: 60
                step: 1
                settings: settingsPanel.settings
                onChanged: newValue => { settings.weatherRefresh = newValue; settings.save() }
            }

            TextFieldRow {
                width: parent.width
                label: "Latitude"
                value: settings ? String(settings.weatherLat) : "42.03339"
                hint: "-90 to 90"
                fieldWidth: 160
                settings: settingsPanel.settings
                onSubmitted: newValue => settings.set("weatherLat", newValue)
            }

            TextFieldRow {
                width: parent.width
                label: "Longitude"
                value: settings ? String(settings.weatherLon) : "-82.91654"
                hint: "-180 to 180"
                fieldWidth: 160
                settings: settingsPanel.settings
                onSubmitted: newValue => settings.set("weatherLon", newValue)
            }

            ToggleRow {
                width: parent.width
                label: "Show system stats"
                checked: settings ? settings.showSysStats : true
                settings: settingsPanel.settings
                onToggled: { settings.showSysStats = !settings.showSysStats; settings.save() }
            }

            ToggleRow {
                width: parent.width
                label: "Wallpaper slideshow"
                checked: settings ? settings.wallpaperSlideshow : true
                settings: settingsPanel.settings
                onToggled: { settings.wallpaperSlideshow = !settings.wallpaperSlideshow; settings.save() }
            }

            StepperRow {
                width: parent.width
                label: "Slideshow interval (min)"
                value: settings ? settings.wallpaperSlideshowMinutes : 5
                minimum: 1
                maximum: 60
                step: 1
                settings: settingsPanel.settings
                onChanged: newValue => { settings.wallpaperSlideshowMinutes = newValue; settings.save() }
            }

            UiButton {
                width: parent.width
                label: "NEXT WALLPAPER"
                settings: settingsPanel.settings
                onClicked: shell.nextWallpaper()
            }

            // --------------------------------------------------------------- PANEL
            SectionHeader {
                width: parent.width
                label: "PANEL"
                settings: settingsPanel.settings
            }

            ToggleRow {
                width: parent.width
                label: "Live preview (see the bar change)"
                checked: shell ? shell.settingsPreview : false
                settings: settingsPanel.settings
                onToggled: shell.settingsPreview = !shell.settingsPreview
            }

            UiButton {
                width: parent.width
                label: "RESET TO DEFAULTS"
                settings: settingsPanel.settings
                onClicked: settings.reset()
            }

            Rectangle {
                width: parent.width
                implicitHeight: cliText.implicitHeight + 16
                radius: settings ? Math.max(6, settings.cornerRadius - 4) : 8
                color: settings ? settings.bg : "#0a1424"
                border.width: 1
                border.color: settings ? settings.border : "#22558f"

                Text {
                    id: cliText
                    anchors {
                        fill: parent
                        margins: 8
                    }
                    text: "CLI CONFIG\n" +
                          "qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsList\n" +
                          "qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet theme nord\n" +
                          "qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet barPosition bottom\n" +
                          "qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsReset"
                    color: settings ? settings.muted : "#9aa8c0"
                    font.family: settings ? settings.fontFamily : "JetBrains Mono"
                    font.pixelSize: Math.max(7, Math.round(10 * (settings ? settings.fontScale : 1)))
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
