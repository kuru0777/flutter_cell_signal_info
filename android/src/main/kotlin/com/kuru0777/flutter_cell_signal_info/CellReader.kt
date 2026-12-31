package com.kuru0777.flutter_cell_signal_info

import android.annotation.SuppressLint
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.CellInfo
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executor

/** Reads the network and the cells around the phone. */
internal class CellReader(context: Context, private val access: Access) {
    private val telephony =
        context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
    private val mainHandler = Handler(Looper.getMainLooper())

    /** Answers [result] exactly once, on the main thread. */
    @SuppressLint("MissingPermission") // access.fineLocation is checked first.
    fun read(result: MethodChannel.Result) {
        val telephony = telephony?.let(::forDataSim)
        if (telephony == null || !access.hasTelephony) {
            result.error("UNSUPPORTED", "This device has no cellular radio", null)
            return
        }
        if (!access.fineLocation) {
            result.error("PERMISSION_DENIED", "ACCESS_FINE_LOCATION is not granted", null)
            return
        }
        if (!access.locationOn) {
            result.error("LOCATION_OFF", "Location is switched off in the phone's settings", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(snapshot(telephony, telephony.allCellInfo))
            return
        }

        // From Android 10 on, allCellInfo only repeats the last measurement. A new one has to
        // be asked for, and some modems never answer.
        var answered = false
        fun answer(cells: List<CellInfo>?) {
            if (answered) return
            answered = true
            try {
                result.success(snapshot(telephony, cells ?: telephony.allCellInfo))
            } catch (e: SecurityException) {
                result.error("PERMISSION_DENIED", e.message, null)
            } catch (e: RuntimeException) {
                result.error("READ_FAILED", e.toString(), null)
            }
        }
        val giveUp = Runnable { answer(null) }
        // Asked before the clock starts: if Android refuses, this throws, the caller answers,
        // and a clock that still ran would answer a second time, which crashes the app.
        telephony.requestCellInfoUpdate(
            Executor { mainHandler.post(it) },
            object : TelephonyManager.CellInfoCallback() {
                override fun onCellInfo(cellInfo: MutableList<CellInfo>) {
                    mainHandler.removeCallbacks(giveUp)
                    answer(cellInfo)
                }

                override fun onError(errorCode: Int, detail: Throwable?) {
                    mainHandler.removeCallbacks(giveUp)
                    answer(null)
                }
            },
        )
        // The callback is posted to this same thread, so it can't have come yet.
        mainHandler.postDelayed(giveUp, MODEM_TIMEOUT_MS)
    }

    /** The SIM that carries the data, because Android's default may be the one for calls. */
    private fun forDataSim(telephony: TelephonyManager): TelephonyManager {
        val sim = SubscriptionManager.getDefaultDataSubscriptionId()
        return if (sim == SubscriptionManager.INVALID_SUBSCRIPTION_ID) {
            telephony
        } else {
            telephony.createForSubscriptionId(sim)
        }
    }

    private fun snapshot(telephony: TelephonyManager, cells: List<CellInfo>?): Map<String, Any?> =
        mapOf(
            "operatorName" to telephony.networkOperatorName?.ifBlank { null },
            "operatorCode" to telephony.networkOperator?.ifBlank { null },
            "isRoaming" to telephony.isNetworkRoaming,
            "networkType" to networkType(telephony),
            "cells" to cells.orEmpty().mapNotNull(CellMapper::toMap),
        )

    @SuppressLint("MissingPermission") // access.phoneState is checked first.
    @Suppress("DEPRECATION") // The CDMA names; phones that use them still exist.
    private fun networkType(telephony: TelephonyManager): String? {
        if (!access.phoneState) return null
        return when (telephony.dataNetworkType) {
            TelephonyManager.NETWORK_TYPE_GPRS -> "GPRS"
            TelephonyManager.NETWORK_TYPE_EDGE -> "EDGE"
            TelephonyManager.NETWORK_TYPE_GSM -> "GSM"
            TelephonyManager.NETWORK_TYPE_CDMA -> "CDMA"
            TelephonyManager.NETWORK_TYPE_1xRTT -> "1xRTT"
            TelephonyManager.NETWORK_TYPE_EVDO_0,
            TelephonyManager.NETWORK_TYPE_EVDO_A,
            TelephonyManager.NETWORK_TYPE_EVDO_B -> "EV-DO"
            TelephonyManager.NETWORK_TYPE_EHRPD -> "eHRPD"
            TelephonyManager.NETWORK_TYPE_UMTS -> "UMTS"
            TelephonyManager.NETWORK_TYPE_HSDPA -> "HSDPA"
            TelephonyManager.NETWORK_TYPE_HSUPA -> "HSUPA"
            TelephonyManager.NETWORK_TYPE_HSPA -> "HSPA"
            TelephonyManager.NETWORK_TYPE_HSPAP -> "HSPA+"
            TelephonyManager.NETWORK_TYPE_TD_SCDMA -> "TD-SCDMA"
            TelephonyManager.NETWORK_TYPE_LTE -> "LTE"
            TelephonyManager.NETWORK_TYPE_NR -> "NR"
            TelephonyManager.NETWORK_TYPE_IWLAN -> "Wi-Fi calling"
            else -> null
        }
    }

    private companion object {
        const val MODEM_TIMEOUT_MS = 5_000L
    }
}
