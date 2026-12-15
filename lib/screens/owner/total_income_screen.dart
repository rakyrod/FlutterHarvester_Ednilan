import 'package:material_ui/material_ui.dart';

import '../../models/harvester.dart';
import '../../models/rental.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'owner_shell.dart';

/// Total Income subsystem: sum of totals of rentals marked Done.
/// Pending, approved and declined rentals are not counted.
class TotalIncomeScreen extends StatefulWidget {
  final String ownerId;
  const TotalIncomeScreen({super.key, required this.ownerId});

  @override
  State<TotalIncomeScreen> createState() => _TotalIncomeScreenState();
}

class _TotalIncomeScreenState extends State<TotalIncomeScreen> {
  late final Stream<List<Rental>> _rentals = Db.ownerRentals(widget.ownerId);
  late final Stream<List<Harvester>> _harvesters = Db.ownerHarvesters(widget.ownerId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ownerAppBar(context, title: 'GoHarvest', subtitle: 'Owner dashboard'),
      body: StreamBuilder<List<Rental>>(
        stream: _rentals,
        builder: (context, rSnap) {
          return StreamBuilder<List<Harvester>>(
            stream: _harvesters,
            builder: (context, hSnap) {
              if (rSnap.hasError) {
                return EmptyState(
                    icon: Icons.wifi_off, title: 'Could not load', message: errorText(rSnap.error!));
              }
              if (!rSnap.hasData) return const LoadingView();

              final rentals = rSnap.data!;
              final done = rentals.where((r) => r.status == RentalStatus.done).toList();
              final pendingCount =
                  rentals.where((r) => r.status == RentalStatus.pending).length;
              final income = done.fold<double>(0, (sum, r) => sum + r.total);
              final machines = hSnap.data?.length ?? 0;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text('Total income',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  InfoCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('From rentals marked Done',
                          style: TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Text(peso(income),
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  Row(children: [
                    Expanded(child: _Stat(label: 'Done rentals', value: '${done.length}')),
                    const SizedBox(width: 8),
                    Expanded(child: _Stat(label: 'Pending', value: '$pendingCount')),
                    const SizedBox(width: 8),
                    Expanded(child: _Stat(label: 'Machines', value: '$machines')),
                  ]),
                  InfoCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Recent rentals', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      if (done.isEmpty)
                        const Text('No finished rentals yet.',
                            style: TextStyle(color: AppColors.muted))
                      else
                        ...done.take(20).map((r) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(children: [
                                Expanded(
                                  child: Text(
                                      '${shortDate(r.harvestDate)} · ${r.farmerName} · ${hectares(r.fieldSize)}'),
                                ),
                                Text(peso(r.total),
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                              ]),
                            )),
                    ]),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => InfoCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        ]),
      );
}
