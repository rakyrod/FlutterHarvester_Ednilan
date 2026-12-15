class Validators {
  static String? Function(String?) requiredField(String label) {
    return (v) => (v == null || v.trim().isEmpty) ? '$label is required' : null;
  }

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Email is required';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    return ok ? null : 'Enter a valid email';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  /// Philippine mobile number: 09XX XXX XXXX (spaces/dashes allowed).
  static String? mobile(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (digits.isEmpty) return 'Mobile number is required';
    if (!RegExp(r'^09\d{9}$').hasMatch(digits)) {
      return 'Use the format 09XX XXX XXXX';
    }
    return null;
  }

  static String? Function(String?) positiveNumber(String label) {
    return (v) {
      final value = double.tryParse((v ?? '').trim());
      if (v == null || v.trim().isEmpty) return '$label is required';
      if (value == null) return 'Enter a number';
      if (value <= 0) return '$label must be more than 0';
      return null;
    };
  }
}
