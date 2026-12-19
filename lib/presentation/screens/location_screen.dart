import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/location_provider.dart';

class LocationScreen extends ConsumerStatefulWidget {
  const LocationScreen({super.key});

  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  Position? position;

  bool loading = false;

  String? errorMessage;

  // Detect current location
  Future<void> detectLocation() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final result = await ref
          .read(locationServiceProvider)
          .getCurrentLocation();

      if (!mounted) return;

      setState(() {
        position = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  // Copy coordinates
  Future<void> copyCoordinates() async {
    if (position == null) return;

    await Clipboard.setData(
      ClipboardData(text: '${position!.latitude}, ${position!.longitude}'),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Coordinates copied successfully')),
    );
  }

  // Open Google Maps
  Future<void> openMaps() async {
    if (position == null) return;

    try {
      final opened = await ref
          .read(locationServiceProvider)
          .openGoogleMaps(position!);

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open Google Maps')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Expense Location')),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),

              child: Column(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 65,
                    color: Theme.of(context).colorScheme.primary,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Find Your Location',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Detect your current location and '
                    'view it on Google Maps.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const Text(
              'Location Information',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),

                child: Column(
                  children: [
                    locationRow(
                      'Latitude',
                      position?.latitude.toStringAsFixed(6) ?? 'Not detected',
                    ),

                    const Divider(),

                    locationRow(
                      'Longitude',
                      position?.longitude.toStringAsFixed(6) ?? 'Not detected',
                    ),

                    const Divider(),

                    locationRow(
                      'Accuracy',
                      position == null
                          ? 'Not detected'
                          : '${position!.accuracy.toStringAsFixed(1)} metres',
                    ),

                    const Divider(),

                    locationRow(
                      'Permission',
                      position == null ? 'Not checked' : 'Granted',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            if (errorMessage != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(errorMessage!),
              ),

            const SizedBox(height: 15),

            FilledButton.icon(
              onPressed: loading ? null : detectLocation,

              icon: loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),

              label: Text(
                loading ? 'Detecting Location...' : 'Detect Current Location',
              ),

              style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: position == null ? null : openMaps,

              icon: const Icon(Icons.map_outlined),

              label: const Text('Open in Google Maps'),

              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: position == null ? null : copyCoordinates,

              icon: const Icon(Icons.copy),

              label: const Text('Copy Coordinates'),

              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Location is requested only when you '
              'press Detect Current Location.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget locationRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),

      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),

          Flexible(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
