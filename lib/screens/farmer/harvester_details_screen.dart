import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/harvester.dart';
import '../../models/rental.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'rent_request_screen.dart';

class HarvesterDetailsScreen extends StatefulWidget {
  final String harvesterId;
  final VoidCallback onSent;
  const HarvesterDetailsScreen({super.key, required this.harvesterId, required this.onSent});

  @override
  State<HarvesterDetailsScreen> createState() => _HarvesterDetailsScreenState();
}

class _HarvesterDetailsScreenState extends State<HarvesterDetailsScreen> {
  // Live: if the owner books a date, it changes here right away.
  late final Stream<Harvester?> _stream = Db.harvester(widget.harvesterId);
  Stream<RatingSummary>? _ratingStream;

  Future<void> _contact(String scheme, String number) async {
    if (number.isEmpty) {
      showSnack(context, 'The owner has no mobile number listed.', error: true);
      return;
    }
    try {
      final ok = await launchUrl(Uri(scheme: scheme, path: number));
      if (!ok && mounted) showSnack(context, 'Could not open the $scheme app.', error: true);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not open the $scheme app.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Harvester details')),
      body: StreamBuilder<Harvester?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return EmptyState(
                icon: Icons.wifi_off, title: 'Could not load', message: errorText(snap.error!));
          }
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
            return const LoadingView();
          }
          final h = snap.data;
          if (h == null) {
            return const EmptyState(
                icon: Icons.agriculture,
                title: 'Harvester not found',
                message: 'The owner may have removed this listing.');
          }
          _ratingStream ??= Db.ownerRating(h.ownerId);
          final dates = h.upcomingDates().take(14).toList();

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    PhotoBox(url: h.photoUrl, height: 190),
                    const SizedBox(height: 14),
                    Text(h.name,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                    Text('Owner: ${h.ownerName} · ${h.location}',
                        style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 4),
                    StreamBuilder<RatingSummary>(
                      stream: _ratingStream,
                      builder: (context, r) {
                        final s = r.data;
                        if (s == null || s.count == 0) {
                          return const Text('No ratings yet',
                              style: TextStyle(color: AppColors.muted, fontSize: 13));
                        }
                        return Row(children: [
                          const Icon(Icons.star, size: 18, color: AppColors.gold),
                          const SizedBox(width: 4),
                          Text('${s.average.toStringAsFixed(1)} owner rating '
                              '(${s.count} ${s.count == 1 ? 'rental' : 'rentals'})'),
                        ]);
                      },
                    ),
                    const SizedBox(height: 14),
                    InfoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Expanded(
                                child: Text('Rate', style: TextStyle(fontWeight: FontWeight.w700))),
                            Text('${peso(h.ratePerHectare)} / hectare',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ]),
                          const SizedBox(height: 4),
                          Text(h.operatorIncluded ? 'Operator included' : 'Operator not included',
                              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                          if (h.description.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(h.description),
                          ],
                        ],
                      ),
                    ),
                    InfoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Availability',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          if (dates.isEmpty)
                            const Text(
                              'The owner has not listed dates yet. You can still send a request for your harvest date.',
                              style: TextStyle(color: AppColors.muted),
                            )
                          else
                            ...dates.map((e) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(children: [
                                    Expanded(child: Text(dayLabel(e.key))),
                                    e.value
                                        ? const StatusChip('Booked', ChipTone.yellow)
                                        : const StatusChip('Free', ChipTone.green),
                                  ]),
                                )),
                        ],
                      ),
                    ),
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _contact('tel', h.ownerMobile),
                          icon: const Icon(Icons.call),
                          label: const Text('Call'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _contact('sms', h.ownerMobile),
                          icon: const Icon(Icons.sms),
                          label: const Text('Message'),
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: ElevatedButton(
                    onPressed: () => pushThemed(
                        context, RentRequestScreen(harvester: h, onSent: widget.onSent)),
                    child: const Text('Rent this harvester'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
