import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/rental.dart';
import '../../services/db.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'owner_rental_card.dart';
import 'owner_shell.dart';

/// Rent status tab: approved and done rentals.
/// Approved: Mark as done or Cancel booking.
/// Done: Clear (remove from the list).
class RentStatusScreen extends StatefulWidget {
  final String ownerId;
  const RentStatusScreen({super.key, required this.ownerId});

  @override
  State<RentStatusScreen> createState() => _RentStatusScreenState();
}

class _RentStatusScreenState extends State<RentStatusScreen> {
  late final Stream<List<Rental>> _stream = Db.ownerRentals(widget.ownerId);
  final Set<String> _busy = {};

  Future<void> _run(Rental r, Future<void> Function() action, String doneMessage) async {
    setState(() => _busy.add(r.id));
    try {
      await action();
      if (mounted) showSnack(context, doneMessage);
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(r.id));
    }
  }

  Future<void> _markDone(Rental r) async {
    final ok = await confirmDialog(context,
        title: 'Mark as done',
        message: 'Is the harvest for ${r.farmerName} finished? '
            '${peso(r.total)} will be added to your total income.',
        confirmLabel: 'Mark as done');
    if (ok) {
      await _run(r, () => Db.markDone(r),
          'Rental marked as done. ${peso(r.total)} added to income.');
    }
  }

  Future<void> _cancel(Rental r) async {
    final ok = await confirmDialog(context,
        title: 'Cancel booking',
        message: 'Cancel ${r.farmerName}\'s booking for ${longDate(r.harvestDate)}? '
            'It will be marked as declined.',
        confirmLabel: 'Cancel booking');
    if (ok) await _run(r, () => Db.declineRental(r), 'Booking cancelled.');
  }

  Future<void> _clear(Rental r) async {
    final ok = await confirmDialog(context,
        title: 'Clear rental',
        message: 'Remove ${r.farmerName}\'s finished rental for ${longDate(r.harvestDate)} '
            'from the list? This cannot be undone.',
        confirmLabel: 'Clear');
    if (ok) {
      await _run(
        r,
        () => FirebaseFirestore.instance.collection('rentals').doc(r.id).delete(),
        'Rental cleared.',
      );
    }
  }

  Widget? _actionsFor(Rental r) {
    if (_busy.contains(r.id)) {
      return const Center(child: CircularProgressIndicator());
    }
    if (r.status == RentalStatus.approved) {
      return Row(children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () => _markDone(r),
            child: const Text('Mark as done'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _cancel(r),
            child: const Text('Cancel'),
          ),
        ),
      ]);
    }
    if (r.status == RentalStatus.done) {
      return Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: () => _clear(r),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Clear'),
          style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
        ),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ownerAppBar(context, title: 'Rent status', subtitle: 'Approved and done'),
      body: StreamBuilder<List<Rental>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return _CenteredMessage(
              icon: Icons.wifi_off,
              title: 'Could not load',
              message: errorText(snap.error!),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          // Approved first (they need action), then done.
          final approved =
              snap.data!.where((r) => r.status == RentalStatus.approved).toList()
                ..sort((a, b) => a.harvestDate.compareTo(b.harvestDate));
          final done = snap.data!.where((r) => r.status == RentalStatus.done).toList();
          final list = [...approved, ...done];

          if (list.isEmpty) {
            return const _CenteredMessage(
              icon: Icons.timelapse,
              title: 'Nothing to track yet',
              message: 'Approved rentals show here. Mark them as done after the harvest.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: list
                .map((r) => OwnerRentalCard(rental: r, actions: _actionsFor(r)))
                .toList(),
          );
        },
      ),
    );
  }
}

/// Icon + title + message in the exact middle of the page.
class _CenteredMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _CenteredMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 56, color: Colors.black45),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}