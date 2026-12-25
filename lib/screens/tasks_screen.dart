import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/station_task.dart';
import 'package:wachbuch_mobile/state/station_tasks.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/date_time_text.dart';
import 'package:wachbuch_mobile/ui/empty_state.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/info_stamp.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/ui/offline_banner.dart';
import 'package:wachbuch_mobile/ui/pills.dart';
import 'package:wachbuch_mobile/ui/section_title.dart';
import 'package:wachbuch_mobile/ui/task_day_refresh.dart';

/// „Donnerstag, 24. Dezember“ in der Sprache der App.
String formatTaskDay(BuildContext context, DateTime day) =>
    DateFormat.MMMMEEEEd(Localizations.localeOf(context).languageCode).format(day);

/// Aufgaben der Wache: heute, je Woche und je Monat. Nur online; Anlegen und
/// Bearbeiten bleiben in der Web-App.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.api, this.clock});

  final WachbuchApi api;

  /// Für Tests: feste Uhr.
  final DateTime Function()? clock;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen>
    with WidgetsBindingObserver, TaskDayRefresh {
  late final _tasks =
      StationTasksController(api: widget.api, clock: widget.clock);

  /// Gewählter Tag der Woche; `null` ist der laufende oder der Montag.
  DateTime? _day;

  @override
  DateTime now() => (widget.clock ?? DateTime.now)();

  @override
  WachbuchApi tasksApiOf(TasksScreen widget) => widget.api;

  @override
  StationTaskBoard? get latestTasks => _tasks.latest;

  @override
  ApiException? get tasksError => _tasks.error;

  @override
  Object get ownTaskSource => _tasks;

  @override
  Future<void> refreshTasks() => _tasks.load();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tasks.language = Localizations.localeOf(context).languageCode;
  }

  @override
  void dispose() {
    _tasks.dispose();
    super.dispose();
  }

  void _show(StationTaskView view) => _switch(_tasks.show(view));

  void _move(int step) => _switch(_tasks.move(step));

  void _showCurrent() => _switch(_tasks.showCurrentPeriod());

  void _switch(Future<void> loaded) {
    _day = null;
    unawaited(loaded.then((_) => scheduleRefresh()));
  }

  void _toggle(StationTaskEntry entry) {
    if (_tasks.offline) {
      _message(
        ScaffoldMessenger.of(context),
        AppLocalizations.of(context)!.taskOffline,
      );
      return;
    }
    if (_tasks.acceptTap(entry)) {
      _save(entry, !_tasks.current(entry).isDone);
    }
  }

  /// „Rückgängig“ wirkt auch noch nach dem Verlassen der Seite: Texte und
  /// Meldungsleiste deshalb vorher holen.
  void _save(StationTaskEntry entry, bool done) {
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context)!;

    Future<void> send(bool done) async {
      final error = await _tasks.setDone(entry, done);
      if (error == null || error.isSessionInvalid || !messenger.mounted) return;
      _message(
        messenger,
        switch (error.statusCode) {
          _ when error is TickedOnOtherDay => l.taskDoneOtherDay(entry.title),
          0 => l.taskSaveOffline(entry.title),
          404 || 409 => l.taskSaveGone(entry.title),
          _ when error.isMissingScope => l.tasksSignInAgain,
          _ => l.taskSaveFailed(entry.title, error.message),
        },
      );
    }

    _message(
      messenger,
      done ? l.taskMarkedDone(entry.title) : l.taskMarkedOpen(entry.title),
      action: SnackBarAction(
        label: l.taskUndo,
        onPressed: () => unawaited(send(!done)),
      ),
    );
    unawaited(send(done));
  }

  void _message(
    ScaffoldMessengerState messenger,
    String text, {
    SnackBarAction? action,
  }) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: action,
          persist: false,
          duration: const Duration(seconds: 6),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: _tasks,
      builder: (context, _) {
        final error = _tasks.error;
        return Scaffold(
          appBar: AppBar(
            title: Text(l.tasksTitle),
            actions: [
              IconButton(
                tooltip: l.refreshTooltip,
                onPressed: _tasks.loading ? null : refreshNow,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: Column(
            children: [
              OfflineBanner(
                visible: _tasks.offline,
                onRetry: _tasks.loading ? () {} : refreshNow,
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: AppLayout.contentMaxWidth(
                        MediaQuery.sizeOf(context).width,
                      ),
                    ),
                    child: RefreshIndicator(
                      onRefresh: refreshNow,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(WachbuchTokens.space4),
                        children: error != null && error.isMissingScope
                            ? [
                                EmptyState(
                                  icon: Icons.lock_outline,
                                  title: l.tasksSignInAgainTitle,
                                  message: l.tasksSignInAgain,
                                ),
                              ]
                            : _content(context, l),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _content(BuildContext context, AppLocalizations l) {
    final board = _tasks.board;
    final error = _tasks.error;
    return [
      ChoicePills<StationTaskView>(
        values: StationTaskView.values,
        selected: _tasks.view,
        label: (view) => switch (view) {
          StationTaskView.day => l.tasksViewDay,
          StationTaskView.week => l.tasksViewWeek,
          StationTaskView.month => l.tasksViewMonth,
        },
        itemKey: (view) => Key('tasks-view-${view.name}'),
        onSelected: _show,
      ),
      const SizedBox(height: WachbuchTokens.space4),
      if (_tasks.view != StationTaskView.day) ...[
        _PeriodBar(tasks: _tasks, onMove: _move, onCurrent: _showCurrent),
        const SizedBox(height: WachbuchTokens.space3),
      ],
      if (error != null && !_tasks.offline) ...[
        ErrorBanner(message: error.message),
        const SizedBox(height: WachbuchTokens.space4),
      ],
      if (board == null)
        _tasks.loading
            ? const Padding(
                padding: EdgeInsets.all(WachbuchTokens.space7),
                child: Center(child: CircularProgressIndicator()),
              )
            : EmptyState(
                icon: Icons.cloud_off_outlined,
                title: l.tasksUnavailable,
                actionLabel: l.offlineBannerRetry,
                onAction: refreshNow,
              )
      else ...[
        // Erst nach einem Fehler: Eine frische Antwort gilt, auch wenn die Uhr
        // des Geräts vorgeht.
        if (error != null && board.isPast(now())) ...[
          InfoStamp(
            key: const Key('tasks-outdated'),
            icon: Icons.history,
            label: l.tasksOutdated(formatTaskDay(context, board.taskDay)),
          ),
          const SizedBox(height: WachbuchTokens.space4),
        ],
        ...switch (_tasks.view) {
          StationTaskView.day => _today(context, l, board),
          StationTaskView.week => _week(context, l, board),
          StationTaskView.month => _month(context, l, board),
        },
      ],
    ];
  }

  List<Widget> _today(
    BuildContext context,
    AppLocalizations l,
    StationTaskBoard board,
  ) {
    final day = board.taskDay;
    return [
      if (board.isBeforeDayStart(now())) ...[
        InfoStamp(
          key: const Key('tasks-before-start'),
          icon: Icons.schedule,
          label: l.tasksBeforeStart(formatTaskDay(context, day), board.dayStart),
        ),
        const SizedBox(height: WachbuchTokens.space4),
      ],
      _dayHeader(context, l, board, day),
      if (board.previousOpen.isNotEmpty)
        ..._section(
          Icons.history,
          l.tasksPreviousOpenTitle,
          board.previousOpen,
          showDay: true,
        ),
      ..._openAndDone(l, board, day),
    ];
  }

  List<Widget> _week(
    BuildContext context,
    AppLocalizations l,
    StationTaskBoard board,
  ) {
    final picked = _day;
    final day = picked != null && board.covers(picked)
        ? picked
        : board.covers(board.taskDay)
            ? board.taskDay
            : board.from;
    return [
      _WeekStrip(
        board: board,
        selected: day,
        doneCount: _tasks.doneCount,
        onSelected: (value) => setState(
          () => _day = value == board.taskDay ? null : value,
        ),
      ),
      const SizedBox(height: WachbuchTokens.space5),
      _dayHeader(context, l, board, day),
      ..._openAndDone(l, board, day),
    ];
  }

  List<Widget> _month(
    BuildContext context,
    AppLocalizations l,
    StationTaskBoard board,
  ) {
    final days = board.days.where((day) => day.items.isNotEmpty).toList();
    return [
      Text(
        l.tasksMonthHint,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      if (days.isEmpty)
        EmptyState(
          icon: Icons.event_available_outlined,
          title: l.tasksEmptyTitle,
          message: l.tasksEmptyMonth,
        ),
      for (final day in days)
        ..._section(
          Icons.event_outlined,
          [
            formatTaskDay(context, day.date),
            if (day.date == board.taskDay) l.tasksViewDay,
          ].join(' · '),
          day.items,
        ),
    ];
  }

  Widget _dayHeader(
    BuildContext context,
    AppLocalizations l,
    StationTaskBoard board,
    DateTime day,
  ) {
    final items = board.itemsOf(day);
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        header: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formatTaskDay(context, day), style: text.titleLarge),
            if (items.isNotEmpty)
              Text(
                l.tasksDoneOf(_tasks.doneCount(items), items.length),
                key: const Key('tasks-day-count'),
                style: text.bodyMedium?.copyWith(
                  color: WachbuchColors.of(context).muted,
                  fontFeatures: WachbuchTokens.tabularFigures,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Erst Offenes, dann Erledigtes, eingeteilt nach dem geladenen Stand.
  List<Widget> _openAndDone(
    AppLocalizations l,
    StationTaskBoard board,
    DateTime day,
  ) {
    final items = board.itemsOf(day);
    // Was versäumt ist, sagt der Server: Vor dem Anlegen einer Aufgabe und bei
    // laufender Frist bleibt ein vergangener Tag offen.
    final byStatus = {
      for (final status in StationTaskStatus.values)
        status: items.where((entry) => entry.status == status).toList(),
    };
    return [
      if (items.isEmpty)
        EmptyState(
          icon: Icons.task_alt,
          title: l.tasksEmptyTitle,
          message: l.tasksEmptyDay,
        ),
      for (final (status, icon, title) in [
        (StationTaskStatus.missed, Icons.event_busy_outlined, l.tasksMissedTitle),
        (StationTaskStatus.open, Icons.pending_actions_outlined, l.tasksOpenTitle),
        (StationTaskStatus.done, Icons.task_alt, l.tasksDoneTitle),
      ])
        if (byStatus[status]!.isNotEmpty) ..._section(icon, title, byStatus[status]!),
    ];
  }

  List<Widget> _section(
    IconData icon,
    String title,
    List<StationTaskEntry> items, {
    bool showDay = false,
  }) =>
      [
        const SizedBox(height: WachbuchTokens.space5),
        SectionTitle(icon: icon, title: title),
        const SizedBox(height: WachbuchTokens.space2),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, entry) in items.indexed) ...[
                if (index > 0) const Divider(),
                _TaskRow(
                  key: Key('task-${entry.taskId}-${taskDateText(entry.date)}'),
                  entry: _tasks.current(entry),
                  showDay: showDay,
                  showDetails: entry.isDone,
                  onToggle: () => _toggle(entry),
                ),
              ],
            ],
          ),
        ),
      ];
}

/// Zeitraum mit Pfeilen: „KW 52“ mit Daten oder „Dezember 2026“.
class _PeriodBar extends StatelessWidget {
  const _PeriodBar({
    required this.tasks,
    required this.onMove,
    required this.onCurrent,
  });

  final StationTasksController tasks;
  final ValueChanged<int> onMove;
  final VoidCallback onCurrent;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final language = Localizations.localeOf(context).languageCode;
    final week = tasks.view == StationTaskView.week;
    final start = tasks.periodStart;
    String title = '';
    String? range;
    if (start != null && week) {
      final end = start.add(const Duration(days: 6));
      title = l.tasksWeekNumber(isoWeek(start));
      range = '${DateFormat.MMMd(language).format(start)} – '
          '${DateFormat.yMMMd(language).format(end)}';
    } else if (start != null) {
      title = DateFormat.yMMMM(language).format(start);
    }
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('tasks-previous'),
              tooltip: week ? l.tasksPreviousWeek : l.tasksPreviousMonth,
              onPressed: start == null ? null : () => onMove(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            const SizedBox(width: WachbuchTokens.targetGap),
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Column(
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: text.titleMedium,
                    ),
                    if (range != null)
                      Text(
                        range,
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: WachbuchTokens.targetGap),
            IconButton(
              key: const Key('tasks-next'),
              tooltip: week ? l.tasksNextWeek : l.tasksNextMonth,
              onPressed: start == null ? null : () => onMove(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (!tasks.isCurrentPeriod) ...[
          const SizedBox(height: WachbuchTokens.space2),
          TextButton(
            key: const Key('tasks-current'),
            onPressed: onCurrent,
            child: Text(week ? l.tasksThisWeek : l.tasksThisMonth),
          ),
        ],
      ],
    );
  }
}

/// Kalenderwoche nach ISO 8601.
int isoWeek(DateTime day) {
  final thursday = day.add(Duration(days: 4 - day.weekday));
  return 1 +
      thursday.difference(DateTime.utc(thursday.year)).inDays ~/ 7;
}

/// Leiste Montag bis Sonntag mit „erledigt/gesamt“ je Tag. Passen sieben
/// Felder nicht nebeneinander (schmal, große Schrift), lässt sie sich schieben.
class _WeekStrip extends StatefulWidget {
  const _WeekStrip({
    required this.board,
    required this.selected,
    required this.doneCount,
    required this.onSelected,
  });

  final StationTaskBoard board;
  final DateTime selected;
  final int Function(Iterable<StationTaskEntry> items) doneCount;
  final ValueChanged<DateTime> onSelected;

  @override
  State<_WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<_WeekStrip> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(covariant _WeekStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _reveal();
  }

  /// Nur die Leiste schieben, nicht die Seite.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final cell = _selectedKey.currentContext;
        if (cell == null || !cell.mounted) return;
        Scrollable.of(cell)
            .position
            .ensureVisible(cell.findRenderObject()!, alignment: 0.5);
      });

  @override
  Widget build(BuildContext context) {
    final c = WachbuchColors.of(context);
    final minWidth = MediaQuery.textScalerOf(context)
        .scale(WachbuchTokens.touchTarget)
        .clamp(WachbuchTokens.touchTarget, 160.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Rand der Karte abziehen, sonst wäre die Leiste immer etwas zu breit.
        final width = math.max(minWidth, (constraints.maxWidth - 2) / 7);
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(border: Border.all(color: c.line)),
          child: Material(
            color: c.surface,
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      _cell(
                        context,
                        widget.board.from.add(Duration(days: i)),
                        width,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cell(BuildContext context, DateTime day, double width) {
    final l = AppLocalizations.of(context)!;
    final c = WachbuchColors.of(context);
    final text = Theme.of(context).textTheme;
    final items = widget.board.itemsOf(day);
    final done = widget.doneCount(items);
    final selected = day == widget.selected;
    final today = day == widget.board.taskDay;
    final color = selected ? c.brandDeep : c.text;
    return Semantics(
      key: selected ? _selectedKey : null,
      container: true,
      button: true,
      selected: selected,
      excludeSemantics: true,
      onTap: () => widget.onSelected(day),
      label: [
        if (today) l.tasksViewDay,
        l.tasksDaySemantics(formatTaskDay(context, day), done, items.length),
      ].join(', '),
      child: InkWell(
        key: Key('tasks-day-${taskDateText(day)}'),
        onTap: () => widget.onSelected(day),
        child: Container(
          width: width,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(vertical: WachbuchTokens.space2),
          decoration: BoxDecoration(
            color: selected ? c.accentSoft : null,
            border: Border(
              bottom: BorderSide(
                color: selected ? c.brand : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                today
                    ? l.tasksViewDay
                    : DateFormat.E(
                        Localizations.localeOf(context).languageCode,
                      ).format(day),
                maxLines: 1,
                style: text.labelMedium?.copyWith(
                  color: color,
                  fontWeight: today ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              Text(
                '${day.day}',
                style: text.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                items.isEmpty ? '–' : '$done/${items.length}',
                maxLines: 1,
                style: text.labelMedium?.copyWith(color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    super.key,
    required this.entry,
    required this.showDay,
    required this.showDetails,
    required this.onToggle,
  });

  final StationTaskEntry entry;

  /// Aufgabentag nennen, wo die Überschrift ihn nicht zeigt (Vortag).
  final bool showDay;

  /// Uhrzeit und Name erst nach dem nächsten Laden: Bräche die Zeile beim
  /// Abhaken um, rutschten die folgenden Aufgaben unter dem Finger weg.
  final bool showDetails;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = WachbuchColors.of(context);
    final text = Theme.of(context).textTheme;
    final at = entry.completedAt;
    final due = entry.dueDate;
    final status = switch (entry.status) {
      StationTaskStatus.open => null,
      StationTaskStatus.missed => l.taskStatusMissed,
      StationTaskStatus.done => [
          entry.isLateEntry ? l.taskStatusLate : l.taskStatusDone,
          if (showDetails && at != null)
            entry.isLateEntry
                ? formatDateTimeShort(context, at)
                : formatTimeShort(context, at),
          if (showDetails && entry.completedBy.isNotEmpty) entry.completedBy,
        ].join(' · '),
    };
    final about = [
      if (showDay) formatTaskDay(context, entry.date),
      if (entry.repeatLabel.isNotEmpty) entry.repeatLabel,
      if (due != null && due != entry.date)
        l.taskDueDate(MaterialLocalizations.of(context).formatShortDate(due)),
    ].join(' · ');
    return CheckboxListTile(
      value: entry.isDone,
      onChanged: entry.canToggle ? (_) => onToggle() : null,
      controlAffinity: ListTileControlAffinity.leading,
      horizontalTitleGap: WachbuchTokens.space1,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: WachbuchTokens.space2,
        vertical: WachbuchTokens.space1,
      ),
      title: Text(
        entry.title,
        style: text.titleMedium?.copyWith(
          color: entry.isDone ? c.muted : c.text,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (status != null)
            Text(
              status,
              style: text.bodySmall?.copyWith(
                color: entry.status == StationTaskStatus.missed
                    ? c.danger
                    : c.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          // Beim Abhaken ersetzt der Stand diese Zeile: So bleibt die Höhe
          // gleich und die nächste Aufgabe unter dem Finger.
          if (about.isNotEmpty && (!entry.isDone || entry.isLateEntry))
            Text(about, style: text.bodySmall),
          if (entry.notes.isNotEmpty) Text(entry.notes, style: text.bodySmall),
        ],
      ),
    );
  }
}
