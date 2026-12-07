import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    property var shell

    property IpcHandler handler: IpcHandler {
        target: "tardis"

        function toggleLauncher(): void { shell.toggleLauncher() }
        function togglePower(): void { shell.togglePower() }
        function toggleNotifications(): void { shell.toggleNotifications() }
        function toggleQuick(): void { shell.toggleQuick() }
        function toggleClipboard(): void { shell.toggleClipboard() }
        function toggleChat(): void { shell.toggleChat() }
        function toggleSettings(): void { shell.toggleSettings() }
        function toggleHelp(): void { shell.toggleHelp() }
        function toggleWeather(): void { shell.toggleWeather() }
        function toggleCalendar(): void { shell.toggleCalendar() }
        function toggleSystem(): void { shell.toggleSystem() }
        function toggleWallpaperGallery(): void { shell.toggleGallery() }
        function overviewCycle(): void { shell.overviewCycle(1) }
        function overviewCycleBack(): void { shell.overviewCycle(-1) }
        function closeOverlays(): void { shell.closeOverlays() }
        function reloadShell(): void { Quickshell.reload(false) }

        function settingsList(): string { return shell.settings.list() }
        function settingsGet(key: string): string { return shell.settings.get(key) }
        function settingsSet(key: string, value: string): string { return shell.settings.set(key, value) }
        function settingsReset(): void { shell.settings.reset() }
        function previewSettings(enabled: bool): void { shell.settingsPreview = enabled }
        function statsInfo(): string { return shell.stats.sysText + " | " + shell.stats.weatherText }
        function statsRefresh(): void { shell.stats.refreshAll() }
        function wallpaperNext(): void { shell.nextWallpaper() }
        function wallpaperInfo(): string {
            return (shell.settings.wallpaperSlideshow ? "on" : "off") +
                   " / " + shell.settings.wallpaperSlideshowMinutes + " min"
        }
        function openEmail(service: string): string {
            shell.run(["/home/doctor/.local/bin/tardis-actions", "open-email", service || "all"])
            return "launched"
        }
        function openCalendar(): string {
            shell.run(["/home/doctor/.local/bin/tardis-actions", "open-calendar"])
            return "launched"
        }
        function pushBackups(message: string): string {
            shell.run(["/home/doctor/.local/bin/tardis-actions", "push-backups", message || ""])
            return "started"
        }
        function suggestMovie(mood: string): string {
            const extra = mood ? " with a " + mood + " feel" : ""
            shell.run(["kitty", "--class", "ai", "-e", "opencode", "--prompt",
                       "Suggest a good sci-fi movie to watch" + extra + ". Use your TARDIS tools and explain why it is worth watching."])
            return "launched"
        }
        function findOnYoutube(query: string): string {
            shell.run(["/home/doctor/.local/bin/tardis-actions", "find-on-youtube", query])
            return "launched"
        }
    }
}
