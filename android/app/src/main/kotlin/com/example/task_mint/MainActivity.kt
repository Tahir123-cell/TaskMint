package com.example.task_mint

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.task_mint/notifications"
        private const val PREFS_NAME = "taskmint_notif_prefs"
        private const val KEY_SCHEDULED_IDS = "scheduled_ids"
        private const val REQ_POST_NOTIFICATIONS = 4041
        private const val TEST_ALARM_ID = 9998
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TaskMintNotificationReceiver.ensureChannel(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> handleRequestPermission(result)

                    "showTestNotification" -> {
                        val title = call.argument<String>("title") ?: "TaskMint Reminder"
                        val body = call.argument<String>("body") ?: "Notifications are working!"
                        val ok = TaskMintNotificationReceiver.showNotification(
                            context = this,
                            id = 9999,
                            title = title,
                            body = body,
                        )
                        result.success(ok)
                    }

                    "scheduleTestAlarm" -> {
                        val delaySeconds = (call.argument<Number>("delaySeconds")?.toLong() ?: 15L)
                            .coerceIn(5L, 300L)
                        val title = call.argument<String>("title") ?: "TaskMint Background Test"
                        val body = call.argument<String>("body")
                            ?: "Background scheduled reminders are working on your phone!"
                        val triggerAt = System.currentTimeMillis() + (delaySeconds * 1000L)
                        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val scheduled = scheduleSingleAlarm(
                            alarmManager = alarmManager,
                            id = TEST_ALARM_ID,
                            triggerAt = triggerAt,
                            title = title,
                            body = body,
                        )
                        result.success(scheduled)
                    }

                    "syncScheduledNotifications" -> {
                        @Suppress("UNCHECKED_CAST")
                        val rawItems =
                            call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                        val count = syncAlarms(rawItems)
                        result.success(count)
                    }

                    "cancelAllNotifications" -> {
                        cancelAllAlarms(clearVisibleNotifications = true)
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun handleRequestPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        val granted = checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success(true)
            return
        }
        pendingPermissionResult = result
        requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQ_POST_NOTIFICATIONS,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun immutableFlag(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
    }

    private fun cancelSingleAlarm(alarmManager: AlarmManager, id: Int) {
        val intent = Intent(this, TaskMintNotificationReceiver::class.java).apply {
            action = "com.example.task_mint.ALARM_$id"
        }
        val pi = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_NO_CREATE or immutableFlag(),
        )
        if (pi != null) {
            alarmManager.cancel(pi)
            pi.cancel()
        }
    }

    private fun cancelAllAlarms(clearVisibleNotifications: Boolean) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val existingIds = HashSet(prefs.getStringSet(KEY_SCHEDULED_IDS, emptySet()) ?: emptySet())
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (idStr in existingIds) {
            val id = idStr.toIntOrNull() ?: continue
            cancelSingleAlarm(alarmManager, id)
        }

        prefs.edit().remove(KEY_SCHEDULED_IDS).apply()

        if (clearVisibleNotifications) {
            cancelSingleAlarm(alarmManager, TEST_ALARM_ID)
            val notifManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notifManager.cancelAll()
        }
    }

    private fun scheduleSingleAlarm(
        alarmManager: AlarmManager,
        id: Int,
        triggerAt: Long,
        title: String,
        body: String,
    ): Boolean {
        cancelSingleAlarm(alarmManager, id)

        val receiverIntent = Intent(this, TaskMintNotificationReceiver::class.java).apply {
            action = "com.example.task_mint.ALARM_$id"
            putExtra(TaskMintNotificationReceiver.EXTRA_ID, id)
            putExtra(TaskMintNotificationReceiver.EXTRA_TITLE, title)
            putExtra(TaskMintNotificationReceiver.EXTRA_BODY, body)
            putExtra(
                TaskMintNotificationReceiver.EXTRA_CHANNEL_ID,
                TaskMintNotificationReceiver.CHANNEL_ID,
            )
        }

        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or immutableFlag()
        val pi = PendingIntent.getBroadcast(this, id, receiverIntent, pendingFlags)

        val launchIntent =
            packageManager.getLaunchIntentForPackage(packageName)?.apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
        val showIntent = launchIntent?.let {
            PendingIntent.getActivity(this, id + 20_000, it, pendingFlags)
        }

        return try {
            val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                alarmManager.canScheduleExactAlarms()

            if (canExact && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                // setAlarmClock bypasses aggressive OEM (Vivo/Oppo/Xiaomi) Doze & background throttling.
                val info = AlarmManager.AlarmClockInfo(triggerAt, showIntent)
                alarmManager.setAlarmClock(info, pi)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
            true
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun syncAlarms(items: List<Map<String, Any?>>): Int {
        // Never wipe already-delivered notifications when resyncing future alarms.
        cancelAllAlarms(clearVisibleNotifications = false)
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val newIds = HashSet<String>()
        var scheduledCount = 0

        for (item in items) {
            val id = (item["id"] as? Number)?.toInt() ?: continue
            val title = item["title"] as? String ?: continue
            val body = item["body"] as? String ?: ""
            val triggerAt = (item["triggerAtMillis"] as? Number)?.toLong() ?: continue
            if (triggerAt <= now) continue

            if (scheduleSingleAlarm(alarmManager, id, triggerAt, title, body)) {
                newIds.add(id.toString())
                scheduledCount++
            }
        }

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putStringSet(KEY_SCHEDULED_IDS, newIds).apply()
        return scheduledCount
    }
}
