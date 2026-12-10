package com.danniel0663.pradox

import android.Manifest
import android.app.NotificationManager
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private var permissionReply: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pradox/reminders")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sync" -> {
                        val arguments = call.arguments as? Map<*, *>
                        if (arguments == null) {
                            result.error("invalid", "Missing reminder schedule", null)
                        } else {
                            ReminderAlarm.sync(applicationContext, JSONObject(arguments).toString())
                            result.success(null)
                        }
                    }
                    "clear" -> {
                        ReminderAlarm.clear(applicationContext)
                        result.success(null)
                    }
                    "enable" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                        ) {
                            if (permissionReply != null) {
                                result.success(false)
                            } else {
                                permissionReply = result
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 100)
                            }
                        } else {
                            result.success(getSystemService(NotificationManager::class.java).areNotificationsEnabled())
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grants: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grants)
        if (requestCode == 100) {
            permissionReply?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            permissionReply = null
        }
    }
}
