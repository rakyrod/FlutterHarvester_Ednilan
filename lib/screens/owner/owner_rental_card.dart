import 'package:material_ui/material_ui.dart';

import '../../models/rental.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// One rental request as the owner sees it. [actions] are the buttons
/// (Approve / Decline, or Mark as done).
class OwnerRentalCard extends StatelessWidget {
  final Rental rental;
  final Widget? actions;
  const OwnerRentalCard({super.key, required this.rental, this.actions});

  @override
  Widget build(BuildContext context) {
    final r = rental;
    final isEstimate = r.status == RentalStatus.pending;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(r.farmerName,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            StatusChip.forStatus(r.status),
          ]),
          const SizedBox(height: 4),
          Text('${shortDate(r.harvestDate)} · ${hectares(r.fieldSize)} · ${r.harvesterName}',
              style: const TextStyle(color: AppColors.muted)),
          Text('Field: ${r.location}',
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          if (r.notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Note: ${r.notes}', style: const TextStyle(fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text(isEstimate ? 'Estimated total' : 'Total')),
            Text(peso(r.total),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          ]),
          if (actions != null) ...[
            const SizedBox(height: 10),
            actions!,
          ],
        ],
      ),
    );
  }
}
