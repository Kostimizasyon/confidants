package com.tozaring.confidants

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Bundle
import android.provider.CallLog
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val callLogChannel = "com.tozaring.confidants/call_log"
    private val downloadChannel = "com.tozaring.confidants/download_service"
    private val permissionRequestCode = 4401
    private val notificationPermissionRequestCode = 4402
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingNotificationPermissionResult: MethodChannel.Result? = null
    private var downloadMethodChannel: MethodChannel? = null
    private var pendingOpenTab: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val initialTab = intent?.getStringExtra(ModelDownloadForegroundService.EXTRA_OPEN_TAB)
        if (!initialTab.isNullOrBlank()) {
            pendingOpenTab = initialTab
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val tab = intent.getStringExtra(ModelDownloadForegroundService.EXTRA_OPEN_TAB)
        if (!tab.isNullOrBlank()) {
            val channel = downloadMethodChannel
            if (channel != null) {
                channel.invokeMethod("onOpenTabRequested", tab)
            } else {
                pendingOpenTab = tab
            }
        }
    }

    override fun onDestroy() {
        ModelDownloadForegroundService.onCancelRequested = null
        downloadMethodChannel = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, callLogChannel).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasCallLogPermission" -> {
                    val granted = ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.READ_CALL_LOG
                    ) == PackageManager.PERMISSION_GRANTED
                    result.success(granted)
                }
                "requestCallLogPermission" -> {
                    val granted = ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.READ_CALL_LOG
                    ) == PackageManager.PERMISSION_GRANTED
                    if (granted) {
                        result.success(true)
                    } else {
                        pendingPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.READ_CALL_LOG),
                            permissionRequestCode
                        )
                    }
                }
                "getCallLogs" -> {
                    val limit = (call.argument<Int>("limit") ?: 100)
                    val logs = fetchCallLogs(limit)
                    result.success(logs)
                }
                else -> result.notImplemented()
            }
        }

        val dlChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, downloadChannel)
        downloadMethodChannel = dlChannel
        ModelDownloadForegroundService.onCancelRequested = {
            downloadMethodChannel?.invokeMethod("onNotificationCancelRequested", null)
        }

        dlChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumePendingOpenTab" -> {
                    val tab = pendingOpenTab
                    pendingOpenTab = null
                    result.success(tab)
                }
                "isConnectedToWifi" -> {
                    result.success(checkIsOnWifiOrEthernet())
                }
                "requestDownloadPermissions" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(true)
                        } else {
                            pendingNotificationPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                notificationPermissionRequestCode
                            )
                        }
                    } else {
                        result.success(true)
                    }
                }
                "startOrUpdateDownload" -> {
                    val title = call.argument<String>("title") ?: "Downloading AI Model"
                    val body = call.argument<String>("body") ?: ""
                    val progress = call.argument<Int>("progress") ?: 0
                    val channelName = call.argument<String>("channelName")
                    val channelDesc = call.argument<String>("channelDescription")
                    val cancelLabel = call.argument<String>("cancelLabel")
                    try {
                        val intent = Intent(this, ModelDownloadForegroundService::class.java).apply {
                            action = ModelDownloadForegroundService.ACTION_START_OR_UPDATE
                            putExtra(ModelDownloadForegroundService.EXTRA_TITLE, title)
                            putExtra(ModelDownloadForegroundService.EXTRA_BODY, body)
                            putExtra(ModelDownloadForegroundService.EXTRA_PROGRESS, progress)
                            putExtra(ModelDownloadForegroundService.EXTRA_CHANNEL_NAME, channelName)
                            putExtra(ModelDownloadForegroundService.EXTRA_CHANNEL_DESC, channelDesc)
                            putExtra(ModelDownloadForegroundService.EXTRA_CANCEL_LABEL, cancelLabel)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "stopDownload" -> {
                    val completedTitle = call.argument<String>("completedTitle")
                    val completedBody = call.argument<String>("completedBody")
                    val channelName = call.argument<String>("channelName")
                    val channelDesc = call.argument<String>("channelDescription")
                    try {
                        val intent = Intent(this, ModelDownloadForegroundService::class.java).apply {
                            action = ModelDownloadForegroundService.ACTION_STOP
                            putExtra(ModelDownloadForegroundService.EXTRA_COMPLETED_TITLE, completedTitle)
                            putExtra(ModelDownloadForegroundService.EXTRA_COMPLETED_BODY, completedBody)
                            putExtra(ModelDownloadForegroundService.EXTRA_CHANNEL_NAME, channelName)
                            putExtra(ModelDownloadForegroundService.EXTRA_CHANNEL_DESC, channelDesc)
                        }
                        startService(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun checkIsOnWifiOrEthernet(): Boolean {
        return try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val activeNetwork = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(activeNetwork) ?: return false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
        } catch (_: Exception) {
            false
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequestCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        } else if (requestCode == notificationPermissionRequestCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationPermissionResult?.success(granted)
            pendingNotificationPermissionResult = null
        }
    }

    private fun fetchCallLogs(limit: Int): List<Map<String, Any?>> {
        val list = mutableListOf<Map<String, Any?>>()
        val hasPermission = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_CALL_LOG
        ) == PackageManager.PERMISSION_GRANTED

        if (!hasPermission) {
            return list
        }

        val projection = arrayOf(
            CallLog.Calls._ID,
            CallLog.Calls.NUMBER,
            CallLog.Calls.CACHED_NAME,
            CallLog.Calls.TYPE,
            CallLog.Calls.DATE,
            CallLog.Calls.DURATION
        )

        val sortOrder = "${CallLog.Calls.DATE} DESC"

        try {
            contentResolver.query(
                CallLog.Calls.CONTENT_URI,
                projection,
                null,
                null,
                sortOrder
            )?.use { cursor ->
                val idIdx = cursor.getColumnIndex(CallLog.Calls._ID)
                val numberIdx = cursor.getColumnIndex(CallLog.Calls.NUMBER)
                val nameIdx = cursor.getColumnIndex(CallLog.Calls.CACHED_NAME)
                val typeIdx = cursor.getColumnIndex(CallLog.Calls.TYPE)
                val dateIdx = cursor.getColumnIndex(CallLog.Calls.DATE)
                val durationIdx = cursor.getColumnIndex(CallLog.Calls.DURATION)

                var count = 0
                while (cursor.moveToNext() && count < limit) {
                    val id = if (idIdx >= 0) cursor.getString(idIdx) ?: count.toString() else count.toString()
                    val number = if (numberIdx >= 0) cursor.getString(numberIdx) ?: "" else ""
                    val name = if (nameIdx >= 0) cursor.getString(nameIdx) else null
                    val typeInt = if (typeIdx >= 0) cursor.getInt(typeIdx) else CallLog.Calls.INCOMING_TYPE
                    val dateMillis = if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L
                    val durationSec = if (durationIdx >= 0) cursor.getLong(durationIdx) else 0L

                    val typeStr = when (typeInt) {
                        CallLog.Calls.INCOMING_TYPE -> "incoming"
                        CallLog.Calls.OUTGOING_TYPE -> "outgoing"
                        CallLog.Calls.MISSED_TYPE -> "missed"
                        CallLog.Calls.REJECTED_TYPE -> "rejected"
                        CallLog.Calls.BLOCKED_TYPE -> "blocked"
                        else -> "unknown"
                    }

                    list.add(
                        mapOf(
                            "id" to id,
                            "number" to number,
                            "name" to name,
                            "type" to typeStr,
                            "timestamp" to dateMillis,
                            "duration" to durationSec
                        )
                    )
                    count++
                }
            }
        } catch (_: Exception) {
            // Fallback gracefully on query error
        }

        return list
    }
}
