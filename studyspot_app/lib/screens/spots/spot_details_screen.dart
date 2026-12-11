import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../owner/claim_spot_screen.dart';
import '../owner/edit_spot_screen.dart';

class SpotDetailsScreen extends StatefulWidget {
  const SpotDetailsScreen({super.key, required this.spotId});
  final String spotId;
  @override
  State<SpotDetailsScreen> createState() => _SpotDetailsScreenState();
}

class _SpotDetailsScreenState extends State<SpotDetailsScreen> {
  final _loader = GlobalKey<LoaderState<Spot>>();

  Future<Spot> _load() async =>
      Spot.fromJson((await api.get('/spots/${widget.spotId}'))['spot']);

  void _openUrl(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Loader<Spot>(
        key: _loader,
        load: _load,
        builder: (context, spot, reload) {
          final isOwnerAccount = session.user?.isOwner == true;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _Header(spot: spot),
                    if (spot.photos.isNotEmpty)
                      SizedBox(
                        height: 150,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                          scrollDirection: Axis.horizontal,
                          itemCount: spot.photos.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(
                              spot.photos[i],
                              width: 200,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 200,
                                color: AppColors.blueLight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (spot.description.isNotEmpty)
                            Text(
                              spot.description,
                              style: const TextStyle(fontSize: 16, height: 1.5),
                            ),
                          if (spot.place.isNotEmpty)
                            InfoRow(
                              icon: Icons.place_outlined,
                              title: spot.place,
                              subtitle: spot.lat != null
                                  ? 'Open in maps'
                                  : null,
                              onTap: spot.lat != null
                                  ? () => _openUrl(
                                      'https://www.google.com/maps/search/?api=1&query=${spot.lat},${spot.lng}',
                                    )
                                  : null,
                            ),
                          InfoRow(
                            icon: Icons.schedule,
                            title: spot.openingHours.isEmpty
                                ? 'Opening hours unknown'
                                : spot.openingHours,
                            subtitle: spot.openNow == null
                                ? null
                                : (spot.openNow! ? 'Open now' : 'Closed now'),
                          ),
                          if (spot.seatsTotal != null ||
                              spot.seatsAvailable != null)
                            InfoRow(
                              icon: Icons.event_seat_outlined,
                              title:
                                  '${spot.seatsAvailable ?? '?'} of ${spot.seatsTotal ?? '?'} seats free',
                              subtitle: 'Updated by the owner',
                            ),
                          if (spot.phone.isNotEmpty)
                            InfoRow(
                              icon: Icons.phone_outlined,
                              title: spot.phone,
                              onTap: () => _openUrl('tel:${spot.phone}'),
                            ),
                          if (spot.email.isNotEmpty)
                            InfoRow(
                              icon: Icons.mail_outline,
                              title: spot.email,
                              onTap: () => _openUrl('mailto:${spot.email}'),
                            ),
                          if (spot.website.isNotEmpty)
                            InfoRow(
                              icon: Icons.language,
                              title: spot.website,
                              onTap: () => _openUrl(
                                spot.website.startsWith('http')
                                    ? spot.website
                                    : 'https://${spot.website}',
                              ),
                            ),
                          if (spot.prices.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text(
                              'Prices',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            for (final p in spot.prices)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(p.label)),
                                    Text(
                                      p.price,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          if (spot.amenities.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text(
                              'Amenities',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final a in spot.amenities)
                                  Pill.specialty(a),
                              ],
                            ),
                          ],
                          const SizedBox(height: 18),
                          Text(
                            switch (spot.source) {
                              'OSM' => 'Data from OpenStreetMap contributors.',
                              'WORKIN' => 'Data collected from workin.space.',
                              'CURATED' when spot.sourceUrl.isEmpty && spot.hasOwner =>
                                'Claimed and managed by its owner.',
                              'CURATED' when spot.sourceUrl.isEmpty =>
                                'Listed by Study Spot. Is this your space? Claim it with "This is my spot".',
                              'CURATED' => 'Contact details checked on the space\'s official website.',
                              _ => 'Added by the owner.',
                            },
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (isOwnerAccount && spot.isMine)
                _BottomButton(
                  label: 'Edit spot and availability',
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditSpotScreen(spot: spot),
                      ),
                    );
                    reload();
                  },
                )
              else if (isOwnerAccount &&
                  !spot.hasOwner &&
                  spot.claimChannels.isNotEmpty)
                _BottomButton(
                  label: 'This is my spot',
                  onPressed: () async {
                    final claimed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => ClaimSpotScreen(spot: spot),
                      ),
                    );
                    if (claimed == true) reload();
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.spot});
  final Spot spot;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.blue,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 8,
        24,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              BackSquare(onDark: true),
              Expanded(
                child: Text(
                  'Spot details',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              SizedBox(width: 52),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            spot.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeaderPill(spot.typeLabel),
              if (spot.city.isNotEmpty) _HeaderPill(spot.city),
              if (spot.openNow != null)
                _HeaderPill(spot.openNow! ? 'Open now' : 'Closed'),
              if (spot.isMine) const _HeaderPill('Your spot'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    ),
  );
}

/// One line of the details: icon, title, optional subtitle, divider below.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.blue),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16)),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  const _BottomButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    padding: EdgeInsets.fromLTRB(
      24,
      14,
      24,
      14 + MediaQuery.of(context).padding.bottom,
    ),
    child: FilledButton(onPressed: onPressed, child: Text(label)),
  );
}
