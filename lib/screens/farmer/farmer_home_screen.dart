import 'package:material_ui/material_ui.dart';

import '../../models/harvester.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'harvester_details_screen.dart';
import 'rent_request_screen.dart';

/// "Find a harvester" - Rent subsystem (farmer side).
class FarmerHomeScreen extends StatefulWidget {
  /// Switches to the My rentals tab after a request is sent.
  final VoidCallback onOpenRentals;
  const FarmerHomeScreen({super.key, required this.onOpenRentals});

  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen> {
  late final Stream<List<Harvester>> _stream = Db.allHarvesters();
  String _query = '';

  List<Harvester> _filter(List<Harvester> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((h) =>
            h.municipality.toLowerCase().contains(q) ||
            h.barangay.toLowerCase().contains(q) ||
            h.name.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GoHarvest')),
      body: StreamBuilder<List<Harvester>>(
        stream: _stream,
        builder: (context, snap) {
          final children = <Widget>[
            const Text('Find a harvester',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const Text('Rent a palay harvester near you',
                style: TextStyle(color: AppColors.muted)),
            const FieldLabel('Search'),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Municipality or barangay',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 14),
          ];

          if (snap.hasError) {
            children.add(EmptyState(
              icon: Icons.wifi_off,
              title: 'Could not load harvesters',
              message: errorText(snap.error!),
            ));
          } else if (!snap.hasData) {
            children.add(const LoadingView());
          } else {
            final list = _filter(snap.data!);
            if (list.isEmpty) {
              children.add(EmptyState(
                icon: Icons.agriculture,
                title: _query.isEmpty ? 'No harvesters posted yet' : 'No harvesters found',
                message: _query.isEmpty
                    ? 'Check again later. Owners in the province will post their machines here.'
                    : 'No harvester in "$_query". Try another municipality or barangay.',
              ));
            } else {
              children.addAll(list.map((h) => _HarvesterCard(
                    harvester: h,
                    onOpen: () => pushThemed(
                        context, HarvesterDetailsScreen(harvesterId: h.id, onSent: widget.onOpenRentals)),
                    onRent: () => pushThemed(
                        context, RentRequestScreen(harvester: h, onSent: widget.onOpenRentals)),
                  )));
            }
          }

          return ListView(padding: const EdgeInsets.all(16), children: children);
        },
      ),
    );
  }
}

class _HarvesterCard extends StatelessWidget {
  final Harvester harvester;
  final VoidCallback onOpen;
  final VoidCallback onRent;

  const _HarvesterCard({required this.harvester, required this.onOpen, required this.onRent});

  @override
  Widget build(BuildContext context) {
    final h = harvester;
    final booked = h.bookedLabel;
    return InfoCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhotoBox(url: h.photoUrl, height: 130),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(h.name,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              booked == null
                  ? const StatusChip('Available', ChipTone.green)
                  : StatusChip(booked, ChipTone.yellow),
            ],
          ),
          const SizedBox(height: 4),
          Text('Owner: ${h.ownerName} · ${h.location}',
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text('${peso(h.ratePerHectare)} / hectare',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              ElevatedButton(style: compactButton(), onPressed: onRent, child: const Text('Rent')),
            ],
          ),
        ],
      ),
    );
  }
}
