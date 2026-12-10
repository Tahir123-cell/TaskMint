import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/academic_event.dart';
import '../models/subject.dart';
import '../models/task_item.dart';
import '../models/timetable_entry.dart';

/// Native Android notification scheduler via MethodChannel.
/// Automatically no-ops on Web/Desktop so Chrome debug builds never break.
abstract final class NotificationService {
  static const _channel = MethodChannel('com.example.task_mint/notifications');
  static Timer? _debounce;

  /// Live diagnostic summary shown in Profile -> Preferences.
  static final ValueNotifier<String> statusNotifier = ValueNotifier<String>('');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      final granted = await _channel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> showTestNotification() async {
    if (!isSupported) return false;
    try {
      await requestPermission();
      final ok = await _channel.invokeMethod<bool>('showTestNotification', {
        'title': 'TaskMint Reminders Active',
        'body': 'You will get alerts 10 min before classes and ahead of assignment/exam deadlines.',
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> scheduleTestAlarm({int delaySeconds = 15}) async {
    if (!isSupported) return false;
    try {
      final granted = await requestPermission();
      if (!granted) return false;
      final ok = await _channel.invokeMethod<bool>('scheduleTestAlarm', {
        'delaySeconds': delaySeconds,
        'title': 'TaskMint Background Alarm Works!',
        'body': 'Scheduled ${delaySeconds}s test alert fired reliably while using another app or closed.',
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> cancelAll() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('cancelAllNotifications');
      statusNotifier.value = 'Reminders paused';
    } catch (_) {}
  }

  static void scheduleSync({
    required bool enabled,
    required List<Subject> subjects,
    required List<TimetableEntry> timetable,
    required List<AcademicEvent> events,
    required List<TaskItem> tasks,
  }) {
    if (!isSupported) return;
    _debounce?.cancel();
    // Short 80ms batch window so switching apps right after saving never drops a sync.
    _debounce = Timer(const Duration(milliseconds: 80), () {
      syncAll(
        enabled: enabled,
        subjects: subjects,
        timetable: timetable,
        events: events,
        tasks: tasks,
      );
    });
  }

  static Future<int> syncAll({
    required bool enabled,
    required List<Subject> subjects,
    required List<TimetableEntry> timetable,
    required List<AcademicEvent> events,
    required List<TaskItem> tasks,
  }) async {
    if (!isSupported) return 0;
    if (!enabled) {
      await cancelAll();
      return 0;
    }

    final now = DateTime.now();
    final subjectMap = {for (final s in subjects) s.id: s};
    final items = <_ScheduledReminder>[];

    // 1. Class Timetable Reminders (10 minutes before next occurrence)
    final todayStart = DateTime(now.year, now.month, now.day);
    for (final entry in timetable) {
      final subject = subjectMap[entry.subjectId];
      if (subject != null && subject.isArchived) continue;

      var daysUntil = (entry.weekday - now.weekday) % 7;
      if (daysUntil < 0) daysUntil += 7;

      var classStart = todayStart.add(
        Duration(days: daysUntil, minutes: entry.startMinutes),
      );
      var triggerAt = classStart.subtract(const Duration(minutes: 10));
      if (!triggerAt.isAfter(now)) {
        classStart = classStart.add(const Duration(days: 7));
        triggerAt = classStart.subtract(const Duration(minutes: 10));
      }

      final code = subject?.courseCode.isNotEmpty == true
          ? subject!.courseCode
          : (subject?.name ?? 'Class');
      final fullName = subject?.name ?? 'Scheduled Class';
      final loc = entry.location.isEmpty ? '' : ' · ${entry.location}';

      items.add(_ScheduledReminder(
        triggerAt: triggerAt,
        title: 'Class in 10 min · $code',
        body: '$fullName (${entry.formattedRange})$loc',
      ));
    }

    // 2. Academic Events (24 hours before & 1 hour before)
    for (final ev in events) {
      if (ev.status == AcademicEventStatus.completed) continue;
      final startLocal = ev.startsAt.toLocal();
      if (!startLocal.isAfter(now)) continue;

      final subject = ev.subjectId != null ? subjectMap[ev.subjectId!] : null;
      final subLabel = subject?.displayLabel ?? ev.type.label;
      final loc = ev.location.isEmpty ? '' : ' · ${ev.location}';

      final oneDayBefore = startLocal.subtract(const Duration(hours: 24));
      if (oneDayBefore.isAfter(now)) {
        items.add(_ScheduledReminder(
          triggerAt: oneDayBefore,
          title: 'Tomorrow: ${ev.type.label} · ${ev.title}',
          body: '$subLabel$loc',
        ));
      }

      final oneHourBefore = startLocal.subtract(const Duration(hours: 1));
      if (oneHourBefore.isAfter(now)) {
        items.add(_ScheduledReminder(
          triggerAt: oneHourBefore,
          title: 'In 1 hour: ${ev.title}',
          body: '${ev.type.label} · $subLabel$loc',
        ));
      }
    }

    // 3. Open Tasks with Due Dates / Reminders (1 hour before due, or custom reminderAt)
    for (final task in tasks) {
      if (task.isCompleted) continue;
      final subject = task.subjectId != null ? subjectMap[task.subjectId!] : null;
      final subLabel = subject == null
          ? ''
          : ' · ${subject.courseCode.isNotEmpty ? subject.courseCode : subject.name}';

      DateTime? triggerAt;
      String title = 'Task due soon';

      if (task.reminderAt != null && task.reminderAt!.toLocal().isAfter(now)) {
        triggerAt = task.reminderAt!.toLocal();
        title = 'Task reminder';
      } else if (task.dueAt != null) {
        final oneHourBefore = task.dueAt!.toLocal().subtract(const Duration(hours: 1));
        if (oneHourBefore.isAfter(now)) {
          triggerAt = oneHourBefore;
          title = 'Task due in 1 hour';
        }
      }

      if (triggerAt != null) {
        items.add(_ScheduledReminder(
          triggerAt: triggerAt,
          title: title,
          body: '${task.title}$subLabel',
        ));
      }
    }

    items.sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    final capped = items.take(40).toList();

    final payload = <Map<String, dynamic>>[
      for (var i = 0; i < capped.length; i++)
        {
          'id': 1000 + i,
          'title': capped[i].title,
          'body': capped[i].body,
          'triggerAtMillis': capped[i].triggerAt.millisecondsSinceEpoch,
        },
    ];

    try {
      final scheduled = await _channel.invokeMethod<int>(
        'syncScheduledNotifications',
        {'items': payload},
      );
      final count = scheduled ?? 0;
      if (count > 0 && capped.isNotEmpty) {
        final next = capped.first.triggerAt;
        final hh = next.hour % 12 == 0 ? 12 : next.hour % 12;
        final mm = next.minute.toString().padLeft(2, '0');
        final ap = next.hour >= 12 ? 'pm' : 'am';
        statusNotifier.value = '$count scheduled · Next: ${capped.first.title} ($hh:$mm $ap)';
      } else {
        statusNotifier.value = 'No upcoming reminders scheduled yet';
      }
      return count;
    } catch (_) {
      return 0;
    }
  }
}

class _ScheduledReminder {
  const _ScheduledReminder({
    required this.triggerAt,
    required this.title,
    required this.body,
  });

  final DateTime triggerAt;
  final String title;
  final String body;
}
