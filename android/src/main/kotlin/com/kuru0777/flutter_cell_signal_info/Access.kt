package com.kuru0777.flutter_cell_signal_info

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.LocationManager
import android.os.Build

/** What the app may read, asked afresh each time because all of it can change. */
internal class Access(private val context: Context) {
    val hasTelephony: Boolean
        get() = context.packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY)

    val fineLocation: Boolean
        get() = isGranted(Manifest.permission.ACCESS_FINE_LOCATION)

    val phoneState: Boolean
        get() = isGranted(Manifest.permission.READ_PHONE_STATE)

    val locationOn: Boolean
        get() {
            val manager = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
                ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) return manager.isLocationEnabled
            return manager.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }

    fun toMap(): Map<String, Any?> = mapOf(
        "hasTelephony" to hasTelephony,
        "fineLocation" to fineLocation,
        "phoneState" to phoneState,
        "locationOn" to locationOn,
    )

    private fun isGranted(permission: String): Boolean =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
}
