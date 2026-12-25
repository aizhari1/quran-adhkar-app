import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/notifications/notification_service.dart';
import '../data/khatma_prefs.dart';

class KhatmaPlan {
  final String id;
  final String name;
  final int totalDays;
  final DateTime startDate;
  final int completedPages;
  final int totalPages;
  final bool isActive;
  final String? lastWirdDay;
  final List<String> wirdDays;
  final DateTime? trackedSince;
  int? get missedDays {
    final start = trackedSince;
    if (start == null) return null;
    final now = DateTime.now();
    final days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(start.year, start.month, start.day))
        .inDays;
    if (days <= 0) return 0;
    final completedBeforeToday = wirdDays.where((d) => d != dayKey(now)).length;
    return (days - completedBeforeToday).clamp(0, days);
  }

  static String dayKey(DateTime date) =>
      '${date.year}-${date.month}-${date.day}';
  bool get wirdDoneToday => lastWirdDay == dayKey(DateTime.now());
  int get nextStart => (completedPages + 1).clamp(1, totalPages);
  int get nextEnd => (completedPages + pagesPerDay).clamp(1, totalPages);
  DateTime get targetDate =>
      DateTime(startDate.year, startDate.month, startDate.day + totalDays - 1);

  const KhatmaPlan({
    required this.id,
    required this.name,
    required this.totalDays,
    required this.startDate,
    this.completedPages = 0,
    this.totalPages = 604,
    this.isActive = true,
    this.lastWirdDay,
    this.wirdDays = const [],
    this.trackedSince,
  });

  int get remainingPages => (totalPages - completedPages).clamp(0, totalPages);
  double get progress => totalPages == 0 ? 0 : completedPages / totalPages;
  int get pagesPerDay => (totalPages / totalDays).ceil();
}

class KhatmaState {
  final List<KhatmaPlan> plans;

  /// The name of a khatma that has just been finished, so the screen can mark
  /// the moment once instead of on every rebuild.
  final String? justFinished;

  const KhatmaState({this.plans = const [], this.justFinished});
  KhatmaState copyWith({List<KhatmaPlan>? plans, String? justFinished}) =>
      KhatmaState(
          plans: plans ?? this.plans,
          justFinished: justFinished ?? this.justFinished);
}

class KhatmaNotifier extends StateNotifier<KhatmaState> {
  KhatmaNotifier(this._prefs) : super(const KhatmaState()) {
    _load();
  }

  final KhatmaPrefs _prefs;

  Future<void> _load() async {
    final raw = await _prefs.load();
    final plans = raw
        .map((m) => KhatmaPlan(
              id: m['id'] as String,
              name: m['name'] as String,
              totalDays: m['totalDays'] as int,
              startDate: DateTime.parse(m['startDate'] as String),
              completedPages: m['completedPages'] as int? ?? 0,
              totalPages: m['totalPages'] as int? ?? 604,
              isActive: m['isActive'] as bool? ?? true,
              lastWirdDay: m['lastWirdDay'] as String?,
              trackedSince:
                  DateTime.tryParse(m['trackedSince'] as String? ?? ''),
              wirdDays:
                  (m['wirdDays'] as List?)?.whereType<String>().toList() ??
                      const [],
            ))
        .toList();
    state = KhatmaState(plans: plans);
  }

  Future<void> _persist() async {
    final list = state.plans
        .map((p) => {
              'id': p.id,
              'name': p.name,
              'totalDays': p.totalDays,
              'startDate': p.startDate.toIso8601String(),
              'completedPages': p.completedPages,
              'totalPages': p.totalPages,
              'isActive': p.isActive,
              'lastWirdDay': p.lastWirdDay,
              'trackedSince': p.trackedSince?.toIso8601String(),
              'wirdDays': p.wirdDays,
            })
        .toList();
    await _prefs.save(list);
  }

  void addPlan({required String name, required int totalDays}) {
    final plan = KhatmaPlan(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      totalDays: totalDays,
      startDate: DateTime.now(),
    );
    state = state.copyWith(plans: [...state.plans, plan]);
    _persist();
  }

  void markPagesRead(String id, int pages, {bool finishWird = false}) {
    final before = state.plans.where((p) => p.id == id).firstOrNull;
    state = state.copyWith(
      plans: state.plans.map((p) {
        if (p.id != id) return p;
        final newCompleted = (p.completedPages + pages).clamp(0, p.totalPages);
        return KhatmaPlan(
          id: p.id,
          name: p.name,
          totalDays: p.totalDays,
          startDate: p.startDate,
          completedPages: newCompleted,
          totalPages: p.totalPages,
          isActive: newCompleted < p.totalPages,
          trackedSince: p.trackedSince ?? (finishWird ? DateTime.now() : null),
          wirdDays: finishWird
              ? {...p.wirdDays, KhatmaPlan.dayKey(DateTime.now())}.toList()
              : p.wirdDays,
          lastWirdDay:
              finishWird ? KhatmaPlan.dayKey(DateTime.now()) : p.lastWirdDay,
        );
      }).toList(),
    );
    _persist();
    final after = state.plans.where((p) => p.id == id).firstOrNull;
    // The milestone is the moment it crosses the last page, once.
    if (before != null &&
        after != null &&
        before.completedPages < before.totalPages &&
        after.completedPages >= after.totalPages) {
      _prefs.addHistory({
        'name': after.name,
        'pages': after.totalPages,
        'finishedAt': DateTime.now().toIso8601String(),
      });
      state = state.copyWith(justFinished: after.name);
    }
  }

  void clearJustFinished() {
    state = state.copyWith(justFinished: null);
  }

  void deletePlan(String id) {
    state = state.copyWith(
      plans: state.plans.where((p) => p.id != id).toList(),
    );
    _persist();
  }

  void editPlan(String id, String name, int totalDays) {
    if (totalDays < 1 || name.trim().isEmpty) return;
    state = state.copyWith(plans: [
      for (final p in state.plans)
        if (p.id != id)
          p
        else
          KhatmaPlan(
              id: p.id,
              name: name.trim(),
              totalDays: totalDays,
              startDate: p.startDate,
              completedPages: p.completedPages,
              totalPages: p.totalPages,
              isActive: p.isActive,
              lastWirdDay: p.lastWirdDay,
              trackedSince: p.trackedSince,
              wirdDays: p.wirdDays)
    ]);
    _persist();
  }

  bool completeWird(String id, {required int expectedStart}) {
    final plan = state.plans.where((p) => p.id == id && p.isActive).firstOrNull;
    if (plan == null || plan.wirdDoneToday || plan.nextStart != expectedStart)
      return false;
    markPagesRead(id, plan.nextEnd - plan.nextStart + 1, finishWird: true);
    return true;
  }
}

final khatmaProvider =
    StateNotifierProvider<KhatmaNotifier, KhatmaState>((ref) {
  return KhatmaNotifier(ref.watch(khatmaPrefsProvider));
});

class KhatmaScreen extends ConsumerWidget {
  const KhatmaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(khatmaProvider);
    final notifier = ref.read(khatmaProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('الختمة')),
      body: state.plans.isEmpty
          ? _EmptyState(onCreate: () => _showCreateDialog(context, notifier))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (state.justFinished != null)
                  _FinishedCard(
                    name: state.justFinished!,
                    onClose: notifier.clearJustFinished,
                  ),
                const _KhatmaReminderCard(),
                const SizedBox(height: 12),
                ...state.plans.map((plan) => _KhatmaCard(
                      plan: plan,
                      onAddPages: (pages) =>
                          notifier.markPagesRead(plan.id, pages),
                      onDelete: () => notifier.deletePlan(plan.id),
                    )),
                const _PastKhatmas(),
              ],
            ),
      // The empty state already carries the «ختمة جديدة» button, so the
      // floating one would be the same action twice on one screen.
      floatingActionButton: state.plans.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showCreateDialog(context, notifier),
              backgroundColor: AppColors.mutedGold,
              foregroundColor: AppColors.deepEmerald,
              icon: AppIconView(AppIcon.plus,
                  size: 20, color: AppColors.deepEmerald, strokeWidth: 1.8),
              label: const Text('ختمة جديدة'),
            ),
    );
  }

  void _showCreateDialog(BuildContext context, KhatmaNotifier notifier) =>
      showPlanEditor(context, notifier);

  static Future<void> showPlanEditor(
      BuildContext context, KhatmaNotifier notifier,
      {KhatmaPlan? plan}) async {
    final nameController =
        TextEditingController(text: plan?.name ?? 'ختمة جديدة');
    int selectedDays = plan?.totalDays ?? 30;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                plan == null ? 'إنشاء ختمة' : 'تعديل الختمة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'الاسم',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const Text('المدة',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [7, 15, 30, 60]
                    .map((d) => ChoiceChip(
                          label: Text('${arabicDigits(d)} يوم'),
                          selected: selectedDays == d,
                          onSelected: (_) =>
                              setModalState(() => selectedDays = d),
                          selectedColor:
                              AppColors.mutedGoldLight.withOpacity(0.15),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              Text(
                'حوالي ${arabicDigits((604 / selectedDays).ceil())} صفحة يوميًا',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  if (plan == null) {
                    notifier.addPlan(
                        name: name.isEmpty ? 'ختمة' : name,
                        totalDays: selectedDays);
                  } else {
                    notifier.editPlan(
                        plan.id, name.isEmpty ? plan.name : name, selectedDays);
                  }
                  Navigator.pop(ctx);
                },
                child: Text(plan == null ? 'إنشاء' : 'حفظ التعديل'),
              ),
            ],
          ),
        ),
      ),
    );
    // The exit animation may still paint the field after the route result.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    nameController.dispose();
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.flag_outlined, size: 64, color: AppColors.mutedGold),
            const SizedBox(height: 16),
            const Text(
              'لا توجد ختمة بعد',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'أنشئ خطة لقراءة القرآن في 7 أو 15 أو 30 أو 60 يوماً',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onCreate,
              icon: AppIconView(AppIcon.plus,
                  size: 20, color: Colors.white, strokeWidth: 1.8),
              label: const Text('ختمة جديدة'),
            ),
          ],
        ),
      ),
    );
  }
}

class _KhatmaCard extends StatelessWidget {
  const _KhatmaCard({
    required this.plan,
    required this.onAddPages,
    required this.onDelete,
  });
  final KhatmaPlan plan;
  final void Function(int pages) onAddPages;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    plan.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: onDelete,
                  color: AppColors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: plan.progress,
                minHeight: 8,
                backgroundColor: AppColors.borderLight,
                valueColor:
                    AlwaysStoppedAnimation(AppColors.mutedGold),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${plan.completedPages} / ${plan.totalPages} صفحة',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  '${(plan.progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGoldLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${plan.pagesPerDay} صفحة/يوم • ${plan.totalDays} يوم • متبقي ${plan.remainingPages}',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onAddPages(plan.pagesPerDay),
                    child: Text('+ ${plan.pagesPerDay} صفحة'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => onAddPages(1),
                    child: const Text('+1 صفحة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown the moment the last page is marked: the khatma is done, and the only
/// thing left is to say so.
class _FinishedCard extends StatelessWidget {
  const _FinishedCard({required this.name, required this.onClose});

  final String name;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.deepEmerald.withOpacity(0.9),
            AppColors.deepEmeraldDark.withOpacity(0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.mutedGold.withOpacity(0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 16, color: AppColors.mutedGold),
              const SizedBox(width: 8),
              Text('تمّت الختمة',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.cream)),
            ],
          ),
          const SizedBox(height: 6),
          Text('$name — خلصت آخر صفحة. اللهم تقبّل.',
              style:
                  TextStyle(fontSize: 13, height: 1.8, color: AppColors.cream)),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onClose,
              child: Text('الحمد لله',
                  style: TextStyle(color: AppColors.mutedGoldLight)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every khatma that was finished, with the day it was finished. It is the
/// record of years of reading, which is the part people forget.
class _PastKhatmas extends ConsumerWidget {
  const _PastKhatmas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: ref.read(khatmaPrefsProvider).loadHistory(),
      builder: (context, snapshot) {
        final list = snapshot.data ?? const [];
        if (list.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.glassBorder)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ختماتك السابقة',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              for (final entry in list.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 16, color: AppColors.mutedGold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry['name'] as String? ?? 'ختمة',
                          style: TextStyle(
                              fontSize: 13.5, color: AppColors.textPrimary),
                        ),
                      ),
                      Text(_date(entry['finishedAt'] as String?),
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static String _date(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    if (d == null) return '';
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/'
        '${d.day.toString().padLeft(2, '0')}';
  }
}

/// «تذكير الورد»: one reminder a day at a time the user picks, opening the khatma.
/// The time lives in the same store the notification service writes, so the
/// switch and the scheduled alarm can never disagree.
class _KhatmaReminderCard extends StatefulWidget {
  const _KhatmaReminderCard();

  @override
  State<_KhatmaReminderCard> createState() => _KhatmaReminderCardState();
}

class _KhatmaReminderCardState extends State<_KhatmaReminderCard> {
  final _service = NotificationService();
  TimeOfDay? _time;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final time = await _service.khatmaReminderTime();
    if (mounted) setState(() => _time = time);
  }

  Future<void> _toggle(bool on) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!on) {
        await _service.cancelKhatmaDaily();
        if (mounted) setState(() => _time = null);
        return;
      }
      if (!await _service.requestPermission()) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('الإشعارات مقفولة للتطبيق — افتحها من إعدادات الموبايل')));
        return;
      }
      final picked = await showTimePicker(
        context: context,
        initialTime: _time ?? const TimeOfDay(hour: 20, minute: 0),
        helpText: 'وقت تذكير الورد',
      );
      if (picked == null) return;
      await _service.scheduleKhatmaDaily(
          hour: picked.hour, minute: picked.minute);
      if (mounted) setState(() => _time = picked);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = _time != null;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: Row(
        children: [
          AppIconView(AppIcon.calendar,
              size: 20, color: AppColors.mutedGold, strokeWidth: 1.6),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('تذكير الورد',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                Text(
                  on
                      ? 'كل يوم الساعة ${_clock(_time!)}'
                      : 'إشعار واحد في اليوم يفتح الختمة',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Switch(
            value: on,
            activeColor: AppColors.deepEmerald,
            onChanged: _busy ? null : _toggle,
          ),
        ],
      ),
    );
  }

  /// 20:00 as «٨:٠٠ م», the way the rest of the app writes a time.
  static String _clock(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final suffix = t.period == DayPeriod.am ? 'ص' : 'م';
    return '${arabicDigits(hour)}:${arabicDigits(t.minute).padLeft(2, '٠')} $suffix';
  }
}
