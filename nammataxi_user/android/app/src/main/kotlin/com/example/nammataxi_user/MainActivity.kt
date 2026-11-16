package com.example.nammataxi_user

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.nammataxi_user/sim_verification"
    private val PERMISSION_REQUEST_CODE = 9912

    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDevicePhoneNumbers" -> {
                    if (hasPermissions()) {
                        result.success(fetchPhoneNumbers())
                    } else {
                        pendingResult = result
                        requestPermissions()
                    }
                }
                "hasSimPermission" -> {
                    result.success(hasPermissions())
                }
                "requestSimPermission" -> {
                    if (hasPermissions()) {
                        result.success(true)
                    } else {
                        pendingResult = result
                        requestPermissions()
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasPermissions(): Boolean {
        val stateGranted = ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED
        val numbersGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_NUMBERS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        return stateGranted && numbersGranted
    }

    private fun requestPermissions() {
        val perms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            arrayOf(Manifest.permission.READ_PHONE_STATE, Manifest.permission.READ_PHONE_NUMBERS)
        } else {
            arrayOf(Manifest.permission.READ_PHONE_STATE)
        }
        ActivityCompat.requestPermissions(this, perms, PERMISSION_REQUEST_CODE)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            if (granted) {
                pendingResult?.success(fetchPhoneNumbers())
            } else {
                pendingResult?.error("PERMISSION_DENIED", "Permission to read phone number was denied", null)
            }
            pendingResult = null
        }
    }

    private fun fetchPhoneNumbers(): List<String> {
        val numbers = mutableListOf<String>()
        try {
            val telephonyManager = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            val subscriptionManager = getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager

            // 1. Line1 number from TelephonyManager
            try {
                telephonyManager?.line1Number?.let { num ->
                    if (num.isNotBlank()) numbers.add(num)
                }
            } catch (e: Exception) {
                // Ignore security or hardware exceptions
            }

            // 2. Active subscription info from SubscriptionManager
            try {
                if (ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED) {
                    subscriptionManager?.activeSubscriptionInfoList?.forEach { subInfo ->
                        // Android 13+ (API 33+) SubscriptionManager.getPhoneNumber
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            try {
                                val pNum = subscriptionManager.getPhoneNumber(subInfo.subscriptionId)
                                if (!pNum.isNullOrBlank()) numbers.add(pNum)
                            } catch (e: Exception) {
                                // fallback
                            }
                        }
                        @Suppress("DEPRECATION")
                        val num = subInfo.number
                        if (!num.isNullOrBlank()) {
                            numbers.add(num)
                        }
                    }
                }
            } catch (e: Exception) {
                // Ignore
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return numbers.distinct()
    }
}
