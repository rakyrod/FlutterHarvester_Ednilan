import 'package:material_ui/material_ui.dart';

import '../../models/harvester.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'harvester_form_screen.dart';
import 'owner_shell.dart';
import 'set_dates_screen.dart';

/// Harvesters tab (Rent subsystem, owner side): posted machines,
/// edit, set dates, upload new.
class MyHarvestersScreen extends StatefulWidget {
  final String ownerId;
  const MyHarvestersScreen({super.key, required this.ownerId});

  @override
  State<MyHarvestersScreen> createState() => _MyHarvestersScreenState();
}

class _MyHarvestersScreenState extends State<MyHarvestersScreen> {
  late final Stream<List<Harvester>> _stream = Db.ownerHarvesters(widget.ownerId);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Harvester>>(
      stream: _stream,
      builder: (context, snap) {
        final list = snap.data ?? const <Harvester>[];

        Widget body;
        if (snap.hasError) {
          body = EmptyState(
              icon: Icons.wifi_off, title: 'Could not load', message: errorText(snap.error!));
        } else if (!snap.hasData) {
          body = const LoadingView();
        } else if (list.isEmpty) {
          body = const EmptyState(
            icon: Icons.agriculture,
            title: 'No harvesters posted',
            message: 'Tap "Upload new harvester" so farmers can find and rent it.',
          );
        } else {
          body = ListView(
            padding: const EdgeInsets.all(16),
            children: list.map((h) => _OwnerHarvesterCard(harvester: h)).toList(),
          );
        }

        return Scaffold(
          appBar: ownerAppBar(context,
              title: 'My harvesters',
              subtitle: '${list.length} machine${list.length == 1 ? '' : 's'} listed'),
          body: Column(children: [
            Expanded(child: body),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: ElevatedButton.icon(
                onPressed: () => pushThemed(context, const HarvesterFormScreen()),
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Upload new harvester'),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _OwnerHarvesterCard extends StatelessWidget {
  final Harvester harvester;
  const _OwnerHarvesterCard({required this.harvester});

  @override
  Widget build(BuildContext context) {
    final h = harvester;
    final booked = h.bookedLabel;
    return InfoCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhotoBox(url: h.photoUrl, height: 110),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Text(h.name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            booked == null
                ? const StatusChip('Available', ChipTone.green)
                : StatusChip(booked, ChipTone.yellow),
          ]),
          const SizedBox(height: 4),
          Text(
            '${peso(h.ratePerHectare)} / hectare · '
            '${h.operatorIncluded ? 'Operator included' : 'No operator'}',
            style: const TextStyle(color: AppColors.muted),
          ),
          Text(h.location, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => pushThemed(context, HarvesterFormScreen(existing: h)),
                child: const Text('Edit'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => pushThemed(context, SetDatesScreen(harvester: h)),
                child: const Text('Set dates'),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
