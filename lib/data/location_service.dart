import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:url_launcher/url_launcher.dart';

class LocationService {
  // Geocoding 5.x instance
  final geocoding.Geocoding _geocoding = geocoding.Geocoding();

  // Get current GPS location
  Future<Position> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Please enable location services.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission denied.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission permanently denied. '
        'Enable it in device settings.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  // Convert coordinates into a readable address
  Future<String> getReadableAddress(Position position) async {
    if (kIsWeb) {
      return 'Address lookup requires Android or iOS.';
    }

    try {
      final placemarks = await _geocoding.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) {
        return 'Address not found.';
      }

      final place = placemarks.first;

      final parts = [
        place.name,
        place.street,
        place.subLocality,
        place.locality,
        place.subAdministrativeArea,
        place.administrativeArea,
        place.postalCode,
        place.country,
      ];

      final uniqueParts = <String>[];
      final seen = <String>{};

      for (final part in parts) {
        final value = part?.trim();

        if (value != null &&
            value.isNotEmpty &&
            seen.add(value.toLowerCase())) {
          uniqueParts.add(value);
        }
      }

      if (uniqueParts.isEmpty) {
        return 'Address not found.';
      }

      return uniqueParts.join(', ');
    } catch (error) {
      debugPrint('Geocoding error: $error');
      return 'Unable to retrieve address.';
    }
  }

  // Open location in Google Maps
  Future<bool> openGoogleMaps(Position position) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${position.latitude},${position.longitude}',
    });

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
