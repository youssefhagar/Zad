import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';

/// Branded splash. Plays one gentle reveal (about 1.1 s) and then leaves as soon as
/// initialisation is complete; it never loops.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.ready,
    required this.onDone,
    required this.onRetry,
    this.error,
  });
  final bool ready;
  final Object? error;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _played = false, _left = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _played = true;
        _maybeLeave();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _c.value = 1;
      _played = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLeave());
    } else if (!_c.isAnimating && !_played) {
      _c.forward();
    }
  }

  @override
  void didUpdateWidget(SplashScreen old) {
    super.didUpdateWidget(old);
    _maybeLeave();
  }

  void _maybeLeave() {
    if (_left || !_played || !widget.ready) return;
    _left = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failed = widget.error != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: ZColors.deepEmerald,
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: IslamicPatternPainter(
                  ZColors.gold.withValues(alpha: 0.10),
                ),
              ),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final a = Curves.easeOutCubic.transform(_c.value);
                  final tag = Curves.easeIn.transform(
                    ((_c.value - 0.5) * 2).clamp(0, 1),
                  );
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: a,
                        child: Transform.scale(
                          scale: 0.9 + 0.1 * a,
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: ZColors.gold, width: 2),
                              gradient: const LinearGradient(
                                colors: [ZColors.primary, ZColors.deepEmerald],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'زاد',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 44,
                                fontWeight: FontWeight.w700,
                                color: ZColors.gold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: ZSpace.m),
                      Opacity(
                        opacity: a,
                        child: const Text(
                          'ZAD',
                          style: TextStyle(
                            color: Colors.white70,
                            letterSpacing: 6,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(height: ZSpace.s),
                      Opacity(
                        opacity: tag,
                        child: const Text(
                          'رفيقك في يومك.. وذاكرتك للخير',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(height: ZSpace.xl),
                      if (failed)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ZSpace.l,
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'تعذّر تجهيز التطبيق',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Cairo',
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: ZSpace.s),
                              Text(
                                '${widget.error}',
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: ZSpace.m),
                              FilledButton.icon(
                                onPressed: widget.onRetry,
                                style: FilledButton.styleFrom(
                                  backgroundColor: ZColors.gold,
                                  foregroundColor: ZColors.deepEmerald,
                                ),
                                icon: const Icon(Icons.refresh),
                                label: const Text(
                                  'إعادة المحاولة',
                                  style: TextStyle(fontFamily: 'Cairo'),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (_played && !widget.ready)
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ZColors.gold,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
