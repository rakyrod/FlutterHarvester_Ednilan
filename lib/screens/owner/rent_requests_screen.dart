import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/rental.dart';
import '../../services/db.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'owner_rental_card.dart';
import 'owner_shell.dart';

/// Rent tab: requests from farmers. Owner approves or declines,
/// and can clear requests that are already declined or done.
class RentRequestsScreen extends StatefulWidget {
  final String ownerId;
  const RentRequestsScreen({super.key, required this.ownerId});

  @override
  State<RentRequestsScreen> createState() => _RentRequestsScreenState();
}

class _RentRequestsScreenState extends State<RentRequestsScreen> {
  late final Stream<List<Rental>> _stream = Db.ownerRentals(widget.ownerId);
  final Set<String> _busy = {};

  static const _order = {
    RentalStatus.pending: 0,
    RentalStatus.approved: 1,
    RentalStatus.done: 2,
    RentalStatus.declined: 3,
  };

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

  Future<void> _decline(Rental r) async {
    final ok = await confirmDialog(context,
        title: 'Decline request',
        message: 'Decline ${r.farmerName}\'s request for ${longDate(r.harvestDate)}?',
        confirmLabel: 'Decline');
    if (ok) await _run(r, () => Db.declineRental(r), 'Request declined.');
  }

  Future<void> _clear(Rental r) async {
    final ok = await confirmDialog(context,
        title: 'Clear request',
        message: 'Remove ${r.farmerName}\'s request for ${longDate(r.harvestDate)} '
            'from the list? This cannot be undone.',
        confirmLabel: 'Clear');
    if (ok) {
      await _run(
        r,
        () => FirebaseFirestore.instance.collection('rentals').doc(r.id).delete(),
        'Request cleared.',
      );
    }
  }

  Future<void> _clearAllFinished(List<Rental> finished) async {
    final ok = await confirmDialog(context,
        title: 'Clear finished requests',
        message: 'Remove all ${finished.length} declined and done '
            'request${finished.length == 1 ? '' : 's'}? This cannot be undone.',
        confirmLabel: 'Clear all');
    if (!ok) return;
    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final r in finished) {
        batch.delete(FirebaseFirestore.instance.collection('rentals').doc(r.id));
      }
      await batch.commit();
      if (mounted) showSnack(context, 'Finished requests cleared.');
    } catch (e) {
      if (mounted) showSnack(context, errorText(e), error: true);
    }
  }

  Widget? _actionsFor(Rental r) {
    if (_busy.contains(r.id)) {
      return const Center(child: CircularProgressIndicator());
    }
    if (r.status == RentalStatus.pending) {
      return Row(children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () => _run(r, () => Db.approveRental(r),
                'Approved. ${shortDate(r.harvestDate)} is now booked.'),
            child: const Text('Approve'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _decline(r),
            child: const Text('Decline'),
          ),
        ),
      ]);
    }
    if (r.status == RentalStatus.declined || r.status == RentalStatus.done) {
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
    return null; // approved: active booking, nothing to clear
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Rental>>(
      stream: _stream,
      builder: (context, snap) {
        final rentals = [...?snap.data]
          ..sort((a, b) => (_order[a.status] ?? 9).compareTo(_order[b.status] ?? 9));
        final pending = rentals.where((r) => r.status == RentalStatus.pending).length;
        final finished = rentals
            .where((r) => r.status == RentalStatus.declined || r.status == RentalStatus.done)
            .toList();

        Widget body;
        if (snap.hasError) {
          body = _CenteredMessage(
            icon: Icons.wifi_off,
            title: 'Could not load requests',
            message: errorText(snap.error!),
          );
        } else if (!snap.hasData) {
          body = const Center(child: CircularProgressIndicator());
        } else if (rentals.isEmpty) {
          body = const _CenteredMessage(
            icon: Icons.inbox,
            title: 'No rent requests yet',
            message: 'Requests from farmers will appear here.',
          );
        } else {
          body = ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (finished.length > 1)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _clearAllFinished(finished),
                    icon: const Icon(Icons.clear_all),
                    label: Text('Clear ${finished.length} finished'),
                  ),
                ),
              ...rentals.map((r) => OwnerRentalCard(rental: r, actions: _actionsFor(r))),
            ],
          );
        }

        return Scaffold(
          appBar: ownerAppBar(context,
              title: 'Rent', subtitle: '$pending pending request${pending == 1 ? '' : 's'}'),
          body: body,
        );
      },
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