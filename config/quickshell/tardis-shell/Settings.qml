import QtQuick
import Quickshell
import Quickshell.Io
import "Palette.js" as Palettes

QtObject {
    id: store

    property bool loading: true

    // --- core -------------------------------------------------------------
    property string accent: "blue"
    property int barHeight: 34
    property int cornerRadius: 12
    property real barOpacity: 0.88
    property int launcherColumns: 4
    property int popupTimeout: 5000
    property bool clock24h: true
    property bool clockSeconds: false
    property bool clockShowDate: true
    property string clockFormat: ""
    property bool showWindowTitle: true
    property bool showWorkspaceNumbers: true
    property bool dnd: false
    property bool animate: false
    property bool showSysStats: true
    property bool showWeather: true
    property real weatherLat: 42.3314
    property real weatherLon: -83.0458
    property string weatherUnit: "F"
    property int weatherRefresh: 15
    property bool wallpaperSlideshow: true
    property int wallpaperSlideshowMinutes: 5

    // --- palette ----------------------------------------------------------
    property string accentCustom: ""
    property string theme: "tardis"
    property string iconStyle: "papirus"
    property real panelOpacity: 0.97
    property real scrimOpacity: 0.6

    // --- typography and density -------------------------------------------
    property string fontFamily: "JetBrains Mono"
    property real fontScale: 1
    property int panelPadding: 14
    property int barMargin: 8
    property int barSpacing: 10
    property int workspaceWidth: 30

    // --- bar and tooltips -------------------------------------------------
    property string barPosition: "top"
    property int barGap: 8
    property bool barHidden: false
    property bool popupsEnabled: true
    property bool warningColors: true
    property bool showLogo: true
    property bool showAudio: true
    property bool showNotifications: true
    property bool showClock: true
    property bool showGear: true
    property bool showTooltips: true
    property int tooltipDelay: 0
    property real animationSpeed: 1
    property int volumeStep: 5

    // --- palette ----------------------------------------------------------
    // Colors are generated from ~/Code/tardis/theme/palettes/*.json by
    // `tardis theme set <name>`. Do not hard-code palette values here.
    readonly property var tardisPalette: Palettes.tardis
    readonly property var midnightPalette: Palettes.midnight
    readonly property var emberPalette: Palettes.ember
    readonly property var nordPalette: Palettes.nord

    readonly property var palette: {
        if (theme === "midnight") return midnightPalette
        if (theme === "ember") return emberPalette
        if (theme === "nord") return nordPalette
        return tardisPalette
    }

    readonly property color blue: palette.accent
    readonly property color gold: palette.gold
    readonly property color green: palette.green
    readonly property color red: palette.red
    readonly property color cream: palette.cream

    function hexColor(value) {
        const raw = String(value === undefined || value === null ? "" : value).trim().replace(/^#/, "")
        if (/^[0-9a-f]{6}$/i.test(raw)) {
            return Qt.rgba(
                parseInt(raw.slice(0, 2), 16) / 255,
                parseInt(raw.slice(2, 4), 16) / 255,
                parseInt(raw.slice(4, 6), 16) / 255,
                1
            )
        }
        if (/^[0-9a-f]{8}$/i.test(raw)) {
            return Qt.rgba(
                parseInt(raw.slice(0, 2), 16) / 255,
                parseInt(raw.slice(2, 4), 16) / 255,
                parseInt(raw.slice(4, 6), 16) / 255,
                parseInt(raw.slice(6, 8), 16) / 255
            )
        }
        return null
    }

    readonly property color accentColor: {
        const custom = hexColor(accentCustom)
        if (custom !== null) return custom
        if (accent === "gold") return gold
        if (accent === "green") return green
        if (accent === "red") return red
        return blue
    }

    readonly property color bg: palette.bg
    readonly property color panel: palette.panel
    readonly property color panelSoft: palette.panelSoft
    readonly property color border: palette.border
    readonly property color text: palette.text
    readonly property color muted: palette.muted

    // Faster animations use a smaller duration.
    readonly property int fastDuration: Math.max(0, Math.round(120 / Math.max(0.25, animationSpeed)))

    // --- persistence ------------------------------------------------------
    property FileView fileView: FileView {
        id: settingsFile
        path: Quickshell.shellPath("settings.json")
        atomicWrites: true

        onLoaded: {
            try {
                const o = JSON.parse(settingsFile.text())
                if (o.accent !== undefined) store.accent = o.accent
                if (o.barHeight !== undefined) store.barHeight = o.barHeight
                if (o.cornerRadius !== undefined) store.cornerRadius = o.cornerRadius
                if (o.barOpacity !== undefined) store.barOpacity = o.barOpacity
                if (o.launcherColumns !== undefined) store.launcherColumns = o.launcherColumns
                if (o.popupTimeout !== undefined) store.popupTimeout = o.popupTimeout
                if (o.clock24h !== undefined) store.clock24h = o.clock24h
                if (o.clockSeconds !== undefined) store.clockSeconds = o.clockSeconds
                if (o.clockShowDate !== undefined) store.clockShowDate = o.clockShowDate
                if (o.clockFormat !== undefined) store.clockFormat = o.clockFormat
                if (o.showWindowTitle !== undefined) store.showWindowTitle = o.showWindowTitle
                if (o.showWorkspaceNumbers !== undefined) store.showWorkspaceNumbers = o.showWorkspaceNumbers
                if (o.dnd !== undefined) store.dnd = o.dnd
                if (o.animate !== undefined) store.animate = o.animate
                if (o.showSysStats !== undefined) store.showSysStats = o.showSysStats
                if (o.showWeather !== undefined) store.showWeather = o.showWeather
                if (o.weatherLat !== undefined) store.weatherLat = o.weatherLat
                if (o.weatherLon !== undefined) store.weatherLon = o.weatherLon
                if (o.weatherUnit !== undefined) store.weatherUnit = o.weatherUnit
                if (o.weatherRefresh !== undefined) store.weatherRefresh = o.weatherRefresh
                if (o.wallpaperSlideshow !== undefined) store.wallpaperSlideshow = o.wallpaperSlideshow
                if (o.wallpaperSlideshowMinutes !== undefined) store.wallpaperSlideshowMinutes = o.wallpaperSlideshowMinutes
                if (o.accentCustom !== undefined) store.accentCustom = o.accentCustom
                if (o.theme !== undefined) store.theme = o.theme
                if (o.iconStyle !== undefined) store.iconStyle = o.iconStyle
                if (o.panelOpacity !== undefined) store.panelOpacity = o.panelOpacity
                if (o.scrimOpacity !== undefined) store.scrimOpacity = o.scrimOpacity
                if (o.fontFamily !== undefined) store.fontFamily = o.fontFamily
                if (o.fontScale !== undefined) store.fontScale = o.fontScale
                if (o.panelPadding !== undefined) store.panelPadding = o.panelPadding
                if (o.barMargin !== undefined) store.barMargin = o.barMargin
                if (o.barSpacing !== undefined) store.barSpacing = o.barSpacing
                if (o.workspaceWidth !== undefined) store.workspaceWidth = o.workspaceWidth
                if (o.barPosition !== undefined) store.barPosition = o.barPosition
                if (o.barGap !== undefined) store.barGap = o.barGap
                if (o.barHidden !== undefined) store.barHidden = o.barHidden
                if (o.popupsEnabled !== undefined) store.popupsEnabled = o.popupsEnabled
                if (o.warningColors !== undefined) store.warningColors = o.warningColors
                if (o.showLogo !== undefined) store.showLogo = o.showLogo
                if (o.showAudio !== undefined) store.showAudio = o.showAudio
                if (o.showNotifications !== undefined) store.showNotifications = o.showNotifications
                if (o.showClock !== undefined) store.showClock = o.showClock
                if (o.showGear !== undefined) store.showGear = o.showGear
                if (o.showTooltips !== undefined) store.showTooltips = o.showTooltips
                if (o.tooltipDelay !== undefined) store.tooltipDelay = o.tooltipDelay
                if (o.animationSpeed !== undefined) store.animationSpeed = o.animationSpeed
                if (o.volumeStep !== undefined) store.volumeStep = o.volumeStep
            } catch (e) {
                // keep defaults on malformed json
            }
            store.loading = false
        }

        onLoadFailed: store.loading = false
    }

    function snapshot() {
        return {
            accent: accent,
            barHeight: barHeight,
            cornerRadius: cornerRadius,
            barOpacity: barOpacity,
            launcherColumns: launcherColumns,
            popupTimeout: popupTimeout,
            clock24h: clock24h,
            clockSeconds: clockSeconds,
            clockShowDate: clockShowDate,
            clockFormat: clockFormat,
            showWindowTitle: showWindowTitle,
            showWorkspaceNumbers: showWorkspaceNumbers,
            dnd: dnd,
            animate: animate,
            showSysStats: showSysStats,
            showWeather: showWeather,
            weatherLat: weatherLat,
            weatherLon: weatherLon,
            weatherUnit: weatherUnit,
            weatherRefresh: weatherRefresh,
            wallpaperSlideshow: wallpaperSlideshow,
            wallpaperSlideshowMinutes: wallpaperSlideshowMinutes,
            accentCustom: accentCustom,
            theme: theme,
            iconStyle: iconStyle,
            panelOpacity: panelOpacity,
            scrimOpacity: scrimOpacity,
            fontFamily: fontFamily,
            fontScale: fontScale,
            panelPadding: panelPadding,
            barMargin: barMargin,
            barSpacing: barSpacing,
            workspaceWidth: workspaceWidth,
            barPosition: barPosition,
            barGap: barGap,
            barHidden: barHidden,
            popupsEnabled: popupsEnabled,
            warningColors: warningColors,
            showLogo: showLogo,
            showAudio: showAudio,
            showNotifications: showNotifications,
            showClock: showClock,
            showGear: showGear,
            showTooltips: showTooltips,
            tooltipDelay: tooltipDelay,
            animationSpeed: animationSpeed,
            volumeStep: volumeStep
        }
    }

    function save() {
        if (loading) return
        settingsFile.setText(JSON.stringify(snapshot(), null, 2))
    }

    function get(key) {
        const o = snapshot()
        return o[key] !== undefined ? String(o[key]) : ""
    }

    function list() {
        return JSON.stringify(snapshot())
    }

    // Switch the QML palette and sync the external half (Hyprland + kitty).
    // Detached so a slow disk or hyprctl reload never blocks the shell.
    function applyTheme(name) {
        if (["tardis", "midnight", "ember", "nord"].indexOf(name) < 0) return
        theme = name
        save()
        syncTheme()
    }

    // Regenerate Hyprland + kitty for the current palette, out of process.
    function syncTheme() {
        Quickshell.execDetached({ command: ["/home/doctor/bin/tardis", "theme", "generate", theme] })
    }

    function set(key, value) {
        const str = String(value)
        let n
        switch (key) {
        case "accent":
            if (["blue", "gold", "green", "red"].indexOf(str) >= 0) accent = str
            break
        case "barHeight":
            barHeight = Math.max(24, Math.min(56, parseInt(str, 10) || barHeight))
            break
        case "cornerRadius":
            cornerRadius = Math.max(0, Math.min(24, parseInt(str, 10) || 0))
            break
        case "barOpacity":
            n = parseFloat(str)
            if (!isNaN(n)) barOpacity = Math.max(0.4, Math.min(1, n))
            break
        case "launcherColumns":
            launcherColumns = Math.max(2, Math.min(6, parseInt(str, 10) || launcherColumns))
            break
        case "popupTimeout":
            popupTimeout = Math.max(1500, Math.min(15000, parseInt(str, 10) || popupTimeout))
            break
        case "clock24h":
            clock24h = str === "true" || str === "1"
            break
        case "clockSeconds":
            clockSeconds = str === "true" || str === "1"
            break
        case "clockShowDate":
            clockShowDate = str === "true" || str === "1"
            break
        case "clockFormat":
            clockFormat = str.slice(0, 64)
            break
        case "showWindowTitle":
            showWindowTitle = str === "true" || str === "1"
            break
        case "showWorkspaceNumbers":
            showWorkspaceNumbers = str === "true" || str === "1"
            break
        case "dnd":
            dnd = str === "true" || str === "1"
            break
        case "animate":
            animate = str === "true" || str === "1"
            break
        case "showSysStats":
            showSysStats = str === "true" || str === "1"
            break
        case "showWeather":
            showWeather = str === "true" || str === "1"
            break
        case "weatherLat":
            n = parseFloat(str)
            if (!isNaN(n)) weatherLat = Math.max(-90, Math.min(90, n))
            break
        case "weatherLon":
            n = parseFloat(str)
            if (!isNaN(n)) weatherLon = Math.max(-180, Math.min(180, n))
            break
        case "weatherUnit":
            if (str === "F" || str === "C") weatherUnit = str
            break
        case "weatherRefresh":
            weatherRefresh = Math.max(1, Math.min(60, parseInt(str, 10) || weatherRefresh))
            break
        case "wallpaperSlideshow":
            wallpaperSlideshow = str === "true" || str === "1"
            break
        case "wallpaperSlideshowMinutes":
            wallpaperSlideshowMinutes = Math.max(1, Math.min(60, parseInt(str, 10) || wallpaperSlideshowMinutes))
            break
        case "accentCustom":
            if (/^#?[0-9a-f]{6}([0-9a-f]{2})?$/i.test(str.trim())) accentCustom = str.trim()
            else if (str.trim() === "") accentCustom = ""
            break
        case "theme":
            applyTheme(str)
            break
        case "iconStyle":
            if (["glyph", "papirus", "emoji"].indexOf(str) >= 0) iconStyle = str
            break
        case "panelOpacity":
            n = parseFloat(str)
            if (!isNaN(n)) panelOpacity = Math.max(0.35, Math.min(1, n))
            break
        case "scrimOpacity":
            n = parseFloat(str)
            if (!isNaN(n)) scrimOpacity = Math.max(0.1, Math.min(0.9, n))
            break
        case "fontFamily":
            if (str.trim().length > 0 && str.length <= 64) fontFamily = str
            break
        case "fontScale":
            n = parseFloat(str)
            if (!isNaN(n)) fontScale = Math.max(0.8, Math.min(1.5, n))
            break
        case "panelPadding":
            panelPadding = Math.max(6, Math.min(28, parseInt(str, 10) || panelPadding))
            break
        case "barMargin":
            barMargin = Math.max(0, Math.min(24, parseInt(str, 10) || 0))
            break
        case "barSpacing":
            barSpacing = Math.max(4, Math.min(24, parseInt(str, 10) || barSpacing))
            break
        case "workspaceWidth":
            workspaceWidth = Math.max(12, Math.min(60, parseInt(str, 10) || workspaceWidth))
            break
        case "barPosition":
            if (str === "top" || str === "bottom") barPosition = str
            break
        case "barGap":
            barGap = Math.max(0, Math.min(32, parseInt(str, 10) || 0))
            break
        case "barHidden":
            barHidden = str === "true" || str === "1"
            break
        case "popupsEnabled":
            popupsEnabled = str === "true" || str === "1"
            break
        case "warningColors":
            warningColors = str === "true" || str === "1"
            break
        case "showLogo":
            showLogo = str === "true" || str === "1"
            break
        case "showAudio":
            showAudio = str === "true" || str === "1"
            break
        case "showNotifications":
            showNotifications = str === "true" || str === "1"
            break
        case "showClock":
            showClock = str === "true" || str === "1"
            break
        case "showGear":
            showGear = str === "true" || str === "1"
            break
        case "showTooltips":
            showTooltips = str === "true" || str === "1"
            break
        case "tooltipDelay":
            tooltipDelay = Math.max(0, Math.min(1000, parseInt(str, 10) || 0))
            break
        case "animationSpeed":
            n = parseFloat(str)
            if (!isNaN(n)) animationSpeed = Math.max(0.25, Math.min(3, n))
            break
        case "volumeStep":
            volumeStep = Math.max(1, Math.min(20, parseInt(str, 10) || volumeStep))
            break
        default:
            return "UNKNOWN_KEY"
        }
        save()
        return get(key)
    }

    function reset() {
        accent = "blue"
        barHeight = 34
        cornerRadius = 12
        barOpacity = 0.88
        launcherColumns = 4
        popupTimeout = 5000
        clock24h = true
        clockSeconds = false
        clockShowDate = true
        clockFormat = ""
        showWindowTitle = true
        showWorkspaceNumbers = true
        dnd = false
        animate = false
        showSysStats = true
        showWeather = true
        weatherLat = 42.3314
        weatherLon = -83.0458
        weatherUnit = "F"
        weatherRefresh = 15
        wallpaperSlideshow = true
        wallpaperSlideshowMinutes = 5
        accentCustom = ""
        theme = "tardis"
        iconStyle = "papirus"
        panelOpacity = 0.97
        scrimOpacity = 0.6
        fontFamily = "JetBrains Mono"
        fontScale = 1
        panelPadding = 14
        barMargin = 8
        barSpacing = 10
        workspaceWidth = 30
        barPosition = "top"
        barGap = 8
        barHidden = false
        popupsEnabled = true
        warningColors = true
        showLogo = true
        showAudio = true
        showNotifications = true
        showClock = true
        showGear = true
        showTooltips = true
        tooltipDelay = 0
        animationSpeed = 1
        volumeStep = 5
        save()
        syncTheme()
    }

    function cycleAccent() {
        const order = ["blue", "gold", "green", "red"]
        const i = order.indexOf(accent)
        accent = order[(i + 1) % order.length]
        save()
    }
}
