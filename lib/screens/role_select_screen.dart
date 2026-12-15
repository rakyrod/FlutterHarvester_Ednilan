import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'farmer/farmer_login_screen.dart';
import 'owner/owner_login_screen.dart';

/// First screen: pick which side of GoHarvest to use.
class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  void _open(BuildContext context, ThemeData theme, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Theme(data: theme, child: screen),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 32),
            const Icon(Icons.agriculture, size: 64, color: AppColors.green),
            const SizedBox(height: 12),
            const Text('GoHarvest',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.green)),
            const SizedBox(height: 6),
            const Text('Rent a palay harvester near you',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 40),
            const Text('Who are you?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.grass,
              color: AppColors.green,
              title: 'Farmer / rice field owner',
              subtitle: 'Find and rent a harvester for your field',
              onTap: () => _open(context, AppTheme.farmer, const FarmerLoginScreen()),
            ),
            _RoleCard(
              icon: Icons.agriculture,
              color: AppColors.navy,
              title: 'Harvester owner',
              subtitle: 'Post your harvesters, manage rentals and income',
              onTap: () => _open(context, AppTheme.owner, const OwnerLoginScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color, width: 1.5),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: color,
                  child: Icon(icon, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16, color: color)),
                      const SizedBox(height: 4),
                      Text(subtitle, style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
