import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../firebase_options.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/fonnte_otp_service.dart';
import 'app_controller.dart';

/// Autentikasi: Firebase (email + Google), Fonnte (OTP WhatsApp),
/// otherwise mode lokal (akun disimpan di memori, tanpa Google).
class Auth {
  static bool firebaseOn = false;
  static String? initError;
  static final user = ValueNotifier<AppUser?>(null);
  static final _local = <String, ({String name, String pass})>{};
  static final _phoneNames = <String, String>{};
  static FonnteOtpService _otpService = FonnteOtpService();

  /// Untuk pengujian unit dengan mock client / clock.
  @visibleForTesting
  static void setOtpServiceForTest(FonnteOtpService service) {
    _otpService = service;
  }

  /// Nama untuk sapaan "Halo, ...!"
  static String get name => user.value?.name ?? 'Tamu';
  static String get email => user.value?.email ?? '';
  static String get phone {
    final p = user.value?.phone ?? '';
    if (p.isNotEmpty) return p;
    return firebaseOn ? (FirebaseAuth.instance.currentUser?.phoneNumber ?? '') : '';
  }
  static bool get isAdmin => adminEmails.contains(email.toLowerCase());

  static String get userKey {
    final u = user.value;
    if (u == null) return '';
    return FirestoreService.buildUserKey(
      firebaseUid: firebaseOn ? FirebaseAuth.instance.currentUser?.uid : null,
      user: u,
    );
  }

  static String _authProviderFor(AppUser u) {
    if (u.phone.isNotEmpty && u.email.isEmpty) return 'whatsapp_fonnte';
    if (u.google) return 'google';
    return 'email';
  }

  static AppUser _from(User u) {
    final mail = u.email ?? '';
    final n = (u.displayName?.trim().isNotEmpty ?? false)
        ? u.displayName!.trim()
        : (mail.contains('@')
            ? mail.split('@').first
            : (u.phoneNumber ?? 'Pengguna'));
    final g = !u.providerData
        .any((p) => p.providerId == 'password'); // true = tidak punya sandi (Google / nomor HP)
    return AppUser(n, mail, google: g, phone: u.phoneNumber ?? '');
  }

  static Future<void> init() async {
    try {
      final appFb = await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseOn = true;
      initError = null;
      FirestoreService.init(firebaseReady: true);
      debugPrint('Firebase & Firestore terhubung: ${appFb.options.projectId}');
      await app.loadCatalog();
      final u = FirebaseAuth.instance.currentUser; // sesi tersimpan -> masuk otomatis
      if (u != null) {
        user.value = _from(u);
        await app.loadForUser(userKey, isAdmin: isAdmin);
      }
    } catch (e) {
      firebaseOn = false;
      FirestoreService.init(firebaseReady: false);
      initError = e.toString();
      debugPrint('Firebase init gagal: $e');
    }
  }

  static String _msg(FirebaseAuthException e) {
    final msg = e.message ?? '';
    if (e.code == 'configuration-not-found' ||
        msg.contains('CONFIGURATION_NOT_FOUND')) {
      return 'Firebase Authentication belum diaktifkan di Firebase Console '
          '(buka Build -> Authentication -> Get started).';
    }
    return switch (e.code) {
      'email-already-in-use' => 'Email sudah terdaftar, silakan masuk.',
      'invalid-email' => 'Format email tidak valid.',
      'weak-password' => 'Kata sandi terlalu lemah (min. 6 karakter).',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Email atau kata sandi salah.',
      'too-many-requests' => 'Terlalu banyak percobaan, coba lagi nanti.',
      'network-request-failed' => 'Tidak ada koneksi internet.',
      'account-exists-with-different-credential' =>
        'Email ini terdaftar dengan metode masuk lain.',
      'invalid-verification-code' => 'Kode OTP salah.',
      'session-expired' => 'Kode OTP kedaluwarsa, kirim ulang kode.',
      'invalid-phone-number' => 'Nomor HP tidak valid.',
      'quota-exceeded' => 'Kuota SMS hari ini habis, coba lagi nanti.',
      'operation-not-allowed' =>
        'Metode login ini belum diaktifkan di Firebase Console '
            '(Authentication -> Sign-in method).',
      'billing-not-enabled' =>
        'OTP SMS asli butuh Blaze Plan. Untuk Spark Plan (gratis), '
            'pakai Phone numbers for testing di Firebase Console.',
      'popup-closed-by-user' ||
      'canceled' ||
      'web-context-canceled' =>
        'Login Google dibatalkan.',
      'popup-blocked' =>
        'Popup login Google diblokir browser. Izinkan popup lalu coba lagi.',
      'unauthorized-domain' =>
        'Domain belum diizinkan di Firebase Console '
            '(Authentication -> Settings -> Authorized domains).',
      _ => 'Gagal: ${e.message ?? e.code}',
    };
  }

  static Future<void> register(String username, String mail, String pass) async {
    username = username.trim();
    mail = mail.trim().toLowerCase();
    if (username.length < 3) throw AuthException('Username minimal 3 karakter.');
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      throw AuthException('Format email tidak valid.');
    }
    if (pass.length < 6) throw AuthException('Kata sandi minimal 6 karakter.');
    if (firebaseOn) {
      try {
        final c = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: mail, password: pass);
        await c.user!.updateDisplayName(username);
        await c.user!.reload();
        user.value = AppUser(username, mail);
        await FirestoreService.saveUserProfile(
          userKey: userKey,
          user: user.value!,
          authProvider: 'email',
        );
        await app.loadForUser(userKey, isAdmin: isAdmin);
      } on FirebaseAuthException catch (e) {
        throw AuthException(_msg(e));
      }
    } else {
      if (_local.containsKey(mail)) {
        throw AuthException('Email sudah terdaftar, silakan masuk.');
      }
      _local[mail] = (name: username, pass: pass);
      user.value = AppUser(username, mail);
    }
  }

  static Future<void> login(String mail, String pass) async {
    mail = mail.trim().toLowerCase();
    if (mail.isEmpty || pass.isEmpty) {
      throw AuthException('Isi email dan kata sandi.');
    }

    // Login cepat akun admin yang dikonfigurasi di constants.dart (adminAccounts)
    final presetAdminPass = adminAccounts[mail];
    if (presetAdminPass != null && pass == presetAdminPass) {
      if (firebaseOn) {
        try {
          final c = await FirebaseAuth.instance
              .signInWithEmailAndPassword(email: mail, password: pass);
          user.value = _from(c.user!);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
            try {
              final c = await FirebaseAuth.instance
                  .createUserWithEmailAndPassword(email: mail, password: pass);
              await c.user!.updateDisplayName('Admin');
              await c.user!.reload();
              user.value = AppUser('Admin', mail);
            } catch (_) {
              user.value = AppUser('Admin', mail);
            }
          } else {
            user.value = AppUser('Admin', mail);
          }
        }
      } else {
        user.value = AppUser('Admin', mail);
      }
      await FirestoreService.saveUserProfile(
        userKey: userKey,
        user: user.value!,
        authProvider: 'email',
      );
      await app.loadForUser(userKey, isAdmin: isAdmin);
      return;
    }

    if (firebaseOn) {
      try {
        final c = await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: mail, password: pass);
        user.value = _from(c.user!);
        await FirestoreService.saveUserProfile(
          userKey: userKey,
          user: user.value!,
          authProvider: 'email',
        );
        await app.loadForUser(userKey, isAdmin: isAdmin);
      } on FirebaseAuthException catch (e) {
        throw AuthException(_msg(e));
      }
    } else {
      final a = _local[mail];
      if (a == null || a.pass != pass) {
        throw AuthException(
            'Email atau kata sandi salah. Belum punya akun? Daftar dulu.');
      }
      user.value = AppUser(a.name, mail);
    }
  }

  static Future<void> google() async {
    if (!firebaseOn) {
      throw AuthException(
          'Login Google butuh Firebase. Jalankan "flutterfire configure" (lihat README).');
    }
    try {
      final p = GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});
      final c = kIsWeb
          ? await FirebaseAuth.instance.signInWithPopup(p)
          : await FirebaseAuth.instance.signInWithProvider(p);
      user.value = _from(c.user!);
      await FirestoreService.saveUserProfile(
        userKey: userKey,
        user: user.value!,
        authProvider: 'google',
      );
      await app.loadForUser(userKey, isAdmin: isAdmin);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_msg(e));
    }
  }

  static Future<void> updateName(String n) async {
    n = n.trim();
    if (n.length < 3) throw AuthException('Username minimal 3 karakter.');
    final u = user.value;
    if (u == null) throw AuthException('Sesi pengguna tidak ditemukan.');
    final cu = firebaseOn ? FirebaseAuth.instance.currentUser : null;
    if (cu != null) {
      try {
        await cu.updateDisplayName(n);
        await cu.reload();
      } on FirebaseAuthException catch (e) {
        throw AuthException(_msg(e));
      }
    } else if (u.phone.isNotEmpty) {
      _phoneNames[u.phone] = n;
    } else {
      final a = _local[u.email];
      if (a != null) _local[u.email] = (name: n, pass: a.pass);
    }
    user.value = AppUser(n, u.email, google: u.google, phone: u.phone);
    await FirestoreService.saveUserProfile(
      userKey: userKey,
      user: user.value!,
      authProvider: _authProviderFor(user.value!),
    );
  }

  static Future<void> changePassword(String oldPass, String newPass) async {
    if (oldPass.isEmpty) throw AuthException('Isi kata sandi lama.');
    if (newPass.length < 6) {
      throw AuthException('Kata sandi baru minimal 6 karakter.');
    }
    final u = user.value;
    if (u == null) throw AuthException('Sesi pengguna tidak ditemukan.');
    if (u.google) {
      throw AuthException('Akun ini tidak menggunakan kata sandi.');
    }
    final cu = firebaseOn ? FirebaseAuth.instance.currentUser : null;
    if (cu != null) {
      try {
        await cu.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: u.email, password: oldPass));
        await cu.updatePassword(newPass);
      } on FirebaseAuthException catch (e) {
        throw AuthException(e.code == 'wrong-password' ||
                e.code == 'invalid-credential'
            ? 'Kata sandi lama salah.'
            : _msg(e));
      }
    } else {
      final a = _local[u.email];
      if (a == null || a.pass != oldPass) {
        throw AuthException('Kata sandi lama salah.');
      }
      _local[u.email] = (name: a.name, pass: newPass);
    }
  }

  static Future<void> resetPassword(String mail) async {
    mail = mail.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      throw AuthException('Format email tidak valid.');
    }
    if (!firebaseOn) {
      throw AuthException('Reset sandi lewat email butuh Firebase (lihat README).');
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: mail);
    } on FirebaseAuthException catch (e) {
      throw AuthException(
          e.code == 'user-not-found' ? 'Email belum terdaftar.' : _msg(e));
    }
  }

  // ───────── Login nomor HP (OTP WhatsApp lewat Fonnte) ─────────

  /// 08123456789 / 8123456789 / 628123456789 -> +628123456789
  static String normalizePhone(String raw) =>
      FonnteOtpService.normalizePhone(raw);

  static bool get hasActiveOtp => _otpService.hasActiveSession;
  static int get otpResendSecondsLeft => _otpService.remainingResendSeconds;

  static void clearOtpSession() => _otpService.clearSession();

  static Future<String> sendOtp(String phone, {bool resend = false}) async {
    return _otpService.sendOtp(phone, resend: resend);
  }

  static Future<void> verifyOtp(String code, {String? phone}) async {
    // Verifikasi OTP murni lewat Fonnte (tidak memakai Firebase Phone Auth)
    final verifiedPhone = _otpService.verifyOtp(code, phone: phone);
    final initialUser = AppUser(
      _phoneNames[verifiedPhone] ?? verifiedPhone,
      '',
      google: true,
      phone: verifiedPhone,
    );
    final key = FirestoreService.buildUserKey(user: initialUser);

    // Ambil nama tersimpan dari Firestore bila user pernah login sebelumnya
    var displayName = initialUser.name;
    final savedDoc = await FirestoreService.loadUserDoc(key);
    final savedName = (savedDoc?['name'] as String?)?.trim();
    if (savedName != null && savedName.isNotEmpty) {
      displayName = savedName;
      _phoneNames[verifiedPhone] = savedName;
    }

    user.value = AppUser(
      displayName,
      '',
      google: true,
      phone: verifiedPhone,
    );
    await FirestoreService.saveUserProfile(
      userKey: key,
      user: user.value!,
      authProvider: 'whatsapp_fonnte',
    );
    await app.loadForUser(key, isAdmin: isAdmin);
  }

  static Future<void> logout() async {
    _otpService.clearSession();
    if (firebaseOn && FirebaseAuth.instance.currentUser != null) {
      await FirebaseAuth.instance.signOut();
    }
    user.value = null;
  }
}
