import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/user_model.dart';

class _OtpSession {
  final String phone;
  final String code;
  final DateTime sentAt;
  final DateTime expiresAt;
  int attempts = 0;

  _OtpSession({
    required this.phone,
    required this.code,
    required this.sentAt,
    required this.expiresAt,
  });
}

/// Layanan pengiriman & verifikasi OTP WhatsApp melalui API Fonnte.
class FonnteOtpService {
  static const int otpLength = 6;
  static const Duration otpExpiry = Duration(minutes: 5);
  static const Duration resendCooldown = Duration(seconds: 60);
  static const int maxVerifyAttempts = 5;
  static const int maxSendRequests = 5;
  static const Duration sendWindow = Duration(minutes: 15);
  static const Duration requestTimeout = Duration(seconds: 15);
  static const String _placeholderToken = 'ISI_TOKEN_FONNTE_DI_SINI';

  final http.Client _client;
  final String _token;
  final DateTime Function() _now;
  final String Function() _codeGenerator;

  _OtpSession? _session;
  final List<DateTime> _sendTimestamps = [];

  FonnteOtpService({
    http.Client? client,
    String? token,
    DateTime Function()? now,
    String Function()? codeGenerator,
  })  : _client = client ?? http.Client(),
        _token = token ?? fonnteToken,
        _now = now ?? DateTime.now,
        _codeGenerator = codeGenerator ?? _generateSecureOtp;

  static String _generateSecureOtp() {
    final rng = Random.secure();
    final value = 100000 + rng.nextInt(900000);
    return value.toString();
  }

  /// Normalisasi nomor HP Indonesia ke format E.164:
  /// 08123456789 / 8123456789 / 628123456789 -> +628123456789
  static String normalizePhone(String raw) {
    final p = raw.replaceAll(RegExp(r'[\s\-().]'), '');
    if (p.isEmpty) return '';
    if (p.startsWith('+')) return p;
    if (p.startsWith('0')) return '+62${p.substring(1)}';
    if (p.startsWith('62')) return '+$p';
    return '+62$p';
  }

  /// Format target untuk API Fonnte (tanpa tanda '+'), contoh: 628123456789
  static String toFonnteTarget(String normalizedPhone) =>
      normalizedPhone.startsWith('+')
          ? normalizedPhone.substring(1)
          : normalizedPhone;

  bool get hasActiveSession =>
      _session != null && !_now().isAfter(_session!.expiresAt);

  String? get activePhone => _session?.phone;

  int get remainingResendSeconds {
    final s = _session;
    if (s == null) return 0;
    final elapsed = _now().difference(s.sentAt);
    final left = resendCooldown.inSeconds - elapsed.inSeconds;
    return left > 0 ? left : 0;
  }

  /// Kirim OTP 6 digit ke WhatsApp tujuan menggunakan Fonnte API.
  /// Mengembalikan nomor HP yang telah dinormalisasi (`+62...`).
  Future<String> sendOtp(String rawPhone, {bool resend = false}) async {
    final token = _token.trim();
    if (token.isEmpty || token == _placeholderToken) {
      throw AuthException(
        'Token Fonnte belum diatur. Isi token device Fonnte di lib/core/constants.dart.',
      );
    }

    if (rawPhone.trim().isEmpty) {
      throw AuthException('Masukkan nomor WhatsApp terlebih dahulu.');
    }

    final normalized = normalizePhone(rawPhone);
    if (!RegExp(r'^\+62\d{8,13}$').hasMatch(normalized)) {
      throw AuthException(
        'Nomor WhatsApp tidak valid. Contoh: 081234567890',
      );
    }

    final current = _now();

    // Cek jeda kirim ulang agar tidak spam
    final existing = _session;
    if (existing != null && existing.phone == normalized) {
      final elapsed = current.difference(existing.sentAt);
      if (elapsed < resendCooldown) {
        final wait = resendCooldown.inSeconds - elapsed.inSeconds;
        throw AuthException(
          'Tunggu $wait detik sebelum mengirim ulang kode OTP.',
        );
      }
    }

    // Batasi jumlah permintaan OTP dalam jendela waktu tertentu
    _sendTimestamps.removeWhere((t) => current.difference(t) >= sendWindow);
    if (_sendTimestamps.length >= maxSendRequests) {
      throw AuthException(
        'Terlalu banyak permintaan OTP. Silakan coba lagi beberapa menit lagi.',
      );
    }

    final otp = _codeGenerator();
    final target = toFonnteTarget(normalized);
    final message = '*$storeName*\n\n'
        'Kode OTP kamu adalah: *$otp*\n\n'
        'Berlaku selama ${otpExpiry.inMinutes} menit. '
        'Jangan bagikan kode ini kepada siapa pun.';

    http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(fonnteApiUrl),
            headers: {'Authorization': token},
            body: {
              'target': target,
              'message': message,
              'countryCode': '62',
              'connectOnly': 'true',
            },
          )
          .timeout(requestTimeout);
    } on TimeoutException {
      throw AuthException(
        'Koneksi ke server WhatsApp timeout. Periksa internet lalu coba lagi.',
      );
    } on SocketException {
      throw AuthException(
        'Tidak ada koneksi internet. Periksa jaringanmu lalu coba lagi.',
      );
    } on http.ClientException {
      throw AuthException(
        'Gagal terhubung ke server Fonnte. Periksa koneksi internetmu.',
      );
    } catch (e) {
      throw AuthException('Gagal mengirim OTP via WhatsApp: $e');
    }

    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } on FormatException {
      // Ditangani di bawah berdasarkan statusCode
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final reason = (body?['reason'] ?? body?['detail'] ?? '').toString();
      if (reason.isNotEmpty) {
        throw AuthException(_mapFonnteReason(reason));
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException(
          'Token Fonnte tidak valid atau ditolak server. Periksa token device di dashboard Fonnte.',
        );
      }
      if (response.statusCode == 429) {
        throw AuthException(
          'Terlalu banyak permintaan ke server Fonnte. Coba lagi sebentar lagi.',
        );
      }
      if (response.statusCode >= 500) {
        throw AuthException(
          'Server Fonnte sedang bermasalah (HTTP ${response.statusCode}). Coba lagi nanti.',
        );
      }
      throw AuthException(
        'Gagal mengirim OTP (HTTP ${response.statusCode}). Coba lagi nanti.',
      );
    }

    if (body == null) {
      throw AuthException('Respon dari server Fonnte tidak valid.');
    }

    final ok = body['status'] == true;
    if (!ok) {
      final reason = (body['reason'] ?? body['detail'] ?? '').toString();
      throw AuthException(_mapFonnteReason(reason));
    }

    _session = _OtpSession(
      phone: normalized,
      code: otp,
      sentAt: current,
      expiresAt: current.add(otpExpiry),
    );
    _sendTimestamps.add(current);
    return normalized;
  }

  /// Verifikasi kode OTP 6 digit yang dimasukkan pengguna.
  /// Mengembalikan nomor HP yang terverifikasi (`+62...`).
  String verifyOtp(String rawCode, {String? phone}) {
    final s = _session;
    if (s == null) {
      throw AuthException('Minta kode OTP terlebih dahulu.');
    }

    if (phone != null && phone.trim().isNotEmpty) {
      if (normalizePhone(phone) != s.phone) {
        throw AuthException(
          'Nomor WhatsApp berubah. Kirim ulang kode OTP ke nomor yang baru.',
        );
      }
    }

    final current = _now();
    if (current.isAfter(s.expiresAt)) {
      _session = null;
      throw AuthException(
        'Kode OTP sudah kedaluwarsa. Silakan kirim ulang kode baru.',
      );
    }

    final code = rawCode.trim();
    if (code.isEmpty) {
      throw AuthException('Masukkan 6 digit kode OTP.');
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      throw AuthException('Kode OTP harus berupa 6 digit angka.');
    }

    if (s.attempts >= maxVerifyAttempts) {
      _session = null;
      throw AuthException(
        'Terlalu banyak percobaan salah. Silakan kirim ulang kode OTP baru.',
      );
    }

    if (!_constantTimeEquals(code, s.code)) {
      s.attempts += 1;
      final remaining = maxVerifyAttempts - s.attempts;
      if (remaining <= 0) {
        _session = null;
        throw AuthException(
          'Kode OTP salah. Batas percobaan habis, silakan kirim ulang kode OTP baru.',
        );
      }
      throw AuthException(
        'Kode OTP salah. Sisa percobaan: $remaining kali.',
      );
    }

    final verifiedPhone = s.phone;
    _session = null; // sekali pakai
    return verifiedPhone;
  }

  void clearSession() {
    _session = null;
  }

  void resetAll() {
    _session = null;
    _sendTimestamps.clear();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String _mapFonnteReason(String rawReason) {
    final r = rawReason.trim().toLowerCase();
    if (r.isEmpty) {
      return 'Gagal mengirim OTP lewat WhatsApp. Coba lagi nanti.';
    }
    if (r.contains('token') || r.contains('unauthorized')) {
      return 'Token device Fonnte tidak valid. Periksa token di dashboard Fonnte.';
    }
    if (r.contains('disconnect') || r.contains('not connected')) {
      return 'Device WhatsApp Fonnte belum terhubung (disconnected). Hubungkan ulang di dashboard Fonnte.';
    }
    if (r.contains('quota') || r.contains('expired') || r.contains('limit')) {
      return 'Kuota atau masa aktif paket Fonnte habis. Periksa dashboard Fonnte.';
    }
    if (r.contains('target') || r.contains('not registered')) {
      return 'Nomor WhatsApp tujuan tidak valid atau tidak terdaftar di WhatsApp.';
    }
    if (r.contains('input invalid')) {
      return 'Format data pengiriman OTP tidak valid. Periksa nomor tujuan.';
    }
    if (r.contains('belong to an account')) {
      return 'Device Fonnte tidak cocok dengan akun. Periksa konfigurasi device di dashboard Fonnte.';
    }
    return 'Gagal mengirim OTP via WhatsApp: $rawReason';
  }
}
