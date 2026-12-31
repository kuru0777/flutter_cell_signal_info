package com.kuru0777.flutter_cell_signal_info

import android.annotation.SuppressLint
import android.annotation.TargetApi
import android.os.Build
import android.os.SystemClock
import android.telephony.CellIdentityNr
import android.telephony.CellInfo
import android.telephony.CellInfoCdma
import android.telephony.CellInfoGsm
import android.telephony.CellInfoLte
import android.telephony.CellInfoNr
import android.telephony.CellInfoTdscdma
import android.telephony.CellInfoWcdma
import android.telephony.CellSignalStrength
import android.telephony.CellSignalStrengthNr

/**
 * Turns Android's cell classes into maps for the channel.
 *
 * Android marks a value it does not have with the largest integer. Those become null here, and
 * so does anything the running Android version has no getter for. Nothing gets a default.
 */
@SuppressLint("NewApi") // Every newer getter is behind atLeast(), which lint can't see through.
@Suppress("DEPRECATION") // Numeric network codes and timeStamp, for the versions that lack better.
internal object CellMapper {
    /** Wall-clock time at boot. Fixed once, so that one measurement keeps one timestamp. */
    private val bootTimeMillis = System.currentTimeMillis() - SystemClock.elapsedRealtime()

    fun toMap(info: CellInfo): Map<String, Any?>? {
        val fields = when {
            info is CellInfoLte -> lte(info)
            info is CellInfoGsm -> gsm(info)
            info is CellInfoWcdma -> wcdma(info)
            info is CellInfoCdma -> cdma(info)
            atLeast(Build.VERSION_CODES.Q) && info is CellInfoNr -> nr(info)
            atLeast(Build.VERSION_CODES.Q) && info is CellInfoTdscdma -> tdscdma(info)
            else -> return null
        }
        return fields + mapOf(
            "connection" to connection(info),
            "measuredAt" to measuredAt(info),
        )
    }

    private fun lte(info: CellInfoLte): Map<String, Any?> {
        val id = info.cellIdentity
        val signal = info.cellSignalStrength
        return strength("lte", signal) + mapOf(
            "mcc" to if (atLeast(Build.VERSION_CODES.P)) id.mccString else legacyMcc(id.mcc),
            "mnc" to if (atLeast(Build.VERSION_CODES.P)) id.mncString else legacyMnc(id.mnc),
            "areaCode" to id.tac.orNull(),
            "cellId" to id.ci.orNull(),
            "physicalCellId" to id.pci.orNull(),
            "channel" to id.earfcn.orNull(),
            "bands" to if (atLeast(Build.VERSION_CODES.R)) id.bands.toList() else null,
            "bandwidthKhz" to if (atLeast(Build.VERSION_CODES.P)) id.bandwidth.orNull() else null,
            "rsrp" to if (atLeast(Build.VERSION_CODES.O)) signal.rsrp.orNull() else null,
            "rsrq" to if (atLeast(Build.VERSION_CODES.O)) signal.rsrq.orNull() else null,
            "sinr" to if (atLeast(Build.VERSION_CODES.O)) lteSinr(signal.rssnr) else null,
            "rssi" to if (atLeast(Build.VERSION_CODES.Q)) signal.rssi.orNull() else null,
            "timingAdvance" to signal.timingAdvance.orNull(),
        )
    }

    private fun gsm(info: CellInfoGsm): Map<String, Any?> {
        val id = info.cellIdentity
        val signal = info.cellSignalStrength
        return strength("gsm", signal) + mapOf(
            "mcc" to if (atLeast(Build.VERSION_CODES.P)) id.mccString else legacyMcc(id.mcc),
            "mnc" to if (atLeast(Build.VERSION_CODES.P)) id.mncString else legacyMnc(id.mnc),
            "areaCode" to id.lac.orNull(),
            "cellId" to id.cid.orNull(),
            "physicalCellId" to id.bsic.orNull(),
            "channel" to id.arfcn.orNull(),
            "rssi" to if (atLeast(Build.VERSION_CODES.R)) signal.rssi.orNull() else null,
            "timingAdvance" to
                if (atLeast(Build.VERSION_CODES.O)) signal.timingAdvance.orNull() else null,
        )
    }

    private fun wcdma(info: CellInfoWcdma): Map<String, Any?> {
        val id = info.cellIdentity
        return strength("wcdma", info.cellSignalStrength) + mapOf(
            "mcc" to if (atLeast(Build.VERSION_CODES.P)) id.mccString else legacyMcc(id.mcc),
            "mnc" to if (atLeast(Build.VERSION_CODES.P)) id.mncString else legacyMnc(id.mnc),
            "areaCode" to id.lac.orNull(),
            "cellId" to id.cid.orNull(),
            "physicalCellId" to id.psc.orNull(),
            "channel" to id.uarfcn.orNull(),
        )
    }

    private fun cdma(info: CellInfoCdma): Map<String, Any?> =
        strength("cdma", info.cellSignalStrength) + mapOf(
            "areaCode" to info.cellIdentity.networkId.orNull(),
            "cellId" to info.cellIdentity.basestationId.orNull(),
        )

    @TargetApi(Build.VERSION_CODES.Q)
    private fun tdscdma(info: CellInfoTdscdma): Map<String, Any?> {
        val id = info.cellIdentity
        return strength("tdscdma", info.cellSignalStrength) + mapOf(
            "mcc" to id.mccString,
            "mnc" to id.mncString,
            "areaCode" to id.lac.orNull(),
            "cellId" to id.cid.orNull(),
            "physicalCellId" to id.cpid.orNull(),
            "channel" to id.uarfcn.orNull(),
        )
    }

    @TargetApi(Build.VERSION_CODES.Q)
    private fun nr(info: CellInfoNr): Map<String, Any?> {
        val id = info.cellIdentity as CellIdentityNr
        val signal = info.cellSignalStrength as CellSignalStrengthNr
        return strength("nr", signal) + mapOf(
            "mcc" to id.mccString,
            "mnc" to id.mncString,
            "areaCode" to id.tac.orNull(),
            "cellId" to id.nci.takeIf { it != Long.MAX_VALUE },
            "physicalCellId" to id.pci.orNull(),
            "channel" to id.nrarfcn.orNull(),
            "bands" to if (atLeast(Build.VERSION_CODES.R)) id.bands.toList() else null,
            "rsrp" to signal.ssRsrp.orNull(),
            "rsrq" to signal.ssRsrq.orNull(),
            "sinr" to signal.ssSinr.orNull()?.toDouble(),
            "timingAdvance" to if (atLeast(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)) {
                signal.timingAdvanceMicros.orNull()
            } else {
                null
            },
        )
    }

    private fun strength(technology: String, signal: CellSignalStrength): Map<String, Any?> =
        mapOf(
            "technology" to technology,
            "dbm" to signal.dbm.orNull(),
            "level" to signal.level,
        )

    private fun connection(info: CellInfo): String {
        if (atLeast(Build.VERSION_CODES.P)) {
            when (info.cellConnectionStatus) {
                CellInfo.CONNECTION_PRIMARY_SERVING -> return "primary"
                CellInfo.CONNECTION_SECONDARY_SERVING -> return "secondary"
            }
        }
        // Many modems leave the status unset, but isRegistered has always been there.
        return if (info.isRegistered) "primary" else "neighbor"
    }

    private fun measuredAt(info: CellInfo): Long =
        bootTimeMillis +
            if (atLeast(Build.VERSION_CODES.R)) info.timestampMillis else info.timeStamp / 1_000_000

    private fun atLeast(version: Int): Boolean = Build.VERSION.SDK_INT >= version
}

/** Android's "not available" is the largest integer. */
internal fun Int.orNull(): Int? = takeIf { it != Int.MAX_VALUE }

/**
 * RSSNR in dB. The documented range is -20 to 30, but older modems report tenths of a dB, which
 * shows as a value outside that range.
 */
internal fun lteSinr(rssnr: Int): Double? = when (rssnr) {
    in -20..30 -> rssnr.toDouble()
    in -200..300 -> rssnr / 10.0
    else -> null
}

/** Before Android 9 the codes are numbers, which lose a leading zero. An MCC has 3 digits. */
internal fun legacyMcc(mcc: Int): String? = mcc.orNull()?.toString()?.padStart(3, '0')

/** An MNC has 2 or 3 digits, and a number can't say which. 2 is the usual form. */
internal fun legacyMnc(mnc: Int): String? = mnc.orNull()?.toString()?.padStart(2, '0')
