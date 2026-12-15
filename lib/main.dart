import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/session_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/farmer/farmer_shell.dart';
import 'screens/owner/owner_shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const GoHarvestApp());
}

class GoHarvestApp extends StatelessWidget {
  const GoHarvestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SessionProvider(),
      child: MaterialApp(
        title: 'GoHarvest',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.farmer,
        home: const RootGate(),
      ),
    );
  }
}

/// Decides which side of the app to show:
///   not logged in      -> one login screen for everyone
///   farmer logged in   -> Home / My rentals / Profile
///   owner logged in    -> Rent / Rent status / Total income / Harvesters
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    if (session.initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = session.user;
    if (user == null) return const LoginScreen();
    if (user.isOwner) {
      return Theme(data: AppTheme.owner, child: OwnerShell(key: ValueKey(user.uid)));
    }
    return Theme(data: AppTheme.farmer, child: FarmerShell(key: ValueKey(user.uid)));
  }
}