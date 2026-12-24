import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../core/platform/location_service.dart';
import 'cities.dart';

/// Asks for location once and stores the result. Returns true when a place was saved.
Future<bool> locateAndSave(BuildContext context) async {
  final app = context.app;
  final messenger = ScaffoldMessenger.of(context);
  final denied = context.tr(
    'لم يُمنح إذن الموقع. يمكنك اختيار مدينة يدويًا.',
    'Location permission was not granted. You can choose a city instead.',
  );
  final foreverDenied = context.tr(
    'تم رفض الإذن نهائيًا. فعّله من إعدادات النظام أو اختر مدينة.',
    'Permission was permanently denied. Enable it in system settings or choose a city.',
  );
  final off = context.tr(
    'خدمة الموقع متوقفة في جهازك.',
    'Location services are off on your device.',
  );
  final failed = context.tr(
    'تعذّر تحديد الموقع. اختر مدينة يدويًا.',
    'Could not get your location. Please choose a city.',
  );
  final label = context.tr('موقعي الحالي', 'My location');
  final (outcome, fix) = await app.location.locateOnce();
  if (outcome == LocationOutcome.ok && fix != null) {
    await app.setPlace(
      Place(label, fix.latitude, fix.longitude, fromGps: true),
    );
    return true;
  }
  messenger.showSnackBar(
    SnackBar(
      content: Text(switch (outcome) {
        LocationOutcome.denied => denied,
        LocationOutcome.deniedForever => foreverDenied,
        LocationOutcome.serviceOff => off,
        _ => failed,
      }),
    ),
  );
  return false;
}

/// Bottom sheet list of built-in cities. Returns true when one was chosen.
Future<bool> pickCity(BuildContext context) async {
  final app = context.app;
  final isAr = context.isAr;
  final chosen = await showModalBottomSheet<City>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      builder: (ctx, scroll) => _CityList(controller: scroll),
    ),
  );
  if (chosen == null) return false;
  await app.setPlace(
    Place(
      isAr ? chosen.ar : chosen.en,
      chosen.lat,
      chosen.lon,
      tzName: chosen.tz,
    ),
  );
  return true;
}

class _CityList extends StatefulWidget {
  const _CityList({required this.controller});
  final ScrollController controller;
  @override
  State<_CityList> createState() => _CityListState();
}

class _CityListState extends State<_CityList> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final list = [
      for (final c in cities)
        if (c.ar.contains(_q) || c.en.toLowerCase().contains(_q.toLowerCase()))
          c,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.tr('ابحث عن مدينة', 'Search city'),
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _q = v.trim()),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text(context.tr('لا نتائج', 'No results')))
              : ListView.builder(
                  controller: widget.controller,
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(context.isAr ? list[i].ar : list[i].en),
                    subtitle: Text(list[i].tz),
                    onTap: () => Navigator.pop(context, list[i]),
                  ),
                ),
        ),
      ],
    );
  }
}
