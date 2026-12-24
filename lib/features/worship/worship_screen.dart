import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';

class WorshipScreen extends StatefulWidget {
  const WorshipScreen({super.key});
  @override
  State<WorshipScreen> createState() => _WorshipScreenState();
}

class _WorshipScreenState extends State<WorshipScreen> {
  int _range = 7;

  Future<String?> _ask(String title, {String initial = ''}) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true, maxLength: 40),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(ctx.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final repo = app.worshipRepo;
    final f = context.fmt;
    final n = app.nowAtPlace;
    final today = DateTime(n.year, n.month, n.day);
    final habits = repo.habits();
    final done = repo.doneOn(today);
    final prog = repo.progress(today, _range);
    final avg = prog.isEmpty ? 0.0 : prog.reduce((a, b) => a + b) / prog.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('متابعة العبادات', 'Worship tracker')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(context.tr('عبادة جديدة', 'New habit')),
        onPressed: () async {
          final t = await _ask(context.tr('اسم العبادة', 'Habit name'));
          if (t != null && t.isNotEmpty) {
            await repo.addHabit(t);
            app.changed();
          }
        },
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(ZSpace.m, ZSpace.s, ZSpace.m, 96),
        children: [
          ZCard(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              context.tr(
                'هذه المتابعة لك وحدك وتبقى على جهازك. لا درجات ولا مقارنة. ما تيسّر فهو خير.',
                'This is just for you and stays on your device. No scores, no comparison. Whatever you manage is good.',
              ),
            ),
          ),
          SectionTitle(context.tr('اليوم', 'Today')),
          ZCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final h in habits)
                  CheckboxListTile(
                    value: done.contains(h.id),
                    title: Text(h.title),
                    onChanged: (_) async {
                      await repo.toggle(h.id, today);
                      app.changed();
                    },
                    secondary: PopupMenuButton<String>(
                      tooltip: context.tr('خيارات', 'Options'),
                      onSelected: (v) async {
                        if (v == 'edit') {
                          final t = await _ask(
                            context.tr('تعديل الاسم', 'Rename'),
                            initial: h.title,
                          );
                          if (t != null && t.isNotEmpty) {
                            await repo.renameHabit(h.id, t);
                          }
                        } else {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(
                                ctx.tr(
                                  'حذف «${h.title}»؟',
                                  'Delete “${h.title}”?',
                                ),
                              ),
                              content: Text(
                                ctx.tr(
                                  'يُحذف من القائمة وتبقى سجلاتك السابقة محفوظة.',
                                  'It is removed from the list; past records are kept.',
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(ctx.tr('إلغاء', 'Cancel')),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(ctx.tr('حذف', 'Delete')),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) await repo.deleteHabit(h.id);
                        }
                        app.changed();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(context.tr('تعديل', 'Rename')),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(context.tr('حذف', 'Delete')),
                        ),
                      ],
                    ),
                  ),
                if (habits.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(ZSpace.l),
                    child: Text(
                      context.tr('أضف عبادة لتبدأ.', 'Add a habit to begin.'),
                    ),
                  ),
              ],
            ),
          ),
          SectionTitle(
            context.tr('تقدّمي', 'My progress'),
            trailing: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 7,
                  label: Text(context.tr('أسبوع', 'Week')),
                ),
                ButtonSegment(
                  value: 30,
                  label: Text(context.tr('شهر', 'Month')),
                ),
              ],
              selected: {_range},
              onSelectionChanged: (s) => setState(() => _range = s.first),
            ),
          ),
          ZCard(
            child: Column(
              children: [
                Text(
                  context.tr(
                    'متوسط الإنجاز: ${f.digits((avg * 100).round())}٪',
                    'Average completion: ${(avg * 100).round()}%',
                  ),
                ),
                const SizedBox(height: ZSpace.m),
                SizedBox(
                  height: 80,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final v in prog)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: v),
                              duration: reducedMotion(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 500),
                              builder: (_, x, _) => Container(
                                height: 4 + 76 * x,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary
                                      .withValues(alpha: v == 0 ? 0.15 : 0.9),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
