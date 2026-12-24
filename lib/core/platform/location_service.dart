import 'package:geolocator/geolocator.dart';

enum LocationOutcome { ok, denied, deniedForever, serviceOff, error }

class LocationFix {
  const LocationFix(this.latitude, this.longitude);
  final double latitude, longitude;
}

/// One-shot, low-accuracy (city level) location. Never runs in the background and
/// the coordinates are never sent anywhere.
class LocationService {
  Future<(LocationOutcome, LocationFix?)> locateOnce() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return (LocationOutcome.serviceOff, null);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        return (LocationOutcome.denied, null);
      }
      if (perm == LocationPermission.deniedForever) {
        return (LocationOutcome.deniedForever, null);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return (LocationOutcome.ok, LocationFix(p.latitude, p.longitude));
    } catch (_) {
      return (LocationOutcome.error, null);
    }
  }

  Future<void> openSettings() => Geolocator.openAppSettings();
}
