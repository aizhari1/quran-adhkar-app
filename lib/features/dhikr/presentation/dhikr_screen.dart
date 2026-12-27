import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/back_text_button.dart';
import '../../../core/widgets/gap_ring.dart';
import '../data/dhikr_repository.dart';

/// الاستغفار والذكر: one dhikr at a time, counted by tapping the ring.
///
/// The words are a narration's own, the number is the narration's number, and
/// the count lives in the same store the home-screen widget writes to, so the
/// two never disagree.
class DhikrScreen extends ConsumerStatefulWidget {
  const DhikrScreen({super.key});

  @override
  ConsumerState<DhikrScreen> createState() => _DhikrScreenState();
}

class _DhikrScreenState extends ConsumerState<DhikrScreen>
    with WidgetsBindingObserver {
  List<DhikrEntry>? _entries;
  DhikrState? _state;

  /// Set when the words could not be read. The screen says so and offers a
  /// retry, because a spinner that never stops tells the user nothing.
  bool _failed = false;
  double _pulse = 1;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reloadFromStore);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final builtIn = await ref.read(dhikrEntriesProvider.future);
      final custom = await ref.read(customDhikrStoreProvider).load();
      final entries = [...builtIn, ...custom];
      final state = await ref.read(dhikrStoreProvider).load(entries);
      if (mounted) {
        setState(() {
          _entries = entries;
          _state = state;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Anything written by hand, with the number to reach.
  Future<void> _addCustom() async {
    final made = await showDialog<({String text, int target})>(
      context: context,
      builder: (_) => const _DhikrEditor(),
    );
    if (made == null || !mounted) return;
    final entry = await ref
        .read(customDhikrStoreProvider)
        .add(text: made.text, target: made.target);
    final builtIn = await ref.read(dhikrEntriesProvider.future);
    final custom = await ref.read(customDhikrStoreProvider).load();
    final state = await ref.read(dhikrStoreProvider).select(entry);
    if (!mounted) return;
    setState(() {
      _entries = [...builtIn, ...custom];
      _state = state;
    });
  }

  Future<void> _editCustom(DhikrEntry entry) async {
    final made = await showDialog<({String text, int target})>(
      context: context,
      builder: (_) => _DhikrEditor(text: entry.text, target: entry.target),
    );
    if (made == null || !mounted) return;
    final updated = await ref
        .read(customDhikrStoreProvider)
        .update(entry.id, text: made.text, target: made.target);
    final builtIn = await ref.read(dhikrEntriesProvider.future);
    final custom = await ref.read(customDhikrStoreProvider).load();
    final state = await ref.read(dhikrStoreProvider).select(updated);
    if (!mounted) return;
    setState(() {
      _entries = [...builtIn, ...custom];
      _state = state;
    });
  }

  Future<void> _deleteCustom(DhikrEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تمسح الذكر ده؟'),
        content: Text('«${entry.short}» هيتشال من اللستة، وعدّاده بيروح معاه.',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily, height: 1.7)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('رجوع')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('امسح')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(customDhikrStoreProvider).remove(entry.id);
    final builtIn = await ref.read(dhikrEntriesProvider.future);
    final custom = await ref.read(customDhikrStoreProvider).load();
    final entries = [...builtIn, ...custom];
    final state = await ref.read(dhikrStoreProvider).select(entries.first);
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _state = state;
    });
  }

  void _retry() {
    setState(() => _failed = false);
    ref.invalidate(dhikrEntriesProvider);
    _load();
  }

  /// The widget can change the count while the app is in the background.
  Future<void> _reloadFromStore() async {
    final entries = _entries;
    if (entries == null) return;
    final state = await ref.read(dhikrStoreProvider).load(entries);
    if (mounted) setState(() => _state = state);
  }

  Future<void> _select(DhikrEntry entry) async {
    final state = await ref.read(dhikrStoreProvider).select(entry);
    if (mounted) setState(() => _state = state);
  }

  Future<void> _tap() async {
    final state = _state;
    if (state == null) return;
    if (state.count >= state.target) {
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() => _pulse = .94);
    Timer(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _pulse = 1);
    });
    HapticFeedback.selectionClick();
    final next = await ref.read(dhikrStoreProvider).bump(state, 1);
    if (mounted) setState(() => _state = next);
  }

  Future<void> _reset() async {
    final state = _state;
    if (state == null) return;
    final next = await ref.read(dhikrStoreProvider).reset(state);
    if (mounted) setState(() => _state = next);
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    final state = _state;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: const BackTextButton(),
        title: const Text('الاستغفار والذكر'),
      ),
      body: _failed
          ? _LoadFailed(onRetry: _retry)
          : entries == null || state == null
              ? const Center(child: CircularProgressIndicator())
              : _body(entries, state),
    );
  }

  Widget _body(List<DhikrEntry> entries, DhikrState state) {
    final entry =
        entries.firstWhere((e) => e.id == state.entryId, orElse: () => entries.first);
    final progress = state.target == 0 ? 0.0 : state.count / state.target;
    final done = state.count >= state.target;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          children: [
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: entries.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  if (i == entries.length) {
                    return GestureDetector(
                      onTap: _addCustom,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.mutedGold),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          AppIconView(AppIcon.plus, size: 15, color: AppColors.mutedGold),
                          const SizedBox(width: 4),
                          Text('أضف ذكرك',
                              style: TextStyle(
                                  fontFamily: AppTypography.arabicUiFontFamily,
                                  fontSize: 12.5,
                                  color: AppColors.mutedGold)),
                        ]),
                      ),
                    );
                  }
                  final e = entries[i];
                  final on = e.id == entry.id;
                  return GestureDetector(
                    onTap: () => _select(e),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      constraints: const BoxConstraints(maxWidth: 168),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: on ? AppColors.deepEmerald : AppColors.glassFill,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: on ? AppColors.deepEmerald : AppColors.glassBorder),
                      ),
                      child: Text(
                        e.short,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12.5,
                            color: on ? AppColors.cream : AppColors.textSecondary),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: Text(
                entry.text,
                key: ValueKey(entry.id),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.quranFontFamily,
                    fontSize: entry.text.length > 60 ? 21 : 26,
                    height: 2.0,
                    color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: _tap,
              child: AnimatedScale(
                scale: _pulse,
                duration: const Duration(milliseconds: 90),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => GapRing(
                    progress: value,
                    size: 250,
                    stroke: 16,
                    fillColor: done ? AppColors.deepEmerald : AppColors.mutedGold,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                                scale: Tween(begin: .82, end: 1.0).animate(anim),
                                child: child),
                          ),
                          child: Text(
                            arabicDigits(state.count),
                            key: ValueKey(state.count),
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 52,
                                fontWeight: FontWeight.w700,
                                color: done
                                    ? AppColors.deepEmerald
                                    : AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'من ${arabicDigits(state.target)}',
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 13,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              done ? 'تمّ العدد' : 'دوس على الدايرة وعدّ',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 13,
                  color: done ? AppColors.deepEmerald : AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            Center(
              child: OutlinedButton.icon(
                onPressed: state.count == 0 ? null : _reset,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('من الأول'),
              ),
            ),
            const SizedBox(height: 16),
            if (entry.book == 'custom') ...[
              Text(
                'ذكر كتبته انت · عدده ${arabicDigits(entry.target)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12,
                    color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton.icon(
                  onPressed: () => _editCustom(entry),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('تعديل'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _deleteCustom(entry),
                  icon: const AppIconView(AppIcon.trash, size: 16),
                  label: const Text('مسح'),
                ),
              ]),
            ] else
              Text(
                '${entry.bookName} · حديث ${arabicDigits(entry.number)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12,
                    color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

/// The sheet that takes a dhikr written by hand: the words and the number to reach.
class _DhikrEditor extends StatefulWidget {
  const _DhikrEditor({this.text, this.target});

  final String? text;
  final int? target;

  @override
  State<_DhikrEditor> createState() => _DhikrEditorState();
}

class _DhikrEditorState extends State<_DhikrEditor> {
  late final TextEditingController _text =
      TextEditingController(text: widget.text ?? '');
  late final TextEditingController _target =
      TextEditingController(text: '${widget.target ?? 33}');
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    _target.dispose();
    super.dispose();
  }

  void _save() {
    final text = _text.text.trim();
    final target = int.tryParse(arabicToLatinDigits(_target.text.trim()));
    if (text.isEmpty) {
      setState(() => _error = 'اكتب الذكر الأول');
      return;
    }
    if (target == null || target < 1 || target > 100000) {
      setState(() => _error = 'اكتب عدد صحيح من ١ لـ١٠٠٠٠٠');
      return;
    }
    Navigator.pop(context, (text: text, target: target));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.text == null ? 'أضف ذكرك' : 'عدّل الذكر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              maxLines: 4,
              minLines: 2,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.quranFontFamily,
                  fontSize: 20,
                  height: 1.9),
              decoration: const InputDecoration(
                hintText: 'اكتب الذكر اللي عايزه',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _target,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.rtl,
              decoration: const InputDecoration(
                labelText: 'العدد',
                hintText: '٣٣',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(_error!,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12,
                        color: AppColors.error)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('رجوع')),
          FilledButton(onPressed: _save, child: const Text('احفظ')),
        ],
      );
}

/// What the screen shows when the words cannot be read at all. It names the
/// problem and gives the user the one action that can fix it.
class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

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
