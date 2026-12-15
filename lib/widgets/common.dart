import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../models/rental.dart';
import '../theme.dart';
import '../utils/format.dart';

// ---------------- Messages ----------------

String errorText(Object e) {
  if (e is StateError) return e.message;
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') {
      return 'You are not allowed to do that. Check the Firestore rules.';
    }
    if (e.code == 'unavailable') {
      return 'No internet connection. Please try again.';
    }
    return e.message ?? 'Something went wrong.';
  }
  return e.toString();
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? Colors.red.shade700 : null,
    ));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Yes',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(confirmLabel)),
      ],
    ),
  );
  return ok ?? false;
}

// ---------------- Layout pieces ----------------

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 12),
        child: Text(text,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      );
}

class InfoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const InfoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  const EmptyState({super.key, required this.icon, required this.title, required this.message});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          children: [
            Icon(icon, size: 48, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted)),
          ],
        ),
      );
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
}

/// Shown above the login and register forms.
class AuthHeader extends StatelessWidget {
  final String? subtitle;
  final String? badge;
  final bool rounded;
  const AuthHeader({super.key, this.subtitle, this.badge, this.rounded = true});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 28, 20, 24),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: rounded
            ? const BorderRadius.vertical(bottom: Radius.circular(22))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('GoHarvest',
              style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: const TextStyle(color: Colors.white, fontSize: 15)),
          ],
          if (badge != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(badge!,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------- Status chips ----------------

enum ChipTone { green, yellow, blue, red }

class StatusChip extends StatelessWidget {
  final String label;
  final ChipTone tone;
  const StatusChip(this.label, this.tone, {super.key});

  factory StatusChip.forStatus(String status) {
    switch (status) {
      case RentalStatus.approved:
        return const StatusChip('Approved', ChipTone.blue);
      case RentalStatus.done:
        return const StatusChip('Done', ChipTone.green);
      case RentalStatus.declined:
        return const StatusChip('Declined', ChipTone.red);
      default:
        return const StatusChip('Pending', ChipTone.yellow);
    }
  }

  @override
  Widget build(BuildContext context) {
    const colors = {
      ChipTone.green: (Color(0xFFDCEBD8), Color(0xFF2F5E33)),
      ChipTone.yellow: (Color(0xFFFBEFC9), Color(0xFF7A5600)),
      ChipTone.blue: (Color(0xFFDDE4F0), Color(0xFF22355A)),
      ChipTone.red: (Color(0xFFF6DADA), Color(0xFF9B2C2C)),
    };
    final (bg, fg) = colors[tone]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

// ---------------- Photo ----------------

class PhotoBox extends StatelessWidget {
  final String url;
  final double height;
  const PhotoBox({super.key, required this.url, this.height = 140});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final fill = Color.alphaBlend(primary.withAlpha(35), Colors.white);
    Widget placeholder(Widget child) =>
        Container(color: fill, alignment: Alignment.center, child: child);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: url.isEmpty
            ? placeholder(Text('Harvester photo',
                style: TextStyle(color: primary, fontWeight: FontWeight.w600)))
            : Image.network(
                cloudinaryThumb(url),
                fit: BoxFit.cover,
                loadingBuilder: (c, child, progress) => progress == null
                    ? child
                    : placeholder(const SizedBox(
                        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                errorBuilder: (c, e, s) =>
                    placeholder(Icon(Icons.agriculture, size: 40, color: primary)),
              ),
      ),
    );
  }
}

// ---------------- Rental progress (Pending > Approved > Done) ----------------

class ProgressSteps extends StatelessWidget {
  final String status;
  const ProgressSteps({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    const steps = ['Pending', 'Approved', 'Done'];
    final reached = switch (status) {
      RentalStatus.done => 3,
      RentalStatus.approved => 2,
      _ => 1,
    };
    return Row(
      children: List.generate(3, (i) {
        final on = i < reached;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 2 ? 4 : 0),
            child: Column(
              children: [
                Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: on ? primary : const Color(0xFFDEDBD0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Text(steps[i],
                    style: TextStyle(
                      fontSize: 12,
                      color: on ? primary : AppColors.muted,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                    )),
              ],
            ),
          ),
        );
      }),
    );
  }
}

// ---------------- Municipality + barangay dropdowns ----------------

class LocationFields extends StatelessWidget {
  final String? municipality;
  final String? barangay;
  final ValueChanged<String?> onMunicipalityChanged;
  final ValueChanged<String?> onBarangayChanged;

  const LocationFields({
    super.key,
    required this.municipality,
    required this.barangay,
    required this.onMunicipalityChanged,
    required this.onBarangayChanged,
  });

  @override
  Widget build(BuildContext context) {
    final towns = AppConfig.locations.keys.toList();
    final m = towns.contains(municipality) ? municipality : null;
    final barangays = m == null ? const <String>[] : AppConfig.locations[m]!;
    final b = barangays.contains(barangay) ? barangay : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Municipality'),
        DropdownButtonFormField<String>(
          initialValue: m,
          isExpanded: true,
          hint: const Text('Select municipality'),
          items: towns.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: onMunicipalityChanged,
          validator: (v) => v == null ? 'Select a municipality' : null,
        ),
        const FieldLabel('Barangay'),
        DropdownButtonFormField<String>(
          key: ValueKey('brgy-$m'),
          initialValue: b,
          isExpanded: true,
          hint: Text(m == null ? 'Select a municipality first' : 'Select barangay'),
          items: barangays.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: m == null ? null : onBarangayChanged,
          validator: (v) => v == null ? 'Select a barangay' : null,
        ),
      ],
    );
  }
}

/// Small button style for buttons that sit inside a Row without Expanded.
ButtonStyle compactButton() => ElevatedButton.styleFrom(
      minimumSize: const Size(84, 44),
      padding: const EdgeInsets.symmetric(horizontal: 20),
    );
