import 'package:flutter/material.dart';
import '../../../core/theme/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../progress/data/streak_store.dart';
import '../data/tasbeeh_prefs.dart';

class TasbeehState {
  final String name;
  final String nameArabic;
  final int count;
  final int target;

  const TasbeehState({
    required this.name,
    required this.nameArabic,
    this.count = 0,
    this.target = 33,
  });

  TasbeehState copyWith({int? count, int? target}) {
    return TasbeehState(
      name: name,
      nameArabic: nameArabic,
      count: count ?? this.count,
      target: target ?? this.target,
    );
  }
}

final tasbeehProvider = StateNotifierProvider<TasbeehNotifier, TasbeehState>((ref) {
  return TasbeehNotifier(ref.watch(tasbeehPrefsProvider));
});

class TasbeehNotifier extends StateNotifier<TasbeehState> {
  TasbeehNotifier(this._prefs)
      : super(const TasbeehState(
          name: 'Subhan Allah',
          nameArabic: 'سُبْحَانَ ٱللَّهِ',
        )) {
    _load();
  }

  final TasbeehPrefs _prefs;

  Future<void> _load() async {
    final s = await _prefs.load();
    if (s != null) {
      state = TasbeehState(
        name: s.name,
        nameArabic: s.nameArabic,
        count: s.count,
        target: s.target,
      );
    }
  }

  Future<void> _persist() async {
    await _prefs.save(TasbeehSnapshot(
      name: state.name,
      nameArabic: state.nameArabic,
      count: state.count,
      target: state.target,
    ));
  }

  void increment() {
    HapticFeedback.lightImpact();
    state = state.copyWith(count: state.count + 1);
    _persist();
    // The day counts once the chosen count is reached, which is the only
    // moment the user has actually finished what they set out to do.
    if (state.target > 0 && state.count >= state.target) {
      StreakStore.mark(StreakKind.tasbeeh, DateTime.now(), DayState.done);
    }
  }

  void reset() {
    state = state.copyWith(count: 0);
    _persist();
  }

  void setDhikr(String name, String arabic, {int target = 33}) {
    state = TasbeehState(name: name, nameArabic: arabic, target: target);
    _persist();
  }
}

class TasbeehScreen extends ConsumerWidget {
  const TasbeehScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tasbeehProvider);
    final notifier = ref.read(tasbeehProvider.notifier);
    final progress = state.target > 0 ? (state.count == 0 ? 0 : (state.count - 1) % state.target + 1) / state.target : 0.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('التسبيح'),
        actions: [
          IconButton(
            icon: AppIconView(AppIcon.reset,
                size: 22, color: AppColors.textPrimary, strokeWidth: 1.6),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('تصفير العدّاد؟'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لا')),
                    TextButton(
                      onPressed: () {
                        notifier.reset();
                        Navigator.pop(ctx);
                      },
                      child: const Text('نعم'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _DhikrChip(
                    label: 'سبحان الله',
                    selected: state.nameArabic.contains('سُبْحَان'),
                    onTap: () => notifier.setDhikr('Subhan Allah', 'سُبْحَانَ ٱللَّهِ'),
                  ),
                  _DhikrChip(
                    label: 'الحمد لله',
                    selected: state.nameArabic.contains('ٱلْحَمْد'),
                    onTap: () => notifier.setDhikr('Alhamdulillah', 'ٱلْحَمْدُ لِلَّهِ'),
                  ),
                  _DhikrChip(
                    label: 'الله أكبر',
                    selected: state.nameArabic.contains('أَكْبَر'),
                    onTap: () => notifier.setDhikr('Allahu Akbar', 'ٱللَّهُ أَكْبَرُ'),
                  ),
                  _DhikrChip(
                    label: 'أستغفر الله',
                    selected: state.nameArabic.contains('أَسْتَغْفِر'),
                    onTap: () => notifier.setDhikr('Astaghfirullah', 'أَسْتَغْفِرُ ٱللَّهَ', target: 100),
                  ),
                ],
              ),
            ),
            const Spacer(),
            // Before the first tap the circle itself carries the dhikr, so the
            // line above it would say the same thing twice. It comes back as
            // soon as there is a count to show.
            // Kept in the layout even when it is invisible, so the circle does
            // not jump up and down as the counter starts and resets.
            Text(
              state.nameArabic,
              style: TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: 34,
                color: state.count > 0
                    ? AppColors.textPrimary
                    : Colors.transparent,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const SizedBox(height: 36),
            GestureDetector(
              onTap: notifier.increment,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cardDark,
                  border: Border.all(color: AppColors.sand, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.deepEmerald.withOpacity(0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 200,
                      height: 200,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 6,
                        backgroundColor: AppColors.sand,
                        valueColor:
                            AlwaysStoppedAnimation(AppColors.deepEmerald),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Zero shows as a single dot in Arabic-Indic digits, so
                        // an empty counter puts the dhikr in the middle instead
                        // of a mark that reads as a bullet.
                        if (state.count == 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: Text(
                              state.nameArabic,
                              style: TextStyle(
                                fontFamily: 'ScheherazadeNew',
                                fontSize: 26,
                                height: 1.5,
                                color: AppColors.deepEmerald,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else
                          Text(
                            arabicDigits(state.count),
                            style: TextStyle(
                              fontFamily: 'NotoNaskhArabic',
                              fontSize: 64,
                              fontWeight: FontWeight.w900,
                              color: AppColors.deepEmerald,
                            ),
                          ),
                        Text(
                          '${arabicDigits(state.count)} من ${arabicDigits(state.target)}',
                          style: TextStyle(
                              fontSize: 15, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'اضغط الدائرة للتسبيح',
              style: TextStyle(
                  color: AppColors.textSecondary.withOpacity(0.75), fontSize: 13),
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }
}

class _DhikrChip extends StatelessWidget {
  const _DhikrChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontFamily: 'NotoNaskhArabic', fontSize: 14)),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.deepEmerald.withOpacity(0.12),
        checkmarkColor: AppColors.deepEmerald,
        backgroundColor: AppColors.cardDark,
        side: BorderSide(
          color: selected ? AppColors.deepEmerald : AppColors.sand,
        ),
      ),
    );
  }
}
