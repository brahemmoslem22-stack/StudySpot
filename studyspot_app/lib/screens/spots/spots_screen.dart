import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../location.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'spot_details_screen.dart';

/// List (or map) of coworking spaces, cafés and libraries.
class SpotsScreen extends StatefulWidget {
  const SpotsScreen({super.key, this.guest = false});
  final bool guest;
  @override
  State<SpotsScreen> createState() => _SpotsScreenState();
}

class _SpotsScreenState extends State<SpotsScreen> {
  final _search = TextEditingController();
  String? _type; // COWORKING, CAFE, LIBRARY
  bool _openNow = false;
  bool _hasSeats = false;
  bool _nearby = false;
  bool _showMap = false;
  double? _lat, _lng;
  Future<List<Spot>>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = api
          .get(
            '/spots',
            query: {
              'q': _search.text.trim(),
              'type': _type,
              'openNow': _openNow ? 'true' : null,
              'hasSeats': _hasSeats ? 'true' : null,
              'lat': _nearby ? _lat : null,
              'lng': _nearby ? _lng : null,
              'radiusKm': _nearby ? 30 : null,
            },
          )
          .then(
            (res) =>
                (res['spots'] as List).map((s) => Spot.fromJson(s)).toList(),
          );
    });
  }

  Future<void> _toggleNearby() async {
    if (_nearby) {
      _nearby = false;
      return _reload();
    }
    final pos = await currentPosition();
    if (pos == null) {
      if (mounted) {
        showMessage(
          context,
          'Turn on location to see spots near you',
          error: true,
        );
      }
      return;
    }
    _lat = pos.latitude;
    _lng = pos.longitude;
    _nearby = true;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  if (widget.guest)
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: BackSquare(),
                    ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Find a spot',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Coworking spaces, cafés and libraries',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  _SquareIcon(
                    icon: _showMap ? Icons.view_list : Icons.map_outlined,
                    onTap: () => setState(() => _showMap = !_showMap),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _reload(),
                decoration: InputDecoration(
                  hintText: 'Search by name or city',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 64,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                children: [
                  for (final t in const [
                    (null, 'All'),
                    ('COWORKING', 'Coworking'),
                    ('CAFE', 'Cafés'),
                    ('LIBRARY', 'Libraries'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoicePill(
                        label: t.$2,
                        selected: _type == t.$1,
                        onTap: () {
                          _type = t.$1;
                          _reload();
                        },
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoicePill(
                      label: 'Nearby',
                      selected: _nearby,
                      onTap: _toggleNearby,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoicePill(
                      label: 'Open now',
                      selected: _openNow,
                      onTap: () {
                        _openNow = !_openNow;
                        _reload();
                      },
                    ),
                  ),
                  ChoicePill(
                    label: 'Free seats',
                    selected: _hasSeats,
                    onTap: () {
                      _hasSeats = !_hasSeats;
                      _reload();
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Spot>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return EmptyState(
                      icon: Icons.cloud_off,
                      title: 'Could not load spots',
                      message: snap.error.toString(),
                      action: OutlinedButton(
                        onPressed: _reload,
                        child: const Text('Try again'),
                      ),
                    );
                  }
                  final spots = snap.data!;
                  if (spots.isEmpty) {
                    return const EmptyState(
                      icon: Icons.search_off,
                      title: 'No spots found',
                      message: 'Try other filters.',
                    );
                  }
                  if (_showMap) return _SpotsMap(spots: spots, onOpen: _open);
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: spots.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (_, i) => SpotCard(
                        spot: spots[i],
                        onTap: () => _open(spots[i]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(Spot s) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => SpotDetailsScreen(spotId: s.id)));
    _reload();
  }
}

class SpotCard extends StatelessWidget {
  const SpotCard({super.key, required this.spot, this.onTap});
  final Spot spot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (spot.type) {
      'CAFE' => Icons.local_cafe,
      'LIBRARY' => Icons.local_library,
      _ => Icons.business_center,
    };
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: spot.photos.isNotEmpty
                ? Image.network(
                    spot.photos.first,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        _IconBox(icon: icon, name: spot.name),
                  )
                : _IconBox(icon: icon, name: spot.name),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spot.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill.specialty(spot.typeLabel),
                    if (spot.openNow == true)
                      const Pill(
                        'Open',
                        background: AppColors.teal,
                        bold: true,
                      ),
                    if (spot.openNow == false)
                      const Pill(
                        'Closed',
                        background: AppColors.coral,
                        bold: true,
                      ),
                    if (spot.seatsAvailable != null)
                      Pill.level('${spot.seatsAvailable} seats free'),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [
                          spot.city.isEmpty ? spot.address : spot.city,
                          if (spot.distanceKm != null) '${spot.distanceKm} km',
                        ].where((s) => s.isNotEmpty).join(' · '),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon, required this.name});
  final IconData icon;
  final String name;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.forName(name);
    return Container(
      width: 64,
      height: 64,
      color: c,
      child: Icon(icon, color: AppColors.onAvatar(c)),
    );
  }
}

class _SquareIcon extends StatelessWidget {
  const _SquareIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 54,
          height: 54,
          child: Icon(icon, color: AppColors.ink),
        ),
      ),
    );
  }
}

/// OpenStreetMap map with one marker per spot.
class _SpotsMap extends StatelessWidget {
  const _SpotsMap({required this.spots, required this.onOpen});
  final List<Spot> spots;
  final void Function(Spot) onOpen;

  @override
  Widget build(BuildContext context) {
    final located = spots.where((s) => s.lat != null && s.lng != null).toList();
    final center = located.isNotEmpty
        ? LatLng(located.first.lat!, located.first.lng!)
        : const LatLng(36.8065, 10.1815); // Tunis
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: FlutterMap(
          options: MapOptions(initialCenter: center, initialZoom: 12),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'tn.studyspot.studyspot_app',
            ),
            MarkerLayer(
              markers: [
                for (final s in located)
                  Marker(
                    point: LatLng(s.lat!, s.lng!),
                    width: 44,
                    height: 44,
                    child: GestureDetector(
                      onTap: () => onOpen(s),
                      child: Icon(
                        Icons.location_on,
                        size: 44,
                        color: s.openNow == false
                            ? AppColors.coral
                            : AppColors.blue,
                      ),
                    ),
                  ),
              ],
            ),
            SimpleAttributionLayer.singleLink(
              text: '© OpenStreetMap contributors',
            ),
          ],
        ),
      ),
    );
  }
}
