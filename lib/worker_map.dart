import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'geo.dart' show kmLabel;
import 'main.dart' show kBg, kCard, kGreen;
import 'request_page.dart';

class WorkerPin {
  final String id;
  final String name;
  final String job;
  final String place;
  final String availability;
  final double lat;
  final double lng;
  final double? km;
  const WorkerPin({
    required this.id,
    required this.name,
    required this.job,
    required this.place,
    required this.availability,
    required this.lat,
    required this.lng,
    this.km,
  });
}

Color pinColor(String a) => a == 'available'
    ? Colors.greenAccent.shade400
    : (a == 'busy' ? Colors.orangeAccent : Colors.grey);

String pinLabel(String a) =>
    a == 'available' ? 'متاح الآن' : (a == 'busy' ? 'مشغول' : 'غير متاح');

class WorkersMap extends StatelessWidget {
  final List<WorkerPin> pins;
  final double? meLat;
  final double? meLng;
  const WorkersMap({super.key, required this.pins, this.meLat, this.meLng});

  void _open(BuildContext context, WorkerPin p) {
    showModalBottomSheet(
      context: context,
      backgroundColor: kCard,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.name,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (p.job.isNotEmpty)
              Text(p.job, style: const TextStyle(color: kGreen, fontSize: 16)),
            if (p.place.isNotEmpty)
              Text(p.place, style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.circle, size: 10, color: pinColor(p.availability)),
                const SizedBox(width: 6),
                Text(pinLabel(p.availability)),
                if (p.km != null) ...[
                  const SizedBox(width: 14),
                  const Icon(Icons.near_me_outlined,
                      size: 14, color: Colors.white60),
                  const SizedBox(width: 4),
                  Text(kmLabel(p.km!)),
                ],
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RequestPage(
                      workerId: p.id,
                      name: p.name,
                      job: p.job,
                      place: p.place,
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: kGreen,
                foregroundColor: kBg,
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.send_outlined),
              label: const Text('اطلب الخدمة'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final points = pins.map((p) => LatLng(p.lat, p.lng)).toList();
    final hasMe = meLat != null && meLng != null;
    final fit = !hasMe && points.length > 1;
    final center = hasMe
        ? LatLng(meLat!, meLng!)
        : (points.isNotEmpty ? points.first : const LatLng(15.5, 32.5));
    final zoom = hasMe || points.length == 1 ? 11.0 : 5.5;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          FlutterMap(
            key: ValueKey(
                '${points.length}-${hasMe ? meLat : 0}-${points.isEmpty ? 0 : points.first.latitude}'),
            options: fit
                ? MapOptions(
                    initialCameraFit: CameraFit.coordinates(
                      coordinates: points,
                      padding: const EdgeInsets.all(60),
                      maxZoom: 12,
                    ),
                  )
                : MapOptions(initialCenter: center, initialZoom: zoom),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.amilak.amilak_alayna',
              ),
              MarkerLayer(
                markers: [
                  if (hasMe)
                    Marker(
                      point: LatLng(meLat!, meLng!),
                      width: 24,
                      height: 24,
                      child: const Icon(Icons.circle,
                          color: Colors.blueAccent, size: 20),
                    ),
                  for (final p in pins)
                    Marker(
                      point: LatLng(p.lat, p.lng),
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: () => _open(context, p),
                        child: Icon(Icons.location_on,
                            color: pinColor(p.availability), size: 44),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const Positioned(
            left: 8,
            bottom: 6,
            child: Text(
              '© OpenStreetMap',
              style: TextStyle(
                  fontSize: 10,
                  color: Colors.black87,
                  backgroundColor: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
