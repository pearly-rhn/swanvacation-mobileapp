class AppUser {
  final String name, email, phone;
  final bool google; // true bila akun tanpa sandi (Google / OTP WhatsApp)
  const AppUser(
    this.name,
    this.email, {
    this.google = false,
    this.phone = '',
  });
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}
