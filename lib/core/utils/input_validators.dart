/// Reusable input validation helpers for authentication and profile forms.
abstract final class InputValidators {
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _phonePattern = RegExp(r'^\+?[0-9\s\-]{7,15}$');

  static String? validateEmail(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Please enter your email address.';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  static String? validatePassword(String? value, {int minLength = 8}) {
    final String raw = value ?? '';
    if (raw.isEmpty) {
      return 'Please enter your password.';
    }
    if (raw.length < minLength) {
      return 'Password must be at least $minLength characters.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? validateFullName(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Please enter your full name.';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    return null;
  }

  /// Phone number is optional; when provided, validates basic digit structure.
  static String? validateOptionalPhone(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (!_phonePattern.hasMatch(trimmed)) {
      return 'Please enter a valid phone number or leave it blank.';
    }
    return null;
  }
}
