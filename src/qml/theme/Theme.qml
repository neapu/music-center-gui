pragma Singleton
import QtQuick

QtObject {
    id: theme

    property real uiScale: 3.2
    property string themeId: "light-indigo"

    function dp(value) {
        return Math.round(value * uiScale)
    }

    readonly property bool isDark: themeId.startsWith("dark-")

    readonly property color bgBase: {
        if (themeId === "light-rose") return "#fdf4f6"
        if (themeId === "light-emerald") return "#f2faf7"
        if (themeId === "dark-indigo") return "#0b101d"
        return "#f4f6fb"
    }

    readonly property color veilColor: {
        if (themeId === "light-rose") return Qt.rgba(253/255, 245/255, 247/255, 0.72)
        if (themeId === "light-emerald") return Qt.rgba(243/255, 250/255, 247/255, 0.72)
        if (themeId === "dark-indigo") return Qt.rgba(10/255, 14/255, 24/255, 0.68)
        return Qt.rgba(246/255, 248/255, 253/255, 0.72)
    }

    readonly property color ambientA: {
        if (themeId === "light-rose") return Qt.rgba(251/255, 113/255, 133/255, 0.26)
        if (themeId === "light-emerald") return Qt.rgba(52/255, 211/255, 153/255, 0.26)
        if (themeId === "dark-indigo") return Qt.rgba(99/255, 102/255, 241/255, 0.28)
        return Qt.rgba(129/255, 140/255, 248/255, 0.28)
    }

    readonly property color ambientB: {
        if (themeId === "light-rose") return Qt.rgba(251/255, 191/255, 36/255, 0.18)
        if (themeId === "light-emerald") return Qt.rgba(56/255, 189/255, 248/255, 0.18)
        if (themeId === "dark-indigo") return Qt.rgba(168/255, 85/255, 247/255, 0.20)
        return Qt.rgba(244/255, 114/255, 182/255, 0.18)
    }

    readonly property color ambientC: {
        if (themeId === "light-rose") return Qt.rgba(244/255, 114/255, 182/255, 0.20)
        if (themeId === "light-emerald") return Qt.rgba(163/255, 230/255, 53/255, 0.18)
        if (themeId === "dark-indigo") return Qt.rgba(14/255, 165/255, 233/255, 0.18)
        return Qt.rgba(56/255, 189/255, 248/255, 0.20)
    }

    readonly property color glassBg: isDark ? Qt.rgba(18/255, 24/255, 38/255, 0.78) : Qt.rgba(1, 1, 1, 0.78)
    readonly property color glassBgStrong: isDark ? Qt.rgba(22/255, 29/255, 46/255, 0.94) : Qt.rgba(1, 1, 1, 0.92)
    readonly property color glassBgSubtle: isDark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.56)
    readonly property color glassBorder: isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.88)
    readonly property color borderSubtle: isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(15/255, 23/255, 42/255, 0.09)
    readonly property color overlayScrim: isDark ? Qt.rgba(0, 0, 0, 0.58) : Qt.rgba(15/255, 23/255, 42/255, 0.30)

    readonly property color textPrimary: isDark ? "#f8fafc" : "#111827"
    readonly property color textSecondary: isDark ? "#cbd5e1" : "#374151"
    readonly property color textMuted: isDark ? "#94a3b8" : "#64748b"
    readonly property color lyricIdle: isDark ? Qt.rgba(241/255, 245/255, 249/255, 0.62) : Qt.rgba(17/255, 24/255, 39/255, 0.56)

    readonly property color accent: {
        if (themeId === "light-rose") return "#e11d48"
        if (themeId === "light-emerald") return "#059669"
        if (themeId === "dark-indigo") return "#818cf8"
        return "#4f46e5"
    }

    readonly property color accentContrast: isDark ? "#0b101d" : "#ffffff"

    readonly property color accentSoft: {
        if (themeId === "light-rose") return Qt.rgba(225/255, 29/255, 72/255, 0.12)
        if (themeId === "light-emerald") return Qt.rgba(5/255, 150/255, 105/255, 0.12)
        if (themeId === "dark-indigo") return Qt.rgba(129/255, 140/255, 248/255, 0.20)
        return Qt.rgba(79/255, 70/255, 229/255, 0.12)
    }

    readonly property color accentSoftStrong: {
        if (themeId === "light-rose") return Qt.rgba(225/255, 29/255, 72/255, 0.20)
        if (themeId === "light-emerald") return Qt.rgba(5/255, 150/255, 105/255, 0.20)
        if (themeId === "dark-indigo") return Qt.rgba(129/255, 140/255, 248/255, 0.30)
        return Qt.rgba(79/255, 70/255, 229/255, 0.20)
    }

    readonly property color success: isDark ? "#34d399" : "#059669"
    readonly property color danger: isDark ? "#f87171" : "#dc2626"
    readonly property color dangerSoft: isDark ? Qt.rgba(248/255, 113/255, 113/255, 0.18) : Qt.rgba(220/255, 38/255, 38/255, 0.12)
    readonly property color warning: isDark ? "#fbbf24" : "#d97706"

    readonly property color sliderTrack: isDark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(15/255, 23/255, 42/255, 0.14)
    readonly property color sliderThumbBorder: isDark ? "#1e293b" : "#ffffff"

    function formatTime(seconds) {
        if (!isFinite(seconds) || seconds < 0) return "0:00"
        const total = Math.floor(seconds)
        const m = Math.floor(total / 60)
        const s = total % 60
        return m + ":" + (s < 10 ? "0" + s : s)
    }

    function formatSubtitle(artist, album) {
        const a = (artist || "").trim()
        const b = (album || "").trim()
        if (a && b) return a + " · " + b
        if (a) return a
        if (b) return b
        return "未知艺术家"
    }

    function formatQuality(ext, bitrate) {
        const parts = []
        if (ext && ext.length > 0) parts.push(ext.toUpperCase())
        if (bitrate && bitrate > 0) parts.push(Math.round(bitrate) + " kbps")
        return parts.join(" · ")
    }

    function playModeLabel(mode) {
        switch (mode) {
        case "sequence": return "顺序播放"
        case "list_loop": return "列表循环"
        case "single_loop": return "单曲循环"
        case "shuffle": return "随机播放"
        case "single_once": return "单曲停"
        default: return "顺序播放"
        }
    }

    function playModeIcon(mode) {
        switch (mode) {
        case "list_loop": return "repeat"
        case "single_loop": return "repeat-1"
        case "shuffle": return "shuffle"
        case "single_once": return "stop-circle"
        default: return "arrow-right"
        }
    }

    function formatBytes(bytes) {
        if (!isFinite(bytes) || bytes <= 0) return "0 B"
        const units = ["B", "KB", "MB", "GB", "TB"]
        let val = bytes
        let idx = 0
        while (val >= 1024 && idx < units.length - 1) {
            val /= 1024
            idx++
        }
        return (val >= 100 ? Math.round(val) : val.toFixed(1)) + " " + units[idx]
    }

    function formatUptime(sec) {
        if (!isFinite(sec) || sec <= 0) return "0 分钟"
        const total = Math.floor(sec)
        const d = Math.floor(total / 86400)
        const h = Math.floor((total % 86400) / 3600)
        const m = Math.floor((total % 3600) / 60)
        if (d > 0) return d + " 天 " + h + " 小时"
        if (h > 0) return h + " 小时 " + m + " 分"
        return Math.max(1, m) + " 分钟"
    }
}
