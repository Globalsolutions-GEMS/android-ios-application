import 'dart:async';
import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;
}

class LocationService {
  LocationService._();

  // Stop early when the GPS error is this small (meters)
  static const double _goodAccuracy = 25;
  // Max time to wait for a good fix
  static const Duration _maxWait = Duration(seconds: 5);

  /// Most accurate position found in a few seconds, or a LocationException.
  static Future<Position> currentPosition() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const LocationException('Please turn on location (GPS).');  
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException('Location permission is required.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is blocked. Please allow it from app settings.',
      );
    }

    final completer = Completer<Position>();
    Position? best;
    StreamSubscription<Position>? sub;
    Timer? timer;

    // Returns the best reading collected so far
    void finish() {
      timer?.cancel();
      sub?.cancel();
      if (completer.isCompleted) return;
      if (best != null) {
        completer.complete(best);
      } else {
        completer.completeError(
          const LocationException(
            'Could not get your location. Please try again.',
          ),
        );
      }
    }

    sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 0,
      ),
    ).listen(
      (position) {
        // Keep the reading with the smallest error
        if (best == null || position.accuracy < best!.accuracy) {
          best = position;
        }
        if (position.accuracy <= _goodAccuracy) finish();
      },
      onError: (_) => finish(),
    );

    timer = Timer(_maxWait, finish);
    return completer.future;
  }
}