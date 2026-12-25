/// Musteraufgaben der Demo; rechnet wie der Server (ADR-0007), nur im Speicher.
library;

import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/models/station_task.dart';

class DemoTask {
  const DemoTask.daily(this.title, {this.notes = ''})
      : weekday = null,
        monthDay = null,
        dayOffset = null;

  /// [weekday]: 1 = Montag bis 7 = Sonntag.
  const DemoTask.weekly(this.title, int this.weekday, {this.notes = ''})
      : monthDay = null,
        dayOffset = null;

  const DemoTask.monthly(this.title, int this.monthDay, {this.notes = ''})
      : weekday = null,
        dayOffset = null;

  /// Einmalig, [dayOffset] Tage nach dem laufenden Aufgabentag.
  const DemoTask.once(this.title, int this.dayOffset, {this.notes = ''})
      : weekday = null,
        monthDay = null;

  final String title;
  final String notes;
  final int? weekday;
  final int? monthDay;
  final int? dayOffset;

  bool appliesTo(DateTime day, DateTime start) {
    if (weekday != null) return day.weekday == weekday;
    if (monthDay != null) return day.day == monthDay;
    if (dayOffset != null) return day == start.add(Duration(days: dayOffset!));
    return true;
  }
}

class DemoStationTasks {
  DemoStationTasks({
    required this.tasks,
    required this.username,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const _startHour = 8;

  final List<DemoTask> tasks;
  final String username;
  final DateTime Function() _clock;

  /// Erster gezeigter Aufgabentag: Bezug für einmalige Aufgaben und Muster.
  late final DateTime _start = _taskDay;

  /// Abweichungen vom Muster: Zeitpunkt und Name, `null` heißt wieder geöffnet.
  final Map<(int, DateTime), (DateTime, String)?> _changed = {};

  DateTime get _taskDay {
    final now = _clock();
    final day = DateTime.utc(now.year, now.month, now.day);
    return now.hour < _startHour ? day.subtract(const Duration(days: 1)) : day;
  }

  StationTaskBoard board(StationTaskView view, DateTime? date, String? language) {
    final today = _taskDay;
    final day = date ?? today;
    final (from, to) = switch (view) {
      StationTaskView.day => (day, day),
      StationTaskView.week => (
          day.subtract(Duration(days: day.weekday - 1)),
          day.add(Duration(days: 7 - day.weekday)),
        ),
      StationTaskView.month => (
          DateTime.utc(day.year, day.month),
          DateTime.utc(day.year, day.month + 1, 0),
        ),
    };
    final month = view == StationTaskView.month;
    final days = [
      for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1)))
        StationTaskDay(
          date: d,
          items: [
            for (final (index, task) in tasks.indexed)
              if (task.appliesTo(d, _start) &&
                  (!month || task.monthDay != null || task.dayOffset != null))
                _entry(index, d, today, language),
          ],
        ),
    ];
    final yesterday = today.subtract(const Duration(days: 1));
    return StationTaskBoard(
      taskDay: today,
      dayStart: '08:00',
      from: from,
      to: to,
      days: month ? [for (final d in days) if (d.items.isNotEmpty) d] : days,
      previousOpen: view == StationTaskView.day && day == today
          ? [
              for (final (index, task) in tasks.indexed)
                if (task.appliesTo(yesterday, _start))
                  if (_entry(index, yesterday, today, language) case final entry
                      when !entry.isDone)
                    entry,
            ]
          : const [],
    );
  }

  StationTaskEntry setDone(int id, DateTime date, bool done, String? language) {
    final index = id - 1;
    if (index < 0 || index >= tasks.length) {
      throw ApiException(404, 'Aufgabe nicht gefunden.');
    }
    if (!tasks[index].appliesTo(date, _start)) {
      throw ApiException(409, 'Diese Aufgabe gilt nicht für den gewählten Tag.');
    }
    final today = _taskDay;
    final entry = _entry(index, date, today, language);
    if (entry.isDone == done) return entry;
    _changed[(index, date)] = done ? (_clock(), username) : null;
    return _entry(index, date, today, language);
  }

  /// Muster: heute die ersten drei erledigt, gestern zwei offen geblieben,
  /// vorgestern eine nachgetragen, davor fehlt nur ab und zu etwas.
  (DateTime, String)? _sample(int index, DateTime day) {
    final age = _start.difference(day).inDays;
    final done = switch (age) {
      < 0 => false,
      0 => index < 3,
      1 => index != 1 && index != 3,
      2 => true,
      _ => (index + age) % 9 != 0,
    };
    if (!done) return null;
    final started = DateTime(day.year, day.month, day.day, _startHour);
    final at = age == 2 && index == 2
        ? DateTime(day.year, day.month, day.day + 1, _startHour, 12)
        : started.add(Duration(minutes: 25 + 35 * index));
    return (at.isAfter(_clock()) ? started : at, 'demo-mitglied');
  }

  StationTaskEntry _entry(int index, DateTime day, DateTime today, String? language) {
    final key = (index, day);
    final done = _changed.containsKey(key) ? _changed[key] : _sample(index, day);
    final task = tasks[index];
    return StationTaskEntry(
      taskId: index + 1,
      date: day,
      title: task.title,
      notes: task.notes,
      repeatLabel: _repeatLabel(task, english: language == 'en'),
      isOnce: task.dayOffset != null,
      dueDate: task.dayOffset == null ? null : day,
      status: done != null
          ? StationTaskStatus.done
          : day.isBefore(today)
              ? StationTaskStatus.missed
              : StationTaskStatus.open,
      isLateEntry: done != null &&
          !done.$1.isBefore(
            DateTime(day.year, day.month, day.day + 1, _startHour),
          ),
      completedAt: done?.$1,
      completedBy: done?.$2 ?? '',
      canToggle: true,
    );
  }

  static String _repeatLabel(DemoTask task, {required bool english}) {
    if (task.weekday != null) return english ? 'Every week' : 'Jede Woche';
    if (task.dayOffset != null) return english ? 'Once' : 'Einmalig';
    final day = task.monthDay;
    if (day != null) {
      return english ? 'Every month on day $day' : 'Jeden Monat am $day.';
    }
    return english ? 'Every day' : 'Jeden Tag';
  }
}
