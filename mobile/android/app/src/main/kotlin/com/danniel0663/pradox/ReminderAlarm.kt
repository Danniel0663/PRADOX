package com.danniel0663.pradox

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId

internal data class Routine(
    val id: String,
    val title: String,
    val localTime: LocalTime,
    val weekdays: Set<Int>,
    val completed: LocalDate?,
) {
    fun nextAfter(after: Instant, zone: ZoneId): Instant? {
        val start = after.atZone(zone).toLocalDate()
        for (offset in 0L..7L) {
            val day = start.plusDays(offset)
            val target = day.atTime(localTime).atZone(zone).toInstant()
            if (day != completed && day.dayOfWeek.value in weekdays && target.isAfter(after)) {
                return target
            }
        }
        return null
    }
}

class ReminderAlarm : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val schedule = load(context) ?: return
        val instant = Instant.now()
        val target = intent.getLongExtra("target", 0)
        if (target > 0) {
            val due = Instant.ofEpochMilli(target).atZone(schedule.zone)
            if (due.toLocalDate() == instant.atZone(schedule.zone).toLocalDate()) {
                for (routine in schedule.routines) {
                    if (routine.nextAfter(due.toInstant().minusMillis(1), schedule.zone) == due.toInstant()) {
                        show(context, routine)
                    }
                }
            }
        }
        reschedule(context, schedule, instant)
    }

    private fun show(context: Context, routine: Routine) {
        val notifications = context.getSystemService(NotificationManager::class.java)
        if (!notifications.areNotificationsEnabled()) return
        notifications.createNotificationChannel(
            NotificationChannel(CHANNEL, "Recordatorios de hábitos", NotificationManager.IMPORTANCE_DEFAULT),
        )
        val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java), FLAGS)
        val notification = Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_reminder)
            .setContentTitle("Recordatorio de hábito")
            .setContentText(routine.title)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
            .setContentIntent(open)
            .build()
        try {
            notifications.notify(routine.id, 1, notification)
        } catch (_: SecurityException) {
            // Notification permission can be revoked after the enabled check.
        }
    }

    private data class Schedule(val zone: ZoneId, val routines: List<Routine>)

    companion object {
        private const val CHANNEL = "pradox-habits"
        private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

        fun sync(context: Context, config: String) {
            val preferences = context.getSharedPreferences(CHANNEL, Context.MODE_PRIVATE)
            if (preferences.getString("schedule", null) == config) return
            preferences.edit().putString("schedule", config).apply()
            val schedule = load(context) ?: return
            reschedule(context, schedule, Instant.now())
        }

        fun clear(context: Context) {
            context.getSharedPreferences(CHANNEL, Context.MODE_PRIVATE).edit().clear().apply()
            context.getSystemService(AlarmManager::class.java).cancel(alarm(context))
            context.getSystemService(NotificationManager::class.java).cancelAll()
        }

        private fun load(context: Context): Schedule? {
            val config = context.getSharedPreferences(CHANNEL, Context.MODE_PRIVATE)
                .getString("schedule", null) ?: return null
            val json = JSONObject(config)
            val today = LocalDate.parse(json.getString("today"))
            val habits = json.getJSONArray("habits")
            val routines = (0 until habits.length()).map { index ->
                val habit = habits.getJSONObject(index)
                val days = habit.getJSONArray("weekdays")
                Routine(habit.getString("id"), habit.getString("title"),
                    LocalTime.parse(habit.getString("reminder")),
                    (0 until days.length()).map { days.getInt(it) }.toSet(),
                    if (habit.getBoolean("doneToday")) today else null)
            }
            return Schedule(ZoneId.of(json.getString("zone")), routines)
        }

        private fun alarm(context: Context, target: Long = 0): PendingIntent = PendingIntent.getBroadcast(
            context, 0, Intent(context, ReminderAlarm::class.java).putExtra("target", target), FLAGS,
        )

        private fun reschedule(context: Context, schedule: Schedule, now: Instant) {
            val manager = context.getSystemService(AlarmManager::class.java)
            val next = schedule.routines.mapNotNull { it.nextAfter(now, schedule.zone) }.minOrNull()
            if (next == null) manager.cancel(alarm(context))
            else manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.toEpochMilli(),
                alarm(context, next.toEpochMilli()))
        }
    }
}
