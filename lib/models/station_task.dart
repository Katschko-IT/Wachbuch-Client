/// Tages-, Wochen- und Monatsaufgaben (Server ab 0.30, ADR-0007).
///
/// Aufgabentage sind reine Daten ohne Uhrzeit und Zeitzone. Sie stehen hier
/// als UTC-Mitternacht, damit Rechnen mit Tagen nie an der Zeitumstellung
/// hängt.
library;

enum StationTaskView { day, week, month }

enum StationTaskStatus { open, done, missed }

class StationTaskEntry {
  const StationTaskEntry({
    required this.taskId,
    required this.date,
    required this.title,
    this.notes = '',
    this.repeatLabel = '',
    this.isOnce = false,
    this.dueDate,
    this.status = StationTaskStatus.open,
    this.isLateEntry = false,
    this.completedAt,
    this.completedBy = '',
    this.canToggle = false,
  });

  /// `null`, wenn Kennung oder Tag fehlen: Damit ließe sich nichts abhaken.
  static StationTaskEntry? fromJson(Map<String, dynamic> json) {
    final id = json['task_id'];
    final date = parseTaskDate(json['date']);
    if (id is! int || date == null) return null;
    return StationTaskEntry(
      taskId: id,
      date: date,
      title: _text(json['title']),
      notes: _text(json['notes']),
      repeatLabel: _text(json['repeat_label']),
      isOnce: json['repeat'] == 'once',
      dueDate: parseTaskDate(json['due_date']),
      status: switch (json['status']) {
        'done' => StationTaskStatus.done,
        'missed' => StationTaskStatus.missed,
        _ => StationTaskStatus.open,
      },
      isLateEntry: json['is_late_entry'] == true,
      completedAt: DateTime.tryParse(_text(json['completed_at'])),
      completedBy: _text(json['completed_by']),
      canToggle: json['can_toggle'] == true,
    );
  }

  final int taskId;
  final DateTime date;
  final String title;
  final String notes;
  final String repeatLabel;
  final bool isOnce;
  final DateTime? dueDate;
  final StationTaskStatus status;
  final bool isLateEntry;
  final DateTime? completedAt;
  final String completedBy;
  final bool canToggle;

  bool get isDone => status == StationTaskStatus.done;

  /// Eine einmalige Aufgabe mit Frist steht an mehreren Tagen und ist mit einem
  /// Häkchen überall erledigt.
  bool get isDoneOnce => isOnce && dueDate != null;

  /// Sonst gilt ein Häkchen je Aufgabe und Tag.
  String get key => isDoneOnce ? '$taskId' : '$taskId/${taskDateText(date)}';

  /// Stand nach dem Antippen, bevor der Server geantwortet hat.
  StationTaskEntry marked(bool done, {required DateTime taskDay}) {
    final past = date.isBefore(taskDay);
    // Solange die Frist läuft, ist nichts versäumt.
    final running = isDoneOnce && !dueDate!.isBefore(taskDay);
    return _withStatus(
      done
          ? StationTaskStatus.done
          : past && !running
              ? StationTaskStatus.missed
              : StationTaskStatus.open,
      isLateEntry: done && past,
    );
  }

  /// Übernimmt die Antwort des Servers, auch an anderen Tagen (siehe [key]).
  StationTaskEntry adopt(StationTaskEntry other, {required DateTime taskDay}) {
    if (other.date == date) return other;
    if (!other.isDone) return marked(false, taskDay: taskDay);
    return _withStatus(
      StationTaskStatus.done,
      isLateEntry: other.isLateEntry,
      completedAt: other.completedAt,
      completedBy: other.completedBy,
    );
  }

  StationTaskEntry _withStatus(
    StationTaskStatus status, {
    bool isLateEntry = false,
    DateTime? completedAt,
    String completedBy = '',
  }) =>
      StationTaskEntry(
        taskId: taskId,
        date: date,
        title: title,
        notes: notes,
        repeatLabel: repeatLabel,
        isOnce: isOnce,
        dueDate: dueDate,
        status: status,
        isLateEntry: isLateEntry,
        completedAt: completedAt,
        completedBy: completedBy,
        canToggle: canToggle,
      );
}

class StationTaskDay {
  const StationTaskDay({required this.date, this.items = const []});

  final DateTime date;
  final List<StationTaskEntry> items;
}

class StationTaskBoard {
  const StationTaskBoard({
    required this.taskDay,
    required this.from,
    required this.to,
    this.dayStart = '',
    this.serverNextDayStart,
    this.days = const [],
    this.previousOpen = const [],
  });

  /// `null` bei einer Antwort ohne brauchbaren Aufgabentag.
  static StationTaskBoard? fromJson(Map<String, dynamic> json) {
    final taskDay = parseTaskDate(json['task_day']);
    if (taskDay == null) return null;
    final from = parseTaskDate(json['from']) ?? taskDay;
    return StationTaskBoard(
      taskDay: taskDay,
      from: from,
      to: parseTaskDate(json['to']) ?? from,
      dayStart: _text(json['day_start']),
      serverNextDayStart: DateTime.tryParse(_text(json['next_day_start'])),
      days: [
        for (final day in _maps(json['days']))
          if (parseTaskDate(day['date']) case final date?)
            StationTaskDay(date: date, items: _entries(day['items'])),
      ],
      previousOpen: _entries(json['previous_open']),
    );
  }

  /// Laufender Aufgabentag der Wache.
  final DateTime taskDay;

  /// Uhrzeit „HH:MM“, zu der der Aufgabentag wechselt.
  final String dayStart;

  /// Beginn des nächsten Aufgabentags laut Server, mit Zeitzone der Wache.
  final DateTime? serverNextDayStart;
  final DateTime from;
  final DateTime to;
  final List<StationTaskDay> days;
  final List<StationTaskEntry> previousOpen;

  bool covers(DateTime day) => !day.isBefore(from) && !day.isAfter(to);

  /// Aufgaben eines Tages; leer, wenn der Server den Tag nicht nennt.
  List<StationTaskEntry> itemsOf(DateTime day) => [
        for (final entry in days)
          if (entry.date == day) ...entry.items,
      ];

  /// Ende des laufenden Aufgabentags in der Zeit des Geräts. Nennt der Server
  /// keinen Zeitpunkt, gilt die Uhrzeit [dayStart] am Gerät.
  DateTime? get nextDayStart {
    final server = serverNextDayStart;
    if (server != null) return server.toLocal();
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(dayStart);
    if (match == null) return null;
    return DateTime(
      taskDay.year,
      taskDay.month,
      taskDay.day + 1,
      int.parse(match[1]!),
      int.parse(match[2]!),
    );
  }

  /// Der Kalender ist schon einen Tag weiter, der Aufgabentag noch nicht.
  bool isBeforeDayStart(DateTime now) =>
      DateTime.utc(now.year, now.month, now.day).isAfter(taskDay) &&
      !isPast(now);

  /// Nach der Uhr des Geräts läuft schon der nächste Aufgabentag.
  bool isPast(DateTime now) {
    final next = nextDayStart;
    return next != null && !now.isBefore(next);
  }
}

/// „JJJJ-MM-TT“ als UTC-Mitternacht; `null` bei allem anderen.
DateTime? parseTaskDate(Object? value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(_text(value));
  if (match == null) return null;
  return DateTime.utc(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
}

String taskDateText(DateTime date) => date.toIso8601String().substring(0, 10);

String _text(Object? value) => value?.toString().trim() ?? '';

Iterable<Map<String, dynamic>> _maps(Object? value) =>
    (value is List ? value : const [])
        .whereType<Map>()
        .map(Map<String, dynamic>.from);

List<StationTaskEntry> _entries(Object? value) =>
    [for (final json in _maps(value)) ?StationTaskEntry.fromJson(json)];
