/// Shared form validators for StaySync authentication screens.
class AuthValidators {
  AuthValidators._();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Validates an email address or institutional ID (e.g. Student/Warden ID).
  static String? validateIdentifier(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your email or ID';
    }
    if (trimmed.contains('@')) {
      if (!_emailRegex.hasMatch(trimmed)) {
        return 'Please enter a valid email address';
      }
      return null;
    }
    if (trimmed.length < 3 || trimmed.contains(' ')) {
      return 'ID must be at least 3 characters without spaces';
    }
    return null;
  }

  /// Validates a login password (non-empty and at least 6 characters).
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }
}
