import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: stats

    property var settings

    property real loadAvg: 0
    property real load5: 0
    property real load15: 0
    property int uptime: 0
    property int cpuTemp: 0
    property int gpuTemp: 0
    property int memPct: 0
    property int memUsedKb: 0
    property int memTotalKb: 0
    property int memCacheKb: 0
    property int memAvailKb: 0
    property int swapUsedKb: 0
    property int swapTotalKb: 0
    property var sensors: []
    property var processes: []

    readonly property int barTemp: Math.max(cpuTemp, gpuTemp)

    readonly property string uptimeText: {
        const d = Math.floor(uptime / 86400)
        const h = Math.floor((uptime % 86400) / 3600)
        const m = Math.floor((uptime % 3600) / 60)
        if (d > 0) return d + "d " + h + "h " + m + "m"
        if (h > 0) return h + "h " + m + "m"
        return m + "m"
    }

    function gib(kb) {
        return (kb / 1048576).toFixed(1)
    }

    function sourceLabel(source) {
        if (source === "k10temp") return "CPU"
        if (source === "amdgpu") return "GPU"
        return source
    }

    property real weatherTemp: 0
    property int weatherHumidity: 0
    property int weatherCode: -1
    property bool weatherValid: false
    property real weatherFeels: 0
    property real weatherWind: 0
    property string weatherSunrise: ""
    property string weatherSunset: ""
    property var weatherHourly: []
    property var weatherDaily: []

    function iconFor(code) {
        switch (Number(code)) {
        case 0: return "☀"
        case 1:
        case 2: return "⛅"
        case 3: return "☁"
        case 45:
        case 48: return "≋"
        case 51:
        case 53:
        case 55:
        case 56:
        case 57:
        case 61:
        case 63:
        case 65:
        case 66:
        case 67:
        case 80:
        case 81:
        case 82: return "☂"
        case 71:
        case 73:
        case 75:
        case 77:
        case 85:
        case 86: return "❄"
        case 95:
        case 96:
        case 99: return "⚡"
        default: return "◌"
        }
    }

    readonly property string weatherIcon: iconFor(weatherCode)

    function iconNameFor(code) {
        switch (Number(code)) {
        case 0: return "weather-clear"
        case 1: return "weather-few-clouds"
        case 2: return "weather-clouds"
        case 3: return "weather-overcast"
        case 45:
        case 48: return "weather-fog"
        case 51:
        case 53:
        case 55: return "weather-showers-scattered"
        case 56:
        case 57: return "weather-freezing-rain"
        case 61:
        case 63:
        case 65: return "weather-showers"
        case 66:
        case 67: return "weather-hail"
        case 80: return "weather-showers-scattered-day"
        case 81:
        case 82: return "weather-showers-day"
        case 71:
        case 73: return "weather-snow-scattered"
        case 75: return "weather-snow"
        case 77: return "weather-snow-scattered"
        case 85: return "weather-snow-scattered-day"
        case 86: return "weather-snow-day"
        case 95: return "weather-storm-day"
        case 96:
        case 99: return "weather-storm"
        default: return "weather-none-available"
        }
    }

    readonly property string weatherIconName: iconNameFor(weatherCode)

    function emojiFor(code) {
        switch (Number(code)) {
        case 0: return "☀️"
        case 1:
        case 2: return "⛅"
        case 3: return "☁️"
        case 45:
        case 48: return "🌫️"
        case 51:
        case 53:
        case 55:
        case 56:
        case 57:
        case 61:
        case 63:
        case 65:
        case 66:
        case 67:
        case 80:
        case 81:
        case 82: return "🌧️"
        case 71:
        case 73:
        case 75:
        case 77:
        case 85:
        case 86: return "❄️"
        case 95:
        case 96:
        case 99: return "⚡"
        default: return "◌"
        }
    }

    readonly property string weatherEmoji: emojiFor(weatherCode)

    readonly property string weatherTempText: weatherValid
        ? Math.round(weatherTemp) + "°" + (settings ? settings.weatherUnit : "F")
        : "--"

    readonly property string weatherText: weatherValid
        ? weatherIcon + " " + Math.round(weatherTemp) + "°" + (settings ? settings.weatherUnit : "F")
        : "◌ --"

    function descFor(code) {
        switch (Number(code)) {
        case 0: return "Clear sky"
        case 1: return "Mainly clear"
        case 2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45:
        case 48: return "Fog"
        case 51:
        case 53:
        case 55: return "Drizzle"
        case 56:
        case 57: return "Freezing drizzle"
        case 61:
        case 63:
        case 65: return "Rain"
        case 66:
        case 67: return "Freezing rain"
        case 71:
        case 73:
        case 75:
        case 77: return "Snow"
        case 80:
        case 81:
        case 82: return "Rain showers"
        case 85:
        case 86: return "Snow showers"
        case 95: return "Thunderstorm"
        case 96:
        case 99: return "Thunderstorm with hail"
        default: return "Weather unavailable"
        }
    }

    readonly property string weatherDesc: descFor(weatherCode)

    readonly property string sysText:
        "LD " + loadAvg.toFixed(2) + "  " + barTemp + "°  MEM " + memPct + "%"

    property Timer sysTimer: Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: stats.refreshSys()
        Component.onCompleted: stats.refreshSys()
    }

    property Timer weatherTimer: Timer {
        interval: Math.max(1, stats.settings ? stats.settings.weatherRefresh : 15) * 60000
        repeat: true
        running: true
        onTriggered: stats.refreshWeather()
    }

    property Timer startupTimer: Timer {
        interval: 1200
        repeat: false
        running: true
        onTriggered: stats.refreshAll()
    }

    property Connections settingsConnections: Connections {
        target: stats.settings
        function onWeatherLatChanged() { stats.refreshWeather() }
        function onWeatherLonChanged() { stats.refreshWeather() }
        function onWeatherUnitChanged() { stats.refreshWeather() }
        function onWeatherRefreshChanged() { stats.refreshWeather() }
        function onShowWeatherChanged() {
            if (stats.settings.showWeather) stats.refreshWeather()
        }
    }

    property Process sysProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const o = JSON.parse(this.text)
                    stats.loadAvg = parseFloat(o.load) || 0
                    stats.load5 = parseFloat(o.load5) || 0
                    stats.load15 = parseFloat(o.load15) || 0
                    stats.uptime = parseInt(o.uptime, 10) || 0
                    stats.cpuTemp = parseInt(o.cpuTemp, 10) || 0
                    stats.gpuTemp = parseInt(o.gpuTemp, 10) || 0
                    stats.memPct = parseInt(o.mem, 10) || 0
                    stats.memUsedKb = parseInt(o.memUsed, 10) || 0
                    stats.memTotalKb = parseInt(o.memTotal, 10) || 0
                    stats.memCacheKb = parseInt(o.memCache, 10) || 0
                    stats.memAvailKb = parseInt(o.memAvail, 10) || 0
                    stats.swapUsedKb = parseInt(o.swapUsed, 10) || 0
                    stats.swapTotalKb = parseInt(o.swapTotal, 10) || 0
                    stats.sensors = o.sensors || []
                    stats.processes = o.procs || []
                } catch (e) {
                    // keep last known values on bad output
                }
            }
        }
    }

    property Process weatherProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const o = JSON.parse(this.text)
                    const current = o.current || {}
                    const temp = parseFloat(current.temperature_2m)
                    const humidity = parseInt(current.relative_humidity_2m, 10)
                    const code = parseInt(current.weather_code, 10)
                    const feels = parseFloat(current.apparent_temperature)
                    const wind = parseFloat(current.wind_speed_10m)
                    stats.weatherTemp = isNaN(temp) ? 0 : temp
                    stats.weatherHumidity = isNaN(humidity) ? 0 : humidity
                    stats.weatherCode = isNaN(code) ? -1 : code
                    stats.weatherFeels = isNaN(feels) ? 0 : feels
                    stats.weatherWind = isNaN(wind) ? 0 : wind

                    const hourly = o.hourly || {}
                    const hTime = hourly.time || []
                    const hTemp = hourly.temperature_2m || []
                    const hCode = hourly.weather_code || []
                    const hPrecip = hourly.precipitation_probability || []
                    const hours = []
                    for (let i = 0; i < hTime.length; i++) {
                        hours.push({
                            time: hTime[i],
                            temp: parseFloat(hTemp[i]),
                            code: parseInt(hCode[i], 10),
                            precip: parseInt(hPrecip[i], 10) || 0
                        })
                    }
                    stats.weatherHourly = hours

                    const daily = o.daily || {}
                    const dTime = daily.time || []
                    const dCode = daily.weather_code || []
                    const dMax = daily.temperature_2m_max || []
                    const dMin = daily.temperature_2m_min || []
                    const dPrecip = daily.precipitation_probability_max || []
                    const days = []
                    for (let i = 0; i < dTime.length; i++) {
                        days.push({
                            date: dTime[i],
                            code: parseInt(dCode[i], 10),
                            max: parseFloat(dMax[i]),
                            min: parseFloat(dMin[i]),
                            precip: parseInt(dPrecip[i], 10) || 0
                        })
                    }
                    stats.weatherDaily = days
                    stats.weatherSunrise = (daily.sunrise || [])[0] || ""
                    stats.weatherSunset = (daily.sunset || [])[0] || ""

                    stats.weatherValid = !isNaN(temp)
                } catch (e) {
                    stats.weatherValid = false
                }
            }
        }
    }

    function upcomingHours(count) {
        const now = Date.now() - 30 * 60000
        const out = []
        for (let i = 0; i < weatherHourly.length && out.length < count; i++) {
            const hour = weatherHourly[i]
            const t = new Date(hour.time).getTime()
            if (!isNaN(t) && t >= now) out.push(hour)
        }
        return out
    }

    function hourLabel(iso) {
        const d = new Date(iso)
        if (isNaN(d.getTime())) return "--"
        return Qt.formatTime(d, settings && !settings.clock24h ? "h ap" : "HH:mm")
    }

    function clockLabel(iso) {
        const d = new Date(iso)
        if (isNaN(d.getTime())) return "--:--"
        return Qt.formatTime(d, settings && !settings.clock24h ? "h:mm ap" : "HH:mm")
    }

    function dayLabel(iso) {
        const parts = String(iso).split("-")
        if (parts.length < 3) return String(iso)
        const d = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10))
        return Qt.formatDate(d, "ddd d MMM")
    }

    function refreshSys() {
        sysProcess.exec(["sh", Quickshell.shellPath("sysstats.sh")])
    }

    function refreshWeather() {
        if (!settings) return
        const unit = settings.weatherUnit === "C" ? "celsius" : "fahrenheit"
        weatherProcess.exec([
            "sh", Quickshell.shellPath("weather.sh"),
            String(settings.weatherLat), String(settings.weatherLon), unit
        ])
    }

    function refreshAll() {
        refreshSys()
        refreshWeather()
    }

    onSettingsChanged: refreshAll()
}
