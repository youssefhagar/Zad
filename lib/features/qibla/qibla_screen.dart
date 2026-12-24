import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/platform/compass_service.dart';
import '../../core/widgets/zad_widgets.dart';
import '../prayer/place_picker.dart';

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.place;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('اتجاه القبلة', 'Qibla direction')),
      ),
      body: p == null
          ? EmptyState(
              icon: Icons.place_outlined,
              title: context.tr(
                'نحتاج موقعك لحساب القبلة',
                'We need your location to compute the Qibla',
              ),
              message: context.tr(
                'الحساب يتم على جهازك ولا يُرسل الموقع لأي خادم.',
                'Calculated on your device; the location is never sent to a server.',
              ),
              action: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    onPressed: () => locateAndSave(context),
                    child: Text(context.tr('استخدم موقعي', 'Use my location')),
                  ),
                  const SizedBox(height: ZSpace.s),
                  OutlinedButton(
                    onPressed: () => pickCity(context),
                    child: Text(context.tr('اختر مدينة', 'Choose a city')),
                  ),
                ],
              ),
            )
          : _QiblaBody(
              bearing: qiblaBearing(p.latitude, p.longitude),
              place: p.name,
            ),
    );
  }
}

class _QiblaBody extends StatefulWidget {
  const _QiblaBody({required this.bearing, required this.place});
  final double bearing;
  final String place;
  @override
  State<_QiblaBody> createState() => _QiblaBodyState();
}

class _QiblaBodyState extends State<_QiblaBody> {
  Stream<CompassReading>? _stream;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    _stream = context.app.compass.readings();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final f = context.fmt;
    return ListView(
      padding: const EdgeInsets.all(ZSpace.m),
      children: [
        Center(
          child: Text(
            '${f.digits(widget.bearing.toStringAsFixed(1))}°',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Center(
          child: Text(
            context.tr(
              'اتجاه القبلة من ${widget.place} (من الشمال الحقيقي باتجاه عقارب الساعة)',
              'Qibla from ${widget.place} (clockwise from true north)',
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: ZSpace.l),
        if (_stream == null)
          _Fallback(
            bearing: widget.bearing,
            reason: context.tr(
              'لا يوجد مستشعر اتجاه في هذا الجهاز.',
              'This device has no heading sensor.',
            ),
          )
        else
          StreamBuilder<CompassReading>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return _Fallback(
                  bearing: widget.bearing,
                  reason: context.tr(
                    'تعذّر قراءة المستشعر.',
                    'Could not read the sensor.',
                  ),
                );
              }
              final r = snap.data;
              if (r == null || r.heading == null) {
                return _Fallback(
                  bearing: widget.bearing,
                  reason: context.tr(
                    'في انتظار قراءة المستشعر… إن لم تظهر فالمستشعر غير متاح.',
                    'Waiting for the sensor… if nothing appears it is unavailable.',
                  ),
                );
              }
              final heading = r.heading!;
              final unreliable = r.accuracy != null && r.accuracy! > 25;
              final diff = ((widget.bearing - heading + 540) % 360) - 180;
              final aligned = diff.abs() < 4;
              return Column(
                children: [
                  Semantics(
                    label: context.tr(
                      'بوصلة القبلة. اضبط الجهاز حتى يشير السهم إلى الأعلى.',
                      'Qibla compass. Turn until the arrow points up.',
                    ),
                    child: SizedBox(
                      width: 280,
                      height: 280,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.rotate(
                            angle: -heading * math.pi / 180,
                            child: CustomPaint(
                              size: const Size(280, 280),
                              painter: _DialPainter(
                                cs.onSurface.withValues(alpha: 0.5),
                                cs.outlineVariant,
                              ),
                            ),
                          ),
                          Transform.rotate(
                            angle: (widget.bearing - heading) * math.pi / 180,
                            child: Icon(
                              Icons.navigation,
                              size: 120,
                              color: aligned ? ZColors.gold : cs.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: ZSpace.m),
                  Text(
                    aligned
                        ? context.tr(
                            'أنت في اتجاه القبلة',
                            'You are facing the Qibla',
                          )
                        : context.tr(
                            'أدر الجهاز ${f.digits(diff.abs().round())}° نحو ${diff > 0 ? 'اليمين' : 'اليسار'}',
                            'Turn ${f.digits(diff.abs().round())}° ${diff > 0 ? 'right' : 'left'}',
                          ),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (unreliable) ...[
                    const SizedBox(height: ZSpace.s),
                    ZCard(
                      color: cs.errorContainer,
                      child: Text(
                        context.tr(
                          'دقة المستشعر منخفضة. عايِر البوصلة بتحريك الجهاز على شكل رقم ٨.',
                          'Sensor accuracy is low. Calibrate by moving the phone in a figure-8.',
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        const SizedBox(height: ZSpace.l),
        ZCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('معايرة ودقة', 'Calibration and accuracy'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: ZSpace.s),
              Text(
                context.tr(
                  '• حرّك الجهاز على شكل ٨ عدة مرات.\n• ابتعد عن المعادن والمغناطيس والأجهزة الكهربائية.\n• أمسك الجهاز أفقيًا.\n• قد تكون القراءة خاطئة بعدة درجات؛ إن وُجدت علامة قبلة في المسجد فاعتمدها.\n• البوصلة تقرأ الشمال المغناطيسي وقد تختلف عن الحقيقي بحسب منطقتك.',
                  '• Move the phone in a figure-8 a few times.\n• Stay away from metal, magnets and electronics.\n• Hold the phone flat.\n• Readings can be off by several degrees; if the mosque marks the Qibla, follow it.\n• The sensor reads magnetic north, which can differ from true north in your area.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.bearing, required this.reason});
  final double bearing;
  final String reason;
  @override
  Widget build(BuildContext context) => ZCard(
    child: Column(
      children: [
        const Icon(Icons.explore_off_outlined, size: 40),
        const SizedBox(height: ZSpace.s),
        Text(reason, textAlign: TextAlign.center),
        const SizedBox(height: ZSpace.s),
        Text(
          context.tr(
            'استخدم الزاوية أعلاه مع بوصلة أخرى، أو اتجه نحو الشمال ثم أدر ${context.fmt.digits(bearing.round())}° باتجاه عقارب الساعة.',
            'Use the angle above with another compass: face north, then turn ${context.fmt.digits(bearing.round())}° clockwise.',
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.color, this.ring);
  final Color color, ring;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final tick = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var i = 0; i < 360; i += 30) {
      final a = i * math.pi / 180;
      final o = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(c + o * (r - 12), c + o * r, tick);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: 'N',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - r + 14));
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.color != color;
}
