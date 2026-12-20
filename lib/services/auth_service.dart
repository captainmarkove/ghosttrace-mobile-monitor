import '../data/demo_data.dart';
import '../models/models.dart';

/// Simple in-memory authentication: sign in, register, sign out and the
/// validators used by the login and register forms.
class AuthService {
  AuthService._() : _users = List.of(buildUsers());

  static final AuthService instance = AuthService._();

  final List<AppUser> _users;
  AppUser? currentUser;

  List<AppUser> get demoUsers => List.unmodifiable(_users.take(3));

  /// Returns null when the sign in works, otherwise an error message.
  /// The delay imitates a network request, so the loading spinner is visible.
  Future<String?> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));
    final input = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email == input && user.password == password) {
        currentUser = user;
        return null;
      }
    }
    return 'Incorrect email or password.';
  }

  /// Returns null when the account was created, otherwise an error message.
  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    final input = email.trim().toLowerCase();
    if (_users.any((u) => u.email == input)) {
      return 'An account with this email already exists.';
    }
    _users.add(AppUser(
      name: name.trim(),
      email: input,
      password: password,
      role: role,
    ));
    return null;
  }

  void signOut() {
    currentUser = null;
  }

  // ---------------------------------------------------------------- validators

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter your full name';
    if (value.trim().length < 3) return 'Name must be at least 3 characters';
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter your email';
    final pattern = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
    if (!pattern.hasMatch(value.trim())) return 'Enter a valid email address';
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter a password';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? validateConfirm(String? value, String original) {
    if (value == null || value.isEmpty) return 'Confirm your password';
    if (value != original) return 'Passwords do not match';
    return null;
  }

  /// Used by the note and reason fields in dialogs and bottom sheets.
  static String? validateText(String? value,
      {int min = 5, String label = 'Note'}) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    if (value.trim().length < min) {
      return '$label must be at least $min characters';
    }
    return null;
  }
}
