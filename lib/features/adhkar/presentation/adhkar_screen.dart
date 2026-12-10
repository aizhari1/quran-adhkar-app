import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../data/adhkar_prefs.dart';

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
final adhkarSectionsProvider = FutureProvider<List<AdhkarSection>>((ref) async {
  final j = jsonDecode(await rootBundle.loadString('assets/adhkar/adhkar.json'))
      as Map<String, dynamic>;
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
  const AdhkarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(adhkarSectionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
      body: sections.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('تعذر تحميل الأذكار')),
        data: (list) => GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, childAspectRatio: 1.25),
          itemCount: list.length,
          itemBuilder: (context, i) => Card(
            margin: const EdgeInsets.all(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => _SectionPage(list[i]))),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                        i == 0
                            ? Icons.wb_sunny
                            : i == 1
                                ? Icons.nights_stay
                                : Icons.auto_awesome,
                        color: AppColors.mutedGold),
                    const SizedBox(height: 8),
                    Text(list[i].title,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionPage extends ConsumerWidget {
  const _SectionPage(this.section);
  final AdhkarSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(adhkarProvider);
    final notifier = ref.read(adhkarProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(section.title), actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () => notifier.resetCategory(section.items),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final item in section.items)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => notifier.increment(item.id, item.repetition),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Text(item.textArabic,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                            fontFamily: 'ScheherazadeNew',
                            fontSize: 22,
                            height: 1.8)),
                    const SizedBox(height: 10),
                    progress.completed.contains(item.id)
                        ? const Icon(Icons.check_circle,
                            color: AppColors.mutedGold)
                        : Text(
                            '${progress.counts[item.id] ?? 0} / ${item.repetition}'),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
