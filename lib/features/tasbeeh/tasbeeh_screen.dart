import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';

const _presets = [
  'سبحان الله',
  'الحمد لله',
  'الله أكبر',
  'لا إله إلا الله',
  'أستغفر الله',
  'لا حول ولا قوة إلا بالله',
  'اللهم صلّ على محمد',
];

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});
  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  String _dhikr = _presets.first;
  int _target = 33;
  int _count = 0;
  bool _haptic = true;
  bool _pulse = false;
  late final _repo = context.app.tasbeehRepo;
  DateTime? _lastDay;

  DateTime get _today {
    final n = context.app.nowAtPlace;
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _tap() async {
    if (_haptic) HapticFeedback.lightImpact();
    _lastDay = _today;
    setState(() {
      _count++;
      _pulse = true;
    });
    Future.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _pulse = false);
    });
    if (_target > 0 && _count == _target && _haptic) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    // Keep what was counted even if the screen is left without resetting.
    if (_count > 0 && _lastDay != null) {
      _repo.saveSession(_lastDay!, _dhikr, _count, _target);
    }
    super.dispose();
  }

  Future<void> _save() async {
    await _repo.saveSession(_today, _dhikr, _count, _target);
    if (mounted) setState(() {});
  }

  Future<void> _reset() async {
    if (_count == 0) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('تصفير العدّاد؟', 'Reset counter?')),
        content: Text(
          ctx.tr(
            'سيُحفظ ما عددته في سجل الجلسات ثم يُصفَّر العدّاد.',
            'Your count will be saved to history, then reset.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('تصفير', 'Reset')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _save();
      setState(() => _count = 0);
    }
  }

  Future<void> _custom() async {
    final dhikr = TextEditingController();
    final target = TextEditingController(text: '$_target');
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('ذكر مخصص', 'Custom dhikr')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dhikr,
              decoration: InputDecoration(labelText: ctx.tr('النص', 'Text')),
            ),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: ctx.tr('الهدف (0 = بلا هدف)', 'Target (0 = none)'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('موافق', 'OK')),
          ),
        ],
      ),
    );
    if (r == true) {
      await _save();
      setState(() {
        if (dhikr.text.trim().isNotEmpty) _dhikr = dhikr.text.trim();
        _target = (int.tryParse(target.text) ?? _target).clamp(0, 100000);
        _count = 0;
      });
    }
    dhikr.dispose();
    target.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    final cs = Theme.of(context).colorScheme;
    final repo = context.app.tasbeehRepo;
    final total = repo.totalOn(_today) + _count;
    final reached = _target > 0 && _count >= _target;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('المسبحة', 'Tasbeeh')),
        actions: [
          IconButton(
            tooltip: context.tr('اهتزاز', 'Haptics'),
            icon: Icon(_haptic ? Icons.vibration : Icons.phone_android),
            onPressed: () => setState(() => _haptic = !_haptic),
          ),
          IconButton(
            tooltip: context.tr('تصفير', 'Reset'),
            icon: const Icon(Icons.restart_alt),
            onPressed: _reset,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(ZSpace.m),
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final p in _presets)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(p),
                      selected: _dhikr == p,
                      onSelected: (_) async {
                        await _save();
                        setState(() {
                          _dhikr = p;
                          _count = 0;
                        });
                      },
                    ),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: Text(context.tr('مخصص', 'Custom')),
                  onPressed: _custom,
                ),
              ],
            ),
          ),
          const SizedBox(height: ZSpace.l),
          Center(
            child: Text(
              _dhikr,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: ZSpace.l),
          Center(
            child: Semantics(
              button: true,
              label: context.tr(
                'اضغط للعد. العدد ${f.digits(_count)}',
                'Tap to count. Count ${f.digits(_count)}',
              ),
              child: GestureDetector(
                onTap: _tap,
                child: AnimatedScale(
                  scale: _pulse && !reducedMotion(context) ? 0.95 : 1,
                  duration: const Duration(milliseconds: 90),
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: reached
                            ? [ZColors.gold, ZColors.primary]
                            : [ZColors.primary, ZColors.deepEmerald],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: cs.primary.withValues(alpha: 0.3),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          f.digits(_count),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 64,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (_target > 0)
                          Text(
                            '/ ${f.digits(_target)}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 18,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: ZSpace.l),
          if (_target > 0)
            LinearProgressIndicator(
              value: (_count / _target).clamp(0, 1),
              borderRadius: BorderRadius.circular(4),
            ),
          const SizedBox(height: ZSpace.m),
          Center(
            child: Text(
              context.tr(
                'مجموع اليوم: ${f.digits(total)}',
                'Today total: ${f.digits(total)}',
              ),
            ),
          ),
          if (reached)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FilledButton(
                  onPressed: () async {
                    await _save();
                    setState(() => _count = 0);
                  },
                  child: Text(
                    context.tr(
                      'حفظ وبدء جولة جديدة',
                      'Save and start a new round',
                    ),
                  ),
                ),
              ),
            ),
          SectionTitle(context.tr('آخر الجلسات', 'Recent sessions')),
          for (final s in repo.sessions().reversed.take(10))
            ListTile(
              dense: true,
              title: Text(s.dhikr),
              subtitle: Text(s.day),
              trailing: Text(f.digits(s.count)),
            ),
        ],
      ),
    );
  }
}
