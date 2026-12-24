import 'package:flutter_compass/flutter_compass.dart';

class CompassReading {
  const CompassReading(this.heading, this.accuracy);

  /// Degrees clockwise from magnetic/true north as reported by the plugin; null = no value.
  final double? heading;

  /// Plugin-reported accuracy (degrees, Android); null = unknown.
  final double? accuracy;
}

/// Heading stream, or null when the device has no usable heading sensor.
class CompassService {
  Stream<CompassReading>? readings() {
    final s = FlutterCompass.events;
    if (s == null) return null;
    return s.map((e) => CompassReading(e.heading, e.accuracy));
  }
}
