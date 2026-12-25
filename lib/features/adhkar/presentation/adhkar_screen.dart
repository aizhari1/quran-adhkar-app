import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/adhkar_prefs.dart';
import '../../sections/presentation/illustrated_tile.dart';

class AdhkarItem {
  final int id;
  final String textArabic;
  final int repetition;
  final String source;
  final String? translation;

  const AdhkarItem({
    required this.id,
    required this.textArabic,
    required this.repetition,
    required this.source,
    this.translation,
  });
}

class AdhkarSection {
  const AdhkarSection(this.title, this.items);
  final String title;
  final List<AdhkarItem> items;
}

/// 0 = morning, 1 = evening, then the remaining categories.
/// The bundle read is given a deadline: a read that never answers must end in
/// something the user can act on rather than a spinner that never stops.
const Duration kAdhkarLoadTimeout = Duration(seconds: 12);

final adhkarSectionsProvider = FutureProvider<List<AdhkarSection>>((ref) async {
  final raw = await rootBundle
      .loadString('assets/adhkar/adhkar.json')
      .timeout(kAdhkarLoadTimeout);
  final j = jsonDecode(raw) as Map<String, dynamic>;
  AdhkarSection section(int n, String title, List<dynamic> raw) =>
      AdhkarSection(title, [
        for (var i = 0; i < raw.length; i++)
          AdhkarItem(
            id: n * 1000 + i,
            textArabic: raw[i][0] as String,
            repetition: raw[i][1] as int,
            source: '',
          ),
      ]);
  final other = j['other'] as List<dynamic>;
  return [
    section(0, 'أذكار الصباح', j['morning'] as List<dynamic>),
    section(1, 'أذكار المساء', j['evening'] as List<dynamic>),
    for (var i = 0; i < other.length; i++)
      section(i + 2, other[i]['title'] as String,
          other[i]['items'] as List<dynamic>),
  ];
});

class AdhkarProgressState {
  final Map<int, int> counts;
  final Set<int> completed;

  const AdhkarProgressState({
    this.counts = const {},
    this.completed = const {},
  });

  AdhkarProgressState copyWith({
    Map<int, int>? counts,
    Set<int>? completed,
  }) {
    return AdhkarProgressState(
      counts: counts ?? this.counts,
      completed: completed ?? this.completed,
    );
  }
}

class AdhkarNotifier extends StateNotifier<AdhkarProgressState> {
  AdhkarNotifier(this._prefs) : super(const AdhkarProgressState()) {
    _load();
    _life = AppLifecycleListener(onResume: _load);
  }

  late final AppLifecycleListener _life;

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  final AdhkarPrefs _prefs;

  Future<void> _load() async {
    final counts = await _prefs.loadCounts();
    final completed = await _prefs.loadCompleted();
    state = AdhkarProgressState(counts: counts, completed: completed);
  }

  Future<void> _persist() async {
    await _prefs.saveCounts(state.counts);
    await _prefs.saveCompleted(state.completed);
  }

  void increment(int itemId, int max) {
    HapticFeedback.lightImpact();
    final current = state.counts[itemId] ?? 0;
    if (current >= max) return;
    final next = current + 1;
    final newCounts = Map<int, int>.from(state.counts)..[itemId] = next;
    final newCompleted = Set<int>.from(state.completed);
    if (next >= max) newCompleted.add(itemId);
    state = state.copyWith(counts: newCounts, completed: newCompleted);
    _persist();
  }

  void resetCategory(List<AdhkarItem> items) {
    final newCounts = Map<int, int>.from(state.counts);
    final newCompleted = Set<int>.from(state.completed);
    for (final item in items) {
      newCounts.remove(item.id);
      newCompleted.remove(item.id);
    }
    state = state.copyWith(counts: newCounts, completed: newCompleted);
    _persist();
  }
}

final adhkarProvider =
    StateNotifierProvider<AdhkarNotifier, AdhkarProgressState>((ref) {
  return AdhkarNotifier(ref.watch(adhkarPrefsProvider));
});

class AdhkarScreen extends ConsumerWidget {
  const AdhkarScreen({super.key, this.requestedSet});
  final String? requestedSet;

  // One family, not six: the greens of the app's own ground with the clay
  // beside them, so the row reads as one set and the icon and the word carry
  // the difference. Every gradient ends dark enough for white text.
  static const _featured = [
    (0, 'الصباح', AppIcon.sun, [Color(0xFF3A5730), Color(0xFF1E3019)]),
    (1, 'المساء', AppIcon.moon, [Color(0xFF2C4527), Color(0xFF16200F)]),
    (2, 'النوم', AppIcon.sleep, [Color(0xFF233A20), Color(0xFF101A0D)]),
    (
      27,
      'بعد الصلاة',
      AppIcon.mosqueDoor,
      [Color(0xFF33502C), Color(0xFF1A2A15)]
    ),
    (
      3,
      'الاستيقاظ',
      AppIcon.sunrise,
      [Color(0xFF7A4E30), Color(0xFF2C1D13)]
    ),
    (96, 'السفر', AppIcon.travel, [Color(0xFF8A5836), Color(0xFF2E1E15)]),
  ];

  void _open(BuildContext context, AdhkarSection section) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => AdhkarSectionPage(section)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(adhkarSectionsProvider);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: sections.when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, __) => Scaffold(
            body: _AdhkarLoadFailed(
                onRetry: () => ref.invalidate(adhkarSectionsProvider))),
        data: (list) {
          final i = switch (requestedSet) {
            'morning' => 0,
            'evening' => 1,
            _ => null
          };
          if (i != null && i < list.length)
            return AdhkarSectionPage(list[i], returnToIndex: true);
          final featured = _featured.where((x) => x.$1 < list.length).toList();
          return Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              title: Text('الأذكار',
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
            ),
            body: CustomScrollView(slivers: [
              SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: Material(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(22),
                      child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => context.push('/adhkarsearch'),
                          child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              child: Row(children: [
                                AppIconView(AppIcon.search,
                                    size: 20, color: AppColors.mutedGold),
                                const SizedBox(width: 12),
                                Text('ابحث في الأبواب والأذكار',
                                    style: TextStyle(
                                        color: AppColors.textSecondary))
                              ]))),
                    ),
                  )),
              SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisExtent: 94,
                            crossAxisSpacing: 9,
                            mainAxisSpacing: 9),
                    itemCount: featured.length,
                    itemBuilder: (context, i) {
                      final (category, title, icon, colors) = featured[i];
                      return IllustratedTile(
                          title: title,
                          icon: icon,
                          colors: colors,
                          onTap: () => _open(context, list[category]));
                    },
                  )),
              SliverPadding(
                  padding: const EdgeInsets.fromLTRB(19, 0, 19, 9),
                  sliver: SliverToBoxAdapter(
                    child: Text('جميع الأبواب',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: AppColors.mutedGold)),
                  )),
              SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  sliver: SliverList.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppColors.glassFill,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(color: AppColors.glassBorder)),
                        child: ListTile(
                          onTap: () => _open(context, list[i]),
                          leading: CircleAvatar(
                              radius: 16,
                              backgroundColor:
                                  AppColors.mutedGold.withOpacity(.13),
                              child: Text(arabicDigits(i + 1),
                                  style: TextStyle(
                                      color: AppColors.mutedGold,
                                      fontSize: 12))),
                          title: Text(list[i].title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: Icon(Icons.chevron_right,
                              color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  )),
            ]),
          );
        },
      ),
    );
  }
}

class AdhkarSectionPage extends ConsumerStatefulWidget {
  const AdhkarSectionPage(this.section,
      {super.key, this.returnToIndex = false});
  final bool returnToIndex;
  final AdhkarSection section;

  @override
  ConsumerState<AdhkarSectionPage> createState() => _AdhkarSectionPageState();
}

class _AdhkarSectionPageState extends ConsumerState<AdhkarSectionPage> {
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _keys = {};

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// A dhikr that has just been finished hands over to the next one: a smooth
  /// scroll to the card below, never a jump. Nothing happens when the user is not on
  /// this screen — the route check is the guard, because a reminder or a
  /// background rebuild must not move a list the user cannot see.
  Future<void> _advanceFrom(int index) async {
    if (!mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final items = widget.section.items;
    if (index + 1 >= items.length) return;
    final key = _keys[items[index + 1].id];
    final contextBelow = key?.currentContext;
    if (contextBelow != null) {
      await Scrollable.ensureVisible(
        contextBelow,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
        alignment: 0.06,
      );
      return;
    }
    // The next card is not built yet (a long list builds lazily), so the list
    // is moved by roughly one card and the builder makes it on the way.
    if (!_scroll.hasClients) return;
    final target = (_scroll.offset + 280)
        .clamp(_scroll.position.minScrollExtent, _scroll.position.maxScrollExtent);
    await _scroll.animateTo(target,
        duration: const Duration(milliseconds: 520), curve: Curves.easeInOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(adhkarProvider.notifier);
    final items = widget.section.items;
    return Scaffold(
      appBar: AppBar(
          leading: widget.returnToIndex
              ? BackButton(onPressed: () => context.go('/adhkar'))
              : null,
          title: Text(widget.section.title),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => notifier.resetCategory(items),
            ),
          ]),
      body: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (_, i) => _AdhkarCard(
          key: _keys.putIfAbsent(items[i].id, () => GlobalKey()),
          item: items[i],
          onCompleted: () => _advanceFrom(i),
        ),
      ),
    );
  }
}

class AdhkarItemScreen extends ConsumerWidget {
  const AdhkarItemScreen({super.key, required this.itemId});
  final int? itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/adhkar');
            }
          }),
          title: const Text('الذكر'),
        ),
        body: ref.watch(adhkarSectionsProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => _AdhkarLoadFailed(
                  onRetry: () => ref.invalidate(adhkarSectionsProvider)),
              data: (sections) {
                for (final section in sections) {
                  for (final item in section.items) {
                    if (item.id != itemId) continue;
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                              start: 4, bottom: 10),
                          child: Text(section.title,
                              style: TextStyle(color: AppColors.mutedGold)),
                        ),
                        _AdhkarCard(key: ValueKey(item.id), item: item),
                      ],
                    );
                  }
                }
                return const Center(child: Text('الذكر مش موجود'));
              },
            ),
      );
}

class _AdhkarCard extends ConsumerWidget {
  const _AdhkarCard({super.key, required this.item, this.onCompleted});
  final AdhkarItem item;

  /// Called the moment this dhikr's count reaches its target, and only then:
  /// a reset or a restored count does not fire it.
  final VoidCallback? onCompleted;

  Future<void> _remind(BuildContext context) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('التذكير متاح على الموبايل')));
      return;
    }
    final service = NotificationService();
    try {
      final current = await service.itemReminderTime(item.id);
      if (!context.mounted) return;
      if (current != null) {
        final change = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('تذكير يومي'),
            content: Text('الوقت الحالي: ${arabicDigits(current.format(ctx))}'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('إلغاء التذكير')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('غيّر الوقت')),
            ],
          ),
        );
        if (change == null || !context.mounted) return;
        if (!change) {
          await service.setItemReminder(item.id, item.textArabic, null);
          if (context.mounted)
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('اتلغى التذكير')));
          return;
        }
      }
      final picked = await showTimePicker(
          context: context,
          initialTime: current ?? const TimeOfDay(hour: 9, minute: 0));
      if (picked == null || !context.mounted) return;
      if (!await service.requestPermission()) {
        if (context.mounted)
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('اسمح بالإشعارات عشان التذكير يشتغل')));
        return;
      }
      await service.setItemReminder(item.id, item.textArabic, picked);
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'هتفكّرك كل يوم حوالي ${arabicDigits(picked.format(context))}')));
    } catch (_) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('مقدرناش نحفظ التذكير')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Fires on the count reaching its target, not on every rebuild: the
    // listener sees the false-to-true edge of this dhikr's completion.
    ref.listen<bool>(
      adhkarProvider.select((p) => p.completed.contains(item.id)),
      (previous, next) {
        if (next && previous != true) onCompleted?.call();
      },
    );
    final progress = ref.watch(adhkarProvider);
    final done = progress.completed.contains(item.id);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ref
            .read(adhkarProvider.notifier)
            .increment(item.id, item.repetition),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(children: [
            Text(item.textArabic,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: 22,
                    height: 1.8,
                    color: AppColors.textPrimary)),
            const Divider(height: 16),
            Row(children: [
              if (done)
                Icon(Icons.check_circle, color: AppColors.mutedGold)
              else
                Text(
                    '${arabicDigits(progress.counts[item.id] ?? 0)} من ${arabicDigits(item.repetition)}',
                    style: TextStyle(
                        fontSize: 13, color: AppColors.textSecondary)),
              const Spacer(),
              TextButton.icon(
                style:
                    TextButton.styleFrom(foregroundColor: AppColors.mutedGold),
                onPressed: () => _remind(context),
                icon: const Icon(Icons.notifications_none, size: 19),
                label: const Text('تذكير'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Shown when the adhkar cannot be read: what happened, and the one action that
/// can fix it. Never a spinner that never stops.
class _AdhkarLoadFailed extends StatelessWidget {
  const _AdhkarLoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'مقدرتش أفتح الأذكار',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 16,
                    color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'جرّب تفتحها تاني. لو المشكلة فضلت، اقفل التطبيق وافتحه من الأول.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12.5,
                    height: 1.7,
                    color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.deepEmerald,
                    foregroundColor: AppColors.cream),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
}
