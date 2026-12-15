import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/session_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/common.dart';

/// "Forgot password?" - sends a Firebase password reset link.
Future<void> showForgotPasswordDialog(BuildContext context, String initialEmail) {
  final controller = TextEditingController(text: initialEmail);
  final formKey = GlobalKey<FormState>();
  final session = context.read<SessionProvider>();
  final messenger = ScaffoldMessenger.of(context);

  return showDialog(
    context: context,
    builder: (dialogContext) {
      var sending = false;
      return StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: const Text('Reset password'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter your registered email. We will send you a reset link.'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(hintText: 'you@email.com'),
                  validator: Validators.email,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: sending
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() => sending = true);
                      try {
                        await session.resetPassword(controller.text);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        messenger.showSnackBar(const SnackBar(
                            content: Text('Password reset link sent. Check your email.')));
                      } catch (e) {
                        setState(() => sending = false);
                        messenger.showSnackBar(SnackBar(
                          content: Text(errorText(e)),
                          backgroundColor: Colors.red.shade700,
                        ));
                      }
                    },
              child: const Text('Send link'),
            ),
          ],
        ),
      );
    },
  );
}
