import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

const _green = Color(0xFF3D6B45);
const _cream = Color(0xFFF4F1E6);
const _muted = Color(0xFF5C5B53);
const _border = Color(0xFFC9C5B5);

/// Sign-up for FARMERS only.
/// Harvester owner accounts are created by the admin.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _municipality;
  String? _barangay;
  bool _hidePw = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await context.read<SessionProvider>().register(
            fullName: _name.text,
            email: _email.text,
            password: _password.text,
            role: UserRole.farmer, // sign-up is always a farmer
            mobile: _mobile.text,
            municipality: _municipality!,
            barangay: _barangay!,
          );
      if (!mounted) return;
      // Close this screen; RootGate is already showing the farmer side.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not create your account. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _field(String hint, IconData icon, {Widget? suffix}) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: 1.5),
        );
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: b(_border),
      focusedBorder: b(_green),
      errorBorder: b(Colors.red.shade700),
      focusedErrorBorder: b(Colors.red.shade700),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(backgroundColor: _cream, elevation: 0),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Create an account',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text('Sign up to find and rent harvesters for your field.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: _muted)),
                    const SizedBox(height: 6),
                    _label('Full name'),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _field('Juan Dela Cruz', Icons.person_outline),
                      validator: (v) =>
                          (v?.trim().isEmpty ?? true) ? 'Enter your full name.' : null,
                    ),
                    _label('Mobile number'),
                    TextFormField(
                      controller: _mobile,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: _field('09XXXXXXXXX', Icons.phone_outlined),
                      validator: (v) => RegExp(r'^09\d{9}$').hasMatch(v?.trim() ?? '')
                          ? null
                          : 'Enter an 11-digit number starting with 09.',
                    ),
                    LocationFields(
                      municipality: _municipality,
                      barangay: _barangay,
                      onMunicipalityChanged: (v) => setState(() {
                        _municipality = v;
                        _barangay = null;
                      }),
                      onBarangayChanged: (v) => setState(() => _barangay = v),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'You can only rent harvesters in your municipality.',
                        style: TextStyle(fontSize: 13, color: _muted),
                      ),
                    ),
                    _label('Email'),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: _field('you@example.com', Icons.mail_outline),
                      validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(v?.trim() ?? '')
                          ? null
                          : "That doesn't look like an email address.",
                    ),
                    _label('Password'),
                    TextFormField(
                      controller: _password,
                      obscureText: _hidePw,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _register(),
                      decoration: _field(
                        'At least 6 characters',
                        Icons.lock_outline,
                        suffix: TextButton(
                          onPressed: () => setState(() => _hidePw = !_hidePw),
                          child: Text(_hidePw ? 'Show' : 'Hide'),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.length < 6) ? 'Use at least 6 characters.' : null,
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: const Color(0xFFFCEDEC),
                            borderRadius: BorderRadius.circular(12)),
                        child: Text(_error!,
                            style: const TextStyle(color: Color(0xFF8C1D18), fontSize: 14)),
                      ),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      height: 56,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          shape:
                              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _loading ? null : _register,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white))
                            : const Text('Create account',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Harvester owner accounts are created by the GoHarvest admin.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: _muted)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Already have an account? ',
                            style: TextStyle(color: _muted)),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Log in',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}