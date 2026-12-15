import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/session_provider.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'my_harvesters_screen.dart';
import 'rent_requests_screen.dart';
import 'rent_status_screen.dart';
import 'total_income_screen.dart';

/// Owner (admin) side: Rent | Rent status | Total income | Harvesters
///
/// Each tab listens to Firestore on its own, so every tab updates in real time.
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _index = 0;
  late final String _uid;

  @override
  void initState() {
    super.initState();
    _uid = context.read<SessionProvider>().user!.uid;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          RentRequestsScreen(ownerId: _uid),
          RentStatusScreen(ownerId: _uid),
          TotalIncomeScreen(ownerId: _uid),
          MyHarvestersScreen(ownerId: _uid),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.navy,
        selectedItemColor: AppColors.orange,
        unselectedItemColor: Colors.white70,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.inbox), label: 'Rent'),
          BottomNavigationBarItem(icon: Icon(Icons.timelapse), label: 'Rent status'),
          BottomNavigationBarItem(icon: Icon(Icons.payments), label: 'Total income'),
          BottomNavigationBarItem(icon: Icon(Icons.agriculture), label: 'Harvesters'),
        ],
      ),
    );
  }
}

/// Navy app bar with the OWNER badge and a log out button.
PreferredSizeWidget ownerAppBar(BuildContext context, {required String title, String? subtitle}) {
  return AppBar(
    toolbarHeight: subtitle == null ? 60 : 72,
    title: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title),
        if (subtitle != null)
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w400, color: Colors.white70)),
      ],
    ),
    actions: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: AppColors.orange, borderRadius: BorderRadius.circular(8)),
        child: const Text('OWNER',
            style: TextStyle(
                color: AppColors.ownerInk, fontWeight: FontWeight.w800, fontSize: 12)),
      ),
      IconButton(
        tooltip: 'Log out',
        icon: const Icon(Icons.logout),
        onPressed: () async {
          final session = context.read<SessionProvider>();
          final ok = await confirmDialog(context,
              title: 'Log out', message: 'Log out of the owner panel?', confirmLabel: 'Log out');
          if (ok) await session.signOut();
        },
      ),
    ],
  );
}
