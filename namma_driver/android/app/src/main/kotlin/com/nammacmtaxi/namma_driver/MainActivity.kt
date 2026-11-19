package com.nammacmtaxi.namma_driver

import android.content.Context
import android.os.Build
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.nammacmtaxi.namma_driver/sim_verification"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "verifySim" -> {
                    try {
                        val inputPhone = call.argument<String>("phone") ?: ""
                        val telephonyManager = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
                        val simNumbers = mutableListOf<String>()
                        var simDetected = false

                        if (telephonyManager != null) {
                            val simState = telephonyManager.simState
                            simDetected = (simState == TelephonyManager.SIM_STATE_READY)

                            try {
                                val line1 = telephonyManager.line1Number
                                if (!line1.isNullOrBlank()) {
                                    simNumbers.add(line1)
                                }
                            } catch (_: SecurityException) {}

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
                                try {
                                    val subManager = getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
                                    if (subManager != null) {
                                        val activeList = subManager.activeSubscriptionInfoList
                                        if (activeList != null) {
                                            for (info in activeList) {
                                                val num = info.number
                                                if (!num.isNullOrBlank() && !simNumbers.contains(num)) {
                                                    simNumbers.add(num)
                                                }
                                            }
                                        }
                                    }
                                } catch (_: SecurityException) {}
                            }
                        }

                        var verified = true
                        if (simNumbers.isNotEmpty() && inputPhone.isNotBlank()) {
                            val cleanInput = inputPhone.filter { it.isDigit() }
                            val last10 = if (cleanInput.length >= 10) cleanInput.takeLast(10) else cleanInput
                            verified = simNumbers.any { simNum ->
                                val cleanSim = simNum.filter { it.isDigit() }
                                cleanSim.endsWith(last10)
                            }
                        }

                        result.success(
                            mapOf(
                                "verified" to verified,
                                "simDetected" to simDetected,
                                "simNumbers" to simNumbers
                            )
                        )
                    } catch (e: Exception) {
                        result.success(
                            mapOf(
                                "verified" to true,
                                "simDetected" to false,
                                "simNumbers" to emptyList<String>()
                            )
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
