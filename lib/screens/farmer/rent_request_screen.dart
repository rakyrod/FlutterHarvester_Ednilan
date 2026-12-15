import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../models/harvester.dart';
import '../../models/rental.dart';
import '../../providers/session_provider.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../utils/validators.dart';
import '../../widgets/common.dart';

/// Rent request form. Estimated total = field size x rate per hectare.
/// Farmers can only rent harvesters in their own municipality.
class RentRequestScreen extends StatefulWidget {
  final Harvester harvester;
  final VoidCallback onSent;
  const RentRequestScreen({super.key, required this.harvester, required this.onSent});

  @override
  State<RentRequestScreen> createState() => _RentRequestScreenState();
}

class _RentRequestScreenState extends State<RentRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fieldSize = TextEditingController();
  final _dateText = TextEditingController();
  final _notes = TextEditingController();
  String? _barangay;
  DateTime? _harvestDate;
  bool _sending = false;

  Harvester get h => widget.harvester;
  double get _size => double.tryParse(_fieldSize.text.trim()) ?? 0;
  double get _total => _size > 0 ? _size * h.ratePerHectare : 0;

  @override
  void initState() {
    super.initState();
    // Start with the farmer's own barangay from their profile.
    final user = context.read<SessionProvider>().user;
    final barangays = AppConfig.locations[h.municipality] ?? const <String>[];
    _barangay = (user != null && barangays.contains(user.barangay)) ? user.barangay : null;
  }

  @override
  void dispose() {
    _fieldSize.dispose();
    _dateText.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final last = today.add(const Duration(days: 365));
    // The first selectable day must not be a booked day.
    var initial = _harvestDate ?? today;
    while (h.isBookedOn(initial) && initial.isBefore(last)) {
      initial = initial.add(const Duration(days: 1));
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: last,
      helpText: 'Harvest date (booked days are disabled)',
      selectableDayPredicate: (d) => !h.isBookedOn(d),
    );
    if (picked != null) {
      setState(() {
        _harvestDate = picked;
        _dateText.text = longDate(picked);
      });
    }
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<SessionProvider>().user!;
    if (user.municipality != h.municipality) {
      showSnack(context, 'You can only rent harvesters in ${user.municipality}.', error: true);
      return;
    }
    setState(() => _sending = true);
    try {
      await Db.createRental(Rental(
        farmerId: user.uid,
        farmerName: user.fullName,
        ownerId: h.ownerId,
        harvesterId: h.id,
        harvesterName: h.name,
        ratePerHectare: h.ratePerHectare,
        municipality: h.municipality,
        barangay: _barangay!,
        fieldSize: _size,
        harvestDate: _harvestDate!,
        notes: _notes.text.trim(),
        total: _total,
      ));
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).popUntil((r) => r.isFirst);
      widget.onSent();
      messenger.showSnackBar(SnackBar(
          content: Text('Rent request sent to ${h.ownerName}. Status: Pending.')));
    } catch (e) {
      if (mounted) {
        showSnack(context, errorText(e), error: true);
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().user;
    if (user != null && user.municipality != h.municipality) {
      return Scaffold(
        appBar: AppBar(title: const Text('Rent request')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off_outlined, size: 56, color: AppColors.muted),
                const SizedBox(height: 16),
                const Text('Outside your area',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  '${h.name} only serves ${h.municipality}. '
                  'You can only rent harvesters in ${user.municipality.isEmpty ? 'your municipality' : user.municipality}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Rent request')),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('${h.name} · ${peso(h.ratePerHectare)} / hectare',
                      style: const TextStyle(color: AppColors.muted)),
                  const FieldLabel('Municipality'),
                  InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.lock_outline),
                      helperText: 'This harvester only serves this municipality.',
                    ),
                    child: Text(h.municipality),
                  ),
                  const FieldLabel('Barangay of your field'),
                  DropdownButtonFormField<String>(
                    value: _barangay,
                    isExpanded: true,
                    hint: const Text('Select barangay'),
                    items: (AppConfig.locations[h.municipality] ?? const <String>[])
                        .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                        .toList(),
                    onChanged: (v) => setState(() => _barangay = v),
                    validator: (v) => v == null ? 'Select a barangay' : null,
                  ),
                  const FieldLabel('Field size (hectares)'),
                  TextFormField(
                    controller: _fieldSize,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(hintText: 'e.g. 2.5'),
                    validator: Validators.positiveNumber('Field size'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const FieldLabel('Harvest date'),
                  TextFormField(
                    controller: _dateText,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                      hintText: 'Select date',
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    validator: (_) {
                      if (_harvestDate == null) return 'Harvest date is required';
                      if (h.isBookedOn(_harvestDate!)) {
                        return 'This harvester is booked on that date';
                      }
                      return null;
                    },
                  ),
                  const FieldLabel('Notes (optional)'),
                  TextFormField(
                    controller: _notes,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(hintText: 'Add a note for the owner'),
                  ),
                  const SizedBox(height: 16),
                  InfoCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Estimated total',
                                  style: TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(
                                _size > 0
                                    ? '${hectares(_size)} × ${peso(h.ratePerHectare)}'
                                    : 'Enter your field size',
                                style: const TextStyle(color: AppColors.muted, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Text(peso(_total),
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                      ],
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
                  onPressed: _sending ? null : _send,
                  child: _sending
                      ? const SizedBox(
                          width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Send rent request'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}