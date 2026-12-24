import 'dart:async';

import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import 'reader_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  Future<QuranData>? _future;

  void _load() => setState(() => _future = context.app.loadQuran());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.app.loadQuran();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<QuranData>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('القرآن', 'Quran'))),
            body: ErrorState(message: '${snap.error}', onRetry: _load),
          );
        }
        final q = snap.data;
        if (q == null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('القرآن', 'Quran'))),
            body: const LoadingState(),
          );
        }
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(context.tr('القرآن الكريم', 'The Quran')),
              actions: [
                IconButton(
                  tooltip: context.tr('الورد اليومي', 'Daily portion'),
                  icon: const Icon(Icons.flag_outlined),
                  onPressed: () => _goal(context),
                ),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: context.tr('السور', 'Surahs')),
                  Tab(text: context.tr('الأجزاء', 'Juz')),
                  Tab(text: context.tr('العلامات', 'Bookmarks')),
                  Tab(text: context.tr('بحث', 'Search')),
                ],
              ),
            ),
            body: Column(
              children: [
                _ResumeBar(q: q),
                Expanded(
                  child: TabBarView(
                    children: [
                      _SurahList(q: q),
                      _JuzList(q: q),
                      _Bookmarks(q: q),
                      _Search(q: q),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _goal(BuildContext context) async {
    final app = context.app;
    var v = app.quranRepo.dailyGoalPages;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(
            ctx.tr('وردي اليومي (صفحات)', 'My daily portion (pages)'),
          ),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () => set(() => v = (v - 1).clamp(1, 604)),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                ctx.fmt.digits(v),
                style: Theme.of(ctx).textTheme.headlineMedium,
              ),
              IconButton(
                onPressed: () => set(() => v = (v + 1).clamp(1, 604)),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: () async {
                await app.quranRepo.setGoal(v);
                app.changed();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResumeBar extends StatelessWidget {
  const _ResumeBar({required this.q});
  final QuranData q;
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final f = context.fmt;
    final repo = app.quranRepo;
    final today = app.nowAtPlace;
    final read = repo.pagesReadOn(DateTime(today.year, today.month, today.day));
    return Padding(
      padding: const EdgeInsets.fromLTRB(ZSpace.m, ZSpace.s, ZSpace.m, 0),
      child: ZCard(
        onTap: () => pushZ(context, ReaderScreen(initialPage: repo.lastPage)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bookmark_added_outlined),
                const SizedBox(width: ZSpace.s),
                Expanded(
                  child: Text(
                    repo.hasLastPage
                        ? context.tr(
                            'تابع من الصفحة ${f.digits(repo.lastPage)}',
                            'Continue from page ${f.digits(repo.lastPage)}',
                          )
                        : context.tr('ابدأ القراءة', 'Start reading'),
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
            const SizedBox(height: ZSpace.s),
            LinearProgressIndicator(
              value: repo.khatmahProgress,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(
                'الختمة: ${f.digits(repo.khatmahPagesRead)} من ٦٠٤ صفحة • اليوم: ${f.digits(read)}/${f.digits(repo.dailyGoalPages)}',
                'Khatmah: ${repo.khatmahPagesRead} of 604 pages • Today: $read/${repo.dailyGoalPages}',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahList extends StatelessWidget {
  const _SurahList({required this.q});
  final QuranData q;
  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    return ListView.builder(
      itemCount: q.surahs.length,
      itemBuilder: (context, i) {
        final s = q.surahs[i];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              f.digits(s.number),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          title: Text(
            s.nameAr,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${s.makki ? context.tr('مكية', 'Meccan') : context.tr('مدنية', 'Medinan')} • ${f.digits(s.ayahCount)} ${context.tr('آية', 'ayat')} • ${context.tr('ص', 'p.')} ${f.digits(q.surahStartPage(s.number))}',
          ),
          onTap: () => pushZ(
            context,
            ReaderScreen(initialPage: q.surahStartPage(s.number)),
          ),
        );
      },
    );
  }
}

class _JuzList extends StatelessWidget {
  const _JuzList({required this.q});
  final QuranData q;
  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    return ListView.builder(
      itemCount: QuranData.juzCount,
      itemBuilder: (context, i) {
        final j = i + 1;
        final r = q.juzStartAyah(j);
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              f.digits(j),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          title: Text(context.tr('الجزء ${f.digits(j)}', 'Juz $j')),
          subtitle: Text(
            '${q.surahs[r.surah - 1].nameAr} ${f.digits(r.ayah)} • ${context.tr('ص', 'p.')} ${f.digits(q.juzStartPage(j))}',
          ),
          onTap: () =>
              pushZ(context, ReaderScreen(initialPage: q.juzStartPage(j))),
        );
      },
    );
  }
}

class _Bookmarks extends StatelessWidget {
  const _Bookmarks({required this.q});
  final QuranData q;
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final list = app.quranRepo.bookmarks();
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.bookmark_border,
        title: context.tr('لا علامات بعد', 'No bookmarks yet'),
        message: context.tr(
          'اضغط على أي آية أثناء القراءة لإضافة علامة.',
          'Tap any ayah while reading to bookmark it.',
        ),
      );
    }
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, i) {
        final parts = list[i].split(':');
        final s = int.parse(parts[0]), a = int.parse(parts[1]);
        return ListTile(
          title: Text(
            q.ayahText(s, a),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.rtl,
            style: const TextStyle(fontFamily: 'KFGQPCHafs', fontSize: 20),
          ),
          subtitle: Text(
            '${q.surahs[s - 1].nameAr} • ${context.fmt.digits(a)}',
          ),
          trailing: IconButton(
            tooltip: context.tr('حذف العلامة', 'Remove bookmark'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await app.quranRepo.toggleBookmark(s, a);
              app.changed();
            },
          ),
          onTap: () =>
              pushZ(context, ReaderScreen(initialPage: q.pageOf(s, a))),
        );
      },
    );
  }
}

class _Search extends StatefulWidget {
  const _Search({required this.q});
  final QuranData q;
  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  Timer? _debounce;
  List<SearchHit>? _hits;
  bool _busy = false;

  void _run(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (text.trim().length < 2) {
        setState(() => _hits = null);
        return;
      }
      setState(() => _busy = true);
      await Future<void>.delayed(
        const Duration(milliseconds: 16),
      ); // let the spinner paint
      final r = widget.q.search(text);
      if (mounted) {
        setState(() {
          _hits = r;
          _busy = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(ZSpace.m),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.tr(
                'ابحث في القرآن (بدون تشكيل)',
                'Search the Quran (Arabic text)',
              ),
              border: const OutlineInputBorder(),
            ),
            onChanged: _run,
          ),
        ),
        Expanded(
          child: _busy
              ? const LoadingState()
              : hits == null
              ? EmptyState(
                  icon: Icons.search,
                  title: context.tr(
                    'اكتب كلمة أو أكثر',
                    'Type one or more words',
                  ),
                  message: context.tr(
                    'البحث يتجاهل التشكيل ويعمل دون إنترنت.',
                    'Search ignores diacritics and works offline.',
                  ),
                )
              : hits.isEmpty
              ? EmptyState(
                  icon: Icons.search_off,
                  title: context.tr('لا نتائج', 'No results'),
                )
              : ListView.builder(
                  itemCount: hits.length,
                  itemBuilder: (context, i) {
                    final h = hits[i];
                    return ListTile(
                      title: Text(
                        h.snippet,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: 'KFGQPCHafs',
                          fontSize: 20,
                        ),
                      ),
                      subtitle: Text(
                        '${widget.q.surahs[h.ref.surah - 1].nameAr} • ${context.fmt.digits(h.ref.ayah)}',
                      ),
                      onTap: () => pushZ(
                        context,
                        ReaderScreen(
                          initialPage: widget.q.pageOf(h.ref.surah, h.ref.ayah),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
