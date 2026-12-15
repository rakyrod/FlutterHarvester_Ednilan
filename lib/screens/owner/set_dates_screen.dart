import 'package:material_ui/material_ui.dart';

import '../../models/harvester.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Owner marks dates as Free or Booked. Farmers see these on the
/// Harvester details page and cannot request a Booked date.
class SetDatesScreen extends StatefulWidget {
  final Harvester harvester;
  const SetDatesScreen({super.key, required this.harvester});

  @override
  State<SetDatesScreen> createState() => _SetDatesScreenState();
}

class _SetDatesScreenState extends State<SetDatesScreen> {
  late final Map<String, String> _dates;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final today = dateOnly(DateTime.now());
    // Keep only today and future dates.
    _dates = Map.fromEntries(widget.harvester.availability.entries.where((e) {
      final d = parseDateKey(e.key);
      return d != null && !d.isBefore(today);
    }));
  }

  List<String> get _sortedKeys => _dates.keys.toList()..sort();

  Future<void> _addDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _dates.putIfAbsent(dateKey(picked), () => Availability.free));
    }
  }

  void _addNextWeek() {
    final today = dateOnly(DateTime.now());
    setState(() {
      for (var i = 0; i < 7; i++) {
        _dates.putIfAbsent(dateKey(today.add(Duration(days: i))), () => Availability.free);
      }
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await Db.setAvailability(widget.harvester.id, _dates);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Dates saved. Farmers can see them now.')));
    } catch (e) {
      if (mounted) {
        showSnack(context, errorText(e), error: true);
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final keys = _sortedKeys;
    return Scaffold(
      appBar: AppBar(title: const Text('Set dates')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(widget.harvester.name,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(
                  'Farmers see these dates on the harvester details page. '
                  'Booked dates cannot be requested. Approving a request books its date automatically.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                        onPressed: _addDate, icon: const Icon(Icons.add), label: const Text('Add date')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                        onPressed: _addNextWeek, child: const Text('Add next 7 days')),
                  ),
                ]),
                const SizedBox(height: 12),
                if (keys.isEmpty)
                  const EmptyState(
                    icon: Icons.event,
                    title: 'No dates listed',
                    message: 'Add the dates your harvester can work.',
                  )
                else
                  InfoCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Column(
                      children: keys.map((k) {
                        final booked = _dates[k] == Availability.booked;
                        return Row(children: [
                          Expanded(child: Text(dayLabel(parseDateKey(k)!))),
                          ChoiceChip(
                            label: const Text('Free'),
                            selected: !booked,
                            onSelected: (_) => setState(() => _dates[k] = Availability.free),
                          ),
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: const Text('Booked'),
                            selected: booked,
                            onSelected: (_) => setState(() => _dates[k] = Availability.booked),
                          ),
                          IconButton(
                            tooltip: 'Remove date',
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => setState(() => _dates.remove(k)),
                          ),
                        ]);
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save dates'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
