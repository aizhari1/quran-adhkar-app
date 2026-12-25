import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../progress/data/streak_store.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_icons.dart';

/// One day's place in the wird. Keying progress to the date means yesterday's
/// work can never be read as today's.
String dayKeyOf(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

class WirdPlan {
  const WirdPlan({
    required this.pagesPerDay,
    required this.startedOn,
    this.finishOn,
    this.pagesAtStart,
  });

  final int pagesPerDay;
  final DateTime startedOn;

  /// When the user gave the app a finish date, the date the user picked. The pages a day
  /// above are what that date works out to, so the two can never disagree.
  final DateTime? finishOn;

  /// How many mushaf pages were left when the plan was made. Null when the user
  /// picked pages a day instead of a date.
  final int? pagesAtStart;

  int get daysLeft {
    final end = finishOn;
    if (end == null) return 0;
    final today = DateTime.now();
    final d = DateTime(end.year, end.month, end.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    return d < 0 ? 0 : d;
  }

  Map<String, dynamic> toJson() => {
        'pagesPerDay': pagesPerDay,
        'startedOn': startedOn.toIso8601String(),
        if (finishOn != null) 'finishOn': finishOn!.toIso8601String(),
        if (pagesAtStart != null) 'pagesAtStart': pagesAtStart,
      };

  static WirdPlan? fromJson(Map<String, dynamic> json) {
    final pages = json['pagesPerDay'] as int?;
    final started = DateTime.tryParse(json['startedOn'] as String? ?? '');
    if (pages == null || started == null || pages <= 0) return null;
    return WirdPlan(
      pagesPerDay: pages,
      startedOn: started,
      finishOn: DateTime.tryParse(json['finishOn'] as String? ?? ''),
      pagesAtStart: json['pagesAtStart'] as int?,
    );
  }
}

/// The order of the day is fixed and visible rather than inferred from what the user
/// happened to open. Each step is one thing the user can finish.
class WirdStep {
  const WirdStep({
    required this.key,
    required this.title,
    required this.icon,
    required this.detail,
    required this.route,
  });

  final String key;
  final String title;
  final AppIcon icon;
  final String detail;
  final String route;
}

const wirdSteps = <WirdStep>[
  WirdStep(
    key: 'morning',
    title: 'أذكار الصباح',
    icon: AppIcon.sun,
    detail: 'بعد الفجر',
    route: '/adhkar',
  ),
  WirdStep(
    key: 'quran',
    title: 'ورد القرآن',
    icon: AppIcon.quran,
    detail: 'صفحات اليوم',
    route: '/mushaf',
  ),
  WirdStep(
    key: 'evening',
    title: 'أذكار المساء',
    icon: AppIcon.moon,
    detail: 'بعد العصر',
    route: '/adhkar',
  ),
  WirdStep(
    key: 'tasbeeh',
    title: 'التسبيح',
    icon: AppIcon.tasbeeh,
    detail: '٣٣ مرة',
    route: '/tasbeeh',
  ),
];

class WirdState {
  const WirdState({this.plan, this.day = const {}, this.pagesDoneToday = 0});

  final WirdPlan? plan;
  final Map<String, bool> day;
  final int pagesDoneToday;

  bool get configured => plan != null;
  bool isDone(String key) => day[key] ?? false;
  int get doneCount => wirdSteps.where((s) => isDone(s.key)).length;
  int get pagesTarget => plan?.pagesPerDay ?? 0;
  int get pagesLeft =>
      pagesTarget - pagesDoneToday < 0 ? 0 : pagesTarget - pagesDoneToday;

  WirdStep? get nextStep {
    for (final s in wirdSteps) {
      if (!isDone(s.key)) return s;
    }
    return null;
  }

  WirdState copyWith({
    WirdPlan? plan,
    Map<String, bool>? day,
    int? pagesDoneToday,
  }) =>
      WirdState(
        plan: plan ?? this.plan,
        day: day ?? this.day,
        pagesDoneToday: pagesDoneToday ?? this.pagesDoneToday,
      );
}

class WirdController extends StateNotifier<WirdState> {
  WirdController() : super(const WirdState()) {
    _load();
  }

  static const _planKey = 'wird_plan';
  static const _dayKey = 'wird_day';
  static const _pagesKey = 'wird_pages_done';

  String get _today => dayKeyOf(DateTime.now());

  /// The widget shows one line: what comes next. Written on every change so the
  /// home screen never shows a step the user has already finished.
  Future<void> _syncWidget(WirdState s) async {
    final p = await SharedPreferences.getInstance();
    final next = s.nextStep;
    final text = !s.configured
        ? 'ابدأ وردك اليومي'
        : next == null
            ? 'خلصت ورد النهاردة'
            : next.key == 'quran'
                ? 'ورد القرآن — ${arabicDigits(s.pagesLeft)} صفحة'
                : next.title;
    await p.setString('widget_wird', text);
    await p.setString('widget_wird_day', _today);
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    WirdPlan? plan;
    final raw = p.getString(_planKey);
    if (raw != null) {
      try {
        plan = WirdPlan.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {}
    }
    final sameDay = p.getString(_dayKey) == _today;
    final day = <String, bool>{};
    if (sameDay) {
      for (final step in wirdSteps) {
        if (p.getBool('${_dayKey}_${step.key}') ?? false) day[step.key] = true;
      }
    }
    state = WirdState(
      plan: plan,
      day: day,
      pagesDoneToday: sameDay ? (p.getInt(_pagesKey) ?? 0) : 0,
    );
    await _syncWidget(state);
  }

  /// The user gave a finish date: the pages a day come from how much of the mushaf
  /// is left and how many days are left, rounded up so the date is reachable.
  Future<void> setPlanForDate(DateTime finishOn, int pagesLeft) async {
    final today = DateTime.now();
    final days = DateTime(finishOn.year, finishOn.month, finishOn.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    final perDay = days <= 0 ? pagesLeft : (pagesLeft / days).ceil();
    final plan = WirdPlan(
      pagesPerDay: perDay < 1 ? 1 : perDay,
      startedOn: today,
      finishOn: finishOn,
      pagesAtStart: pagesLeft,
    );
    state = state.copyWith(plan: plan);
    final p = await SharedPreferences.getInstance();
    await p.setString(_planKey, jsonEncode(plan.toJson()));
    await _syncWidget(state);
  }

  Future<void> setPlan(int pagesPerDay) async {
    final plan = WirdPlan(pagesPerDay: pagesPerDay, startedOn: DateTime.now());
    state = state.copyWith(plan: plan);
    final p = await SharedPreferences.getInstance();
    await p.setString(_planKey, jsonEncode(plan.toJson()));
    await _syncWidget(state);
  }

  Future<void> complete(String key) async {
    final day = Map<String, bool>.from(state.day)..[key] = true;
    state = state.copyWith(day: day);
    final p = await SharedPreferences.getInstance();
    await p.setString(_dayKey, _today);
    await p.setBool('${_dayKey}_$key', true);
    // The chain only advances on a finished day, not on the first step.
    if (wirdSteps.every((step) => day[step.key] ?? false)) {
      await StreakStore.mark(StreakKind.wird, DateTime.now(), DayState.done);
    }
    await _syncWidget(state);
  }

  Future<void> reopen(String key) async {
    final day = Map<String, bool>.from(state.day)..remove(key);
    state = state.copyWith(day: day);
    final p = await SharedPreferences.getInstance();
    await p.setBool('${_dayKey}_$key', false);
    if (await StreakStore.stateOf(StreakKind.wird, DateTime.now()) ==
        DayState.done) {
      await StreakStore.mark(StreakKind.wird, DateTime.now(), DayState.missed);
    }
    await _syncWidget(state);
  }

  Future<void> addPages(int pages) async {
    final total = state.pagesDoneToday + pages;
    state = state.copyWith(pagesDoneToday: total);
    final p = await SharedPreferences.getInstance();
    await p.setString(_dayKey, _today);
    await p.setInt(_pagesKey, total);
    await _syncWidget(state);
  }
}

final wirdProvider =
    StateNotifierProvider<WirdController, WirdState>((ref) => WirdController());
