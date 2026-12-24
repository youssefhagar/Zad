import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:zad/app/app_state.dart';
import 'package:zad/app/zad_app.dart';
import 'package:zad/core/platform/compass_service.dart';
import 'package:zad/core/platform/location_service.dart';
import 'package:zad/core/platform/notification_service.dart';
import 'package:zad_core/zad_core.dart';

class FakeNotifications extends NotificationService {
  int replaceCalls = 0;
  @override
  Future<void> init() async {}
  @override
  Future<bool> areEnabled() async => false;
  @override
  Future<bool> requestPermission() async => false; // permission denied
  @override
  Future<bool> canScheduleExact() async => false;
  @override
  Future<void> cancelAll() async {}
  @override
  Future<int> replaceAll(List<PlannedNotification> plan) async {
    replaceCalls++;
    return plan.length;
  }
}

class FakeLocation extends LocationService {
  FakeLocation(this.outcome);
  final LocationOutcome outcome;
  @override
  Future<(LocationOutcome, LocationFix?)> locateOnce() async => (
    outcome,
    outcome == LocationOutcome.ok ? const LocationFix(30.0444, 31.2357) : null,
  );
}

class FakeCompass extends CompassService {
  @override
  Stream<CompassReading>? readings() => null; // no sensor
}

/// Reads the real bundled assets from disk (flutter test runs from the project root).
/// Synchronous IO inside an async function, so it also completes under the widget-test fake clock.
Future<String> diskAsset(String key) async => File(key).readAsStringSync();

Future<AppState> makeState({
  LocationOutcome location = LocationOutcome.denied,
}) async {
  final store = MemoryStore();
  final s = await AppState.open(
    store,
    notifications: FakeNotifications(),
    location: FakeLocation(location),
    compass: FakeCompass(),
    loadAsset: diskAsset,
  );
  return s;
}

Widget appFor(AppState s) => ZadApp(state: s);
