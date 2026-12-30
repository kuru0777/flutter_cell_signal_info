package com.kuru0777.flutter_cell_signal_info

import android.annotation.SuppressLint
import android.content.Context
import android.net.wifi.ScanResult
import android.net.wifi.SupplicantState
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build

/** Reads the connected Wi-Fi network. It never starts a scan. */
internal class WifiReader(context: Context) {
    private val wifi =
        context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager

    /** Returns null when no network is connected. */
    fun read(): Map<String, Any?>? {
        val wifi = wifi ?: return null
        // Deprecated in favour of a NetworkCallback, but it still answers a single read and
        // needs no extra permission.
        @Suppress("DEPRECATION")
        val info = wifi.connectionInfo ?: return null
        if (info.supplicantState != SupplicantState.COMPLETED) return null

        val bssid = info.bssid?.takeIf { it != HIDDEN_BSSID }
        val scan = bssid?.let { scanResult(wifi, it) }
        val rssi = info.rssi.takeIf { it > NO_RSSI }
        return mapOf(
            "ssid" to info.ssid?.takeIf { it != UNKNOWN_SSID }?.removeSurrounding("\""),
            "bssid" to bssid,
            "rssi" to rssi,
            "level" to rssi?.let(::level),
            "frequencyMhz" to info.frequency.takeIf { it > 0 },
            "channelWidthMhz" to scan?.let { channelWidth(it.channelWidth) },
            "security" to security(info, scan),
            "standard" to standard(info),
            "txMbps" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                info.txLinkSpeedMbps.takeIf { it > 0 }
            } else {
                info.linkSpeed.takeIf { it > 0 }
            },
            "rxMbps" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                info.rxLinkSpeedMbps.takeIf { it > 0 }
            } else {
                null
            },
        )
    }

    @SuppressLint("MissingPermission") // Without location Android returns an empty list.
    private fun scanResult(wifi: WifiManager, bssid: String): ScanResult? = try {
        wifi.scanResults?.firstOrNull { it.BSSID.equals(bssid, ignoreCase = true) }
    } catch (_: SecurityException) {
        null
    }

    @Suppress("DEPRECATION") // The replacement needs Android 11.
    private fun level(rssi: Int): Int = WifiManager.calculateSignalLevel(rssi, 5)

    private fun standard(info: WifiInfo): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        return when (info.wifiStandard) {
            WIFI_STANDARD_11N -> 4
            WIFI_STANDARD_11AC -> 5
            WIFI_STANDARD_11AX -> 6
            WIFI_STANDARD_11BE -> 7
            else -> null
        }
    }

    private fun security(info: WifiInfo, scan: ScanResult?): String? {
        @Suppress("DEPRECATION") // The string is still there on every version.
        val scanned = scan?.let { securityOf(it.capabilities) }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return scanned
        return when (info.currentSecurityType) {
            WifiInfo.SECURITY_TYPE_OPEN -> "Open"
            WifiInfo.SECURITY_TYPE_OWE -> "Enhanced Open"
            WifiInfo.SECURITY_TYPE_WEP -> "WEP"
            WifiInfo.SECURITY_TYPE_SAE -> "WPA3"
            WifiInfo.SECURITY_TYPE_EAP -> "WPA2 Enterprise"
            WifiInfo.SECURITY_TYPE_EAP_WPA3_ENTERPRISE,
            WifiInfo.SECURITY_TYPE_EAP_WPA3_ENTERPRISE_192_BIT -> "WPA3 Enterprise"
            // Covers both WPA and WPA2, and also a WPA3 access point joined with WPA2.
            WifiInfo.SECURITY_TYPE_PSK -> if (scanned == "WPA") "WPA" else "WPA2"
            else -> scanned
        }
    }

    private companion object {
        /** Android's stand-ins when the app may not see the name or the address. */
        const val UNKNOWN_SSID = "<unknown ssid>"
        const val HIDDEN_BSSID = "02:00:00:00:00:00"
        const val NO_RSSI = -127

        // ScanResult.WIFI_STANDARD_..., which are newer than the oldest Android here.
        const val WIFI_STANDARD_11N = 4
        const val WIFI_STANDARD_11AC = 5
        const val WIFI_STANDARD_11AX = 6
        const val WIFI_STANDARD_11BE = 8
    }
}

/** The MHz of a ScanResult.CHANNEL_WIDTH_ constant. */
internal fun channelWidth(constant: Int): Int? = when (constant) {
    0 -> 20
    1 -> 40
    2 -> 80
    3, 4 -> 160 // One block of 160, or two of 80.
    5 -> 320
    else -> null
}

/** The strongest security that a scan result's capability string offers. */
internal fun securityOf(capabilities: String): String? = when {
    "EAP_SUITE_B_192" in capabilities -> "WPA3 Enterprise"
    "SAE" in capabilities -> "WPA3"
    "OWE" in capabilities -> "Enhanced Open"
    "EAP" in capabilities && "RSN" in capabilities -> "WPA2 Enterprise"
    "EAP" in capabilities -> "WPA Enterprise"
    "RSN" in capabilities || "WPA2" in capabilities -> "WPA2"
    "WPA" in capabilities -> "WPA"
    "WEP" in capabilities -> "WEP"
    capabilities.isNotBlank() -> "Open"
    else -> null
}
