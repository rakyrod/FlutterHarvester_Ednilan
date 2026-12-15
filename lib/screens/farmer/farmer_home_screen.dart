import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/harvester.dart';
import '../../providers/session_provider.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'harvester_details_screen.dart';
import 'rent_request_screen.dart';

/// "Find a harvester" - Rent subsystem (farmer side).
/// Farmers only see harvesters in THEIR OWN municipality.
class FarmerHomeScreen extends StatelessWidget {
  /// Switches to the My rentals tab after a request is sent.
  final VoidCallback onOpenRentals;
  const FarmerHomeScreen({super.key, required this.onOpenRentals});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().user;
    if (user == null) return const SizedBox.shrink();

    // No location yet (e.g. first Google login): ask for it first.
    if (user.municipality.isEmpty) {
      return const _SetLocationScreen();
    }
    return _HarvesterList(
      municipality: user.municipality,
      barangay: user.barangay,
      onOpenRentals: onOpenRentals,
    );
  }
}

class _HarvesterList extends StatefulWidget {
  final String municipality;
  final String barangay;
  final VoidCallback onOpenRentals;
  const _HarvesterList({
    required this.municipality,
    required this.barangay,
    required this.onOpenRentals,
  });

  @override
  State<_HarvesterList> createState() => _HarvesterListState();
}

class _HarvesterListState extends State<_HarvesterList> {
  late Stream<List<Harvester>> _stream = _load();
  String _query = '';

  // Only harvesters whose service area is the farmer's municipality.
  Stream<List<Harvester>> _load() => Db.harvesters
          .where('municipality', isEqualTo: widget.municipality)
          .snapshots()
          .map((s) {
        final list = s.docs.map(Harvester.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  @override
  void didUpdateWidget(covariant _HarvesterList old) {
    super.didUpdateWidget(old);
    if (old.municipality != widget.municipality) _stream = _load();
  }

  List<Harvester> _filter(List<Harvester> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((h) =>
            h.barangay.toLowerCase().contains(q) || h.name.toLowerCase().contains(q))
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
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.place_outlined, size: 18, color: AppColors.muted),
              const SizedBox(width: 4),
              Expanded(
                child: Text('Harvesters in ${widget.municipality}',
                    style: const TextStyle(color: AppColors.muted)),
              ),
            ]),
            const FieldLabel('Search'),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Harvester name or barangay',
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
                title: _query.isEmpty
                    ? 'No harvesters in ${widget.municipality} yet'
                    : 'No harvesters found',
                message: _query.isEmpty
                    ? 'Owners in ${widget.municipality} will post their machines here. Check again later.'
                    : 'No harvester matches "$_query" in ${widget.municipality}.',
              ));
            } else {
              children.addAll(list.map((h) => _HarvesterCard(
                    harvester: h,
                    onOpen: () => pushThemed(
                        context,
                        HarvesterDetailsScreen(
                            harvesterId: h.id, onSent: widget.onOpenRentals)),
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

/// Asks the farmer for their municipality + barangay before showing harvesters.
class _SetLocationScreen extends StatefulWidget {
  const _SetLocationScreen();

  @override
  State<_SetLocationScreen> createState() => _SetLocationScreenState();
}

class _SetLocationScreenState extends State<_SetLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _municipality;
  String? _barangay;
  bool _saving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<SessionProvider>().updateLocation(
            municipality: _municipality!,
            barangay: _barangay!,
          );
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GoHarvest')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Where is your field?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'Choose your municipality and barangay. You can only rent harvesters '
              'that serve your municipality.',
              style: TextStyle(color: AppColors.muted),
            ),
            LocationFields(
              municipality: _municipality,
              barangay: _barangay,
              onMunicipalityChanged: (v) => setState(() {
                _municipality = v;
                _barangay = null;
              }),
              onBarangayChanged: (v) => setState(() => _barangay = v),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save location'),
            ),
          ],
        ),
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