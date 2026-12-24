import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';

/// Mushaf page reader. Quranic text is shown exactly as stored: no animation, no
/// effects, no re-flowing of words. Pages are built lazily by the PageView.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.initialPage});
  final int initialPage;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  Future<QuranData>? _future;
  PageController? _pc;
  late int _page = widget.initialPage.clamp(1, 604);
  double _size = 28;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.app.loadQuran();
    _size = context.app.settings.get<num>('quranFont', 28).toDouble();
  }

  @override
  void dispose() {
    _pc?.dispose();
    super.dispose();
  }

  Future<void> _setSize(double v) async {
    setState(() => _size = v.clamp(20, 44));
    await context.app.settings.set('quranFont', _size);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: FutureBuilder<QuranData>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Scaffold(
              appBar: AppBar(),
              body: ErrorState(
                message: '${snap.error}',
                onRetry: () =>
                    setState(() => _future = context.app.loadQuran()),
              ),
            );
          }
          final q = snap.data;
          if (q == null) {
            return Scaffold(appBar: AppBar(), body: const LoadingState());
          }
          _pc ??= PageController(initialPage: _page - 1);
          final app = context.app;
          final f = context.fmt;
          final firstSurah = _firstSurahOnPage(q, _page);
          return Scaffold(
            appBar: AppBar(
              title: Text(
                '${q.surahs[firstSurah - 1].nameAr} • ${context.tr('الجزء', 'Juz')} ${f.digits(_juzOfPage(q, _page))}',
              ),
              actions: [
                IconButton(
                  tooltip: context.tr('تصغير الخط', 'Smaller text'),
                  icon: const Icon(Icons.text_decrease),
                  onPressed: () => _setSize(_size - 2),
                ),
                IconButton(
                  tooltip: context.tr('تكبير الخط', 'Larger text'),
                  icon: const Icon(Icons.text_increase),
                  onPressed: () => _setSize(_size + 2),
                ),
              ],
            ),
            body: PageView.builder(
              controller: _pc,
              itemCount: QuranData.pageCount,
              onPageChanged: (i) {
                setState(() => _page = i + 1);
                app.quranRepo.setLastPage(i + 1);
              },
              itemBuilder: (context, i) =>
                  _MushafPage(q: q, page: i + 1, fontSize: _size),
            ),
            bottomNavigationBar: BottomAppBar(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${context.tr('صفحة', 'Page')} ${f.digits(_page)} / ${f.digits(604)}',
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      final n = app.nowAtPlace;
                      final read = app.quranRepo.khatmahPagesRead;
                      final hist = app.quranRepo.pagesReadOn(
                        DateTime(n.year, n.month, n.day),
                      );
                      return Text(
                        '${context.tr('اليوم', 'Today')} ${f.digits(hist)}/${f.digits(app.quranRepo.dailyGoalPages)} • ${f.digits(read)}/٦٠٤',
                        style: Theme.of(context).textTheme.bodySmall,
                      );
                    },
                  ),
                  const SizedBox(width: ZSpace.s),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.check),
                    label: Text(context.tr('قرأتها', 'Read')),
                    onPressed: () async {
                      final n = app.nowAtPlace;
                      await app.quranRepo.markRead(
                        _page,
                        DateTime(n.year, n.month, n.day),
                      );
                      final done = await app.quranRepo.completeKhatmahIfDone();
                      app.changed();
                      if (done && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                'تقبّل الله منك، أتممتَ ختمة. بدأت ختمة جديدة.',
                                'May Allah accept it. Khatmah complete; a new one has begun.',
                              ),
                            ),
                          ),
                        );
                      }
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  int _firstSurahOnPage(QuranData q, int page) {
    for (final it in q.page(page)) {
      if (it is AyahBlock) return it.runs.first.ref.surah;
      if (it is SurahHeader) return it.surah.number;
    }
    return 1;
  }

  int _juzOfPage(QuranData q, int page) {
    for (final it in q.page(page)) {
      if (it is AyahBlock) {
        return q.juzOf(it.runs.first.ref.surah, it.runs.first.ref.ayah);
      }
    }
    return 1;
  }
}

class _MushafPage extends StatefulWidget {
  const _MushafPage({
    required this.q,
    required this.page,
    required this.fontSize,
  });
  final QuranData q;
  final int page;
  final double fontSize;
  @override
  State<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<_MushafPage> {
  final List<TapGestureRecognizer> _recs = [];
  late final List<PageItem> _items = widget.q.page(widget.page);

  void _clear() {
    for (final r in _recs) {
      r.dispose();
    }
    _recs.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  Future<void> _ayahMenu(AyahRef r) async {
    final app = context.app;
    final marked = app.quranRepo.bookmarks().contains('${r.surah}:${r.ayah}');
    final text = widget.q.ayahText(r.surah, r.ayah);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(ZSpace.m),
              child: Text(
                '${widget.q.surahs[r.surah - 1].nameAr} • ${ctx.fmt.digits(r.ayah)}',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: Icon(
                marked
                    ? Icons.bookmark_remove_outlined
                    : Icons.bookmark_add_outlined,
              ),
              title: Text(
                marked
                    ? ctx.tr('إزالة العلامة', 'Remove bookmark')
                    : ctx.tr('إضافة علامة', 'Add bookmark'),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await app.quranRepo.toggleBookmark(r.surah, r.ayah);
                app.changed();
                if (mounted) setState(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: Text(ctx.tr('نسخ الآية', 'Copy ayah')),
              onTap: () async {
                Navigator.pop(ctx);
                await Clipboard.setData(
                  ClipboardData(
                    text:
                        '$text ﴿${r.ayah}﴾ [${widget.q.surahs[r.surah - 1].nameAr}]',
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    final cs = Theme.of(context).colorScheme;
    final marks = context.app.quranRepo.bookmarks().toSet();
    final style = TextStyle(
      fontFamily: 'KFGQPCHafs',
      fontSize: widget.fontSize,
      height: 2.1,
      color: cs.onSurface,
    );
    final children = <Widget>[];
    for (final it in _items) {
      switch (it) {
        case SurahHeader h:
          children.add(
            Container(
              margin: const EdgeInsets.symmetric(vertical: ZSpace.s),
              padding: const EdgeInsets.symmetric(vertical: ZSpace.s),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(ZRadius.chip),
                border: Border.all(color: ZColors.gold),
              ),
              child: Center(
                child: Text(
                  'سورة ${h.surah.nameAr}',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
            ),
          );
        case Basmalah b:
          children.add(
            Center(
              child: Text(
                b.text,
                style: style.copyWith(fontSize: widget.fontSize),
              ),
            ),
          );
        case AyahBlock blk:
          children.add(
            Text.rich(
              TextSpan(
                children: [
                  for (final run in blk.runs)
                    () {
                      final rec = TapGestureRecognizer()
                        ..onTap = () => _ayahMenu(run.ref);
                      _recs.add(rec);
                      return TextSpan(
                        text: '${run.text} ',
                        recognizer: rec,
                        style:
                            marks.contains('${run.ref.surah}:${run.ref.ayah}')
                            ? TextStyle(
                                backgroundColor: ZColors.gold.withValues(
                                  alpha: 0.25,
                                ),
                              )
                            : null,
                      );
                    }(),
                ],
              ),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              style: style,
            ),
          );
      }
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        ZSpace.m,
        ZSpace.s,
        ZSpace.m,
        ZSpace.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
