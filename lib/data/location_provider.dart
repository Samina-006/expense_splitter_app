import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'location_service.dart';

// GPS location service provider
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});
