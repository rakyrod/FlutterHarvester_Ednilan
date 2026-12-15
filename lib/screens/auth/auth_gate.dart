import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../farmer/farmer_shell.dart';
// CHECK: change this if your owner home file has a different name.
import '../owner/owner_shell.dart';
import 'login_screen.dart';

/// First screen of the app.
/// Not logged in -> LoginScreen. Logged in -> farmer or owner side, based on role.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _Loading();
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        return _RoleRouter(key: ValueKey(user.uid), user: user);
      },
    );
  }
}

class _RoleRouter extends StatefulWidget {
  const _RoleRouter({super.key, required this.user});
  final User user;

  @override
  State<_RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<_RoleRouter> {
  late final Future<String> _role = _loadRole();

  Future<String> _loadRole() async {
    final ref =
        FirebaseFirestore.instance.collection('users').doc(widget.user.uid);
    final doc = await ref.get();

    // First Google sign-in: no profile yet, so create a farmer profile.
    if (!doc.exists) {
      await ref.set({
        'fullName': widget.user.displayName ?? '',
        'email': widget.user.email ?? '',
        'mobile': '',
        'barangay': '',
        'municipality': '',
        'role': 'farmer',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return 'farmer';
    }
    return (doc.data()?['role'] as String?) ?? 'farmer';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _role,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const _Loading();
        }
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Could not load your account. Check your internet connection.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => FirebaseAuth.instance.signOut(),
                      child: const Text('Back to login'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        // CHECK: change OwnerShell if your owner home class has another name.
        return snap.data == 'owner' ? const OwnerShell() : const FarmerShell();
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}