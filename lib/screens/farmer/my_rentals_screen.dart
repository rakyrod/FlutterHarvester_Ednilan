import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/rental.dart';
import '../../providers/session_provider.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Rent Status subsystem (farmer side). Updates in real time when the owner
/// approves, declines or marks a rental done.
class MyRentalsScreen extends StatefulWidget {
  const MyRentalsScreen({super.key});

  @override
  State<MyRentalsScreen> createState() => _MyRentalsScreenState();
}

class _MyRentalsScreenState extends State<MyRentalsScreen> {
  late final Stream<List<Rental>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = Db.farmerRentals(context.read<SessionProvider>().user!.uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My rentals')),
      body: StreamBuilder<List<Rental>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return EmptyState(
                icon: Icons.wifi_off, title: 'Could not load rentals', message: errorText(snap.error!));
          }
          if (!snap.hasData) return const LoadingView();
          final rentals = snap.data!;
          if (rentals.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long,
              title: 'No rentals yet',
              message: 'Find a harvester on the Home tab and send a rent request.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: rentals.map((r) => _RentalCard(rental: r)).toList(),
          );
        },
      ),
    );
  }
}

class _RentalCard extends StatelessWidget {
  final Rental rental;
  const _RentalCard({required this.rental});

  @override
  Widget build(BuildContext context) {
    final r = rental;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(r.harvesterName,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            StatusChip.forStatus(r.status),
          ]),
          const SizedBox(height: 4),
          Text('${shortDate(r.harvestDate)} · ${hectares(r.fieldSize)} · ${peso(r.total)}',
              style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 10),
          if (r.status == RentalStatus.declined)
            const Text(
              'The owner declined this request. You can send a request to another harvester.',
              style: TextStyle(color: Color(0xFF9B2C2C)),
            )
          else
            ProgressSteps(status: r.status),
          if (r.status == RentalStatus.done) ...[
            const SizedBox(height: 12),
            if (r.rated)
              Row(children: [
                const Text('You rated the owner  '),
                ...List.generate(
                  5,
                  (i) => Icon(i < (r.rating ?? 0) ? Icons.star : Icons.star_border,
                      size: 18, color: AppColors.gold),
                ),
              ])
            else
              FilledButton(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => RateOwnerDialog(rental: r),
                ),
                child: const Text('Rate owner'),
              ),
          ],
        ],
      ),
    );
  }
}

class RateOwnerDialog extends StatefulWidget {
  final Rental rental;
  const RateOwnerDialog({super.key, required this.rental});

  @override
  State<RateOwnerDialog> createState() => _RateOwnerDialogState();
}

class _RateOwnerDialogState extends State<RateOwnerDialog> {
  int _stars = 0;
  final _comment = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Db.rateOwner(widget.rental, _stars, _comment.text);
      if (mounted) Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Thank you! Your rating was submitted.')));
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(
          SnackBar(content: Text(errorText(e)), backgroundColor: Colors.red.shade700));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rate owner'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('How was your rental of ${widget.rental.harvesterName}?'),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (i) => IconButton(
                onPressed: () => setState(() => _stars = i + 1),
                icon: Icon(i < _stars ? Icons.star : Icons.star_border,
                    color: AppColors.gold, size: 32),
              ),
            ),
          ),
          TextField(
            controller: _comment,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'Comment (optional)'),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: (_stars == 0 || _saving) ? null : _submit,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
