import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sandalbarunofb/models/user_model.dart';
import 'package:sandalbarunofb/services/fonnte_otp_service.dart';

void main() {
  group('FonnteOtpService', () {
    test('normalizePhone converts Indonesian phone formats to +62', () {
      expect(FonnteOtpService.normalizePhone('081234567890'), '+6281234567890');
      expect(FonnteOtpService.normalizePhone('81234567890'), '+6281234567890');
      expect(FonnteOtpService.normalizePhone('6281234567890'), '+6281234567890');
      expect(FonnteOtpService.normalizePhone('+62 812-3456-7890'), '+6281234567890');
      expect(FonnteOtpService.toFonnteTarget('+6281234567890'), '6281234567890');
    });

    test('throws error when Fonnte token is not configured', () async {
      final service = FonnteOtpService(
        token: 'ISI_TOKEN_FONNTE_DI_SINI',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(
        () => service.sendOtp('081234567890'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Token Fonnte belum diatur'),
          ),
        ),
      );
    });

    test('validates empty and invalid phone numbers', () async {
      final service = FonnteOtpService(
        token: 'valid-token',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(
        () => service.sendOtp('   '),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Masukkan nomor WhatsApp'),
          ),
        ),
      );

      expect(
        () => service.sendOtp('08123'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Nomor WhatsApp tidak valid'),
          ),
        ),
      );
    });

    test('sends OTP via Fonnte and verifies valid OTP once', () async {
      late http.Request capturedRequest;
      final service = FonnteOtpService(
        token: 'my-device-token',
        codeGenerator: () => '123456',
        client: MockClient((req) async {
          capturedRequest = req;
          return http.Response(
            jsonEncode({'status': true, 'detail': 'success! message in queue'}),
            200,
          );
        }),
      );

      final normalized = await service.sendOtp('081234567890');
      expect(normalized, '+6281234567890');
      expect(capturedRequest.headers['Authorization'], 'my-device-token');
      expect(capturedRequest.bodyFields['target'], '6281234567890');
      expect(capturedRequest.bodyFields['message'], contains('123456'));
      expect(service.hasActiveSession, isTrue);

      final verified = service.verifyOtp('123456', phone: '+6281234567890');
      expect(verified, '+6281234567890');
      expect(service.hasActiveSession, isFalse);

      // Reusing OTP must fail
      expect(
        () => service.verifyOtp('123456'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Minta kode OTP terlebih dahulu'),
          ),
        ),
      );
    });

    test('tracks wrong OTP attempts and invalidates after max attempts', () async {
      final service = FonnteOtpService(
        token: 'my-device-token',
        codeGenerator: () => '654321',
        client: MockClient((_) async => http.Response(
              jsonEncode({'status': true}),
              200,
            )),
      );

      await service.sendOtp('081234567890');

      for (var i = 1; i < FonnteOtpService.maxVerifyAttempts; i++) {
        final expectedRemaining = FonnteOtpService.maxVerifyAttempts - i;
        expect(
          () => service.verifyOtp('000000'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              contains('Sisa percobaan: $expectedRemaining kali'),
            ),
          ),
        );
      }

      // Final wrong attempt invalidates session
      expect(
        () => service.verifyOtp('000000'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Batas percobaan habis'),
          ),
        ),
      );
      expect(service.hasActiveSession, isFalse);
    });

    test('rejects expired OTP', () async {
      var clock = DateTime(2026, 12, 11, 10, 0, 0);
      final service = FonnteOtpService(
        token: 'my-device-token',
        now: () => clock,
        codeGenerator: () => '112233',
        client: MockClient((_) async => http.Response(
              jsonEncode({'status': true}),
              200,
            )),
      );

      await service.sendOtp('081234567890');
      clock = clock.add(const Duration(minutes: 5, seconds: 1));

      expect(
        () => service.verifyOtp('112233'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('kedaluwarsa'),
          ),
        ),
      );
    });

    test('enforces resend cooldown', () async {
      var clock = DateTime(2026, 12, 11, 10, 0, 0);
      final service = FonnteOtpService(
        token: 'my-device-token',
        now: () => clock,
        client: MockClient((_) async => http.Response(
              jsonEncode({'status': true}),
              200,
            )),
      );

      await service.sendOtp('081234567890');
      clock = clock.add(const Duration(seconds: 20));

      expect(
        () => service.sendOtp('081234567890', resend: true),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Tunggu 40 detik'),
          ),
        ),
      );

      clock = clock.add(const Duration(seconds: 41));
      await expectLater(
        service.sendOtp('081234567890', resend: true),
        completion('+6281234567890'),
      );
    });

    test('maps Fonnte API error reasons cleanly', () async {
      Future<void> expectReason(String reason, String expectedFragment) async {
        final service = FonnteOtpService(
          token: 'my-device-token',
          client: MockClient((_) async => http.Response(
                jsonEncode({'status': false, 'reason': reason}),
                200,
              )),
        );
        await expectLater(
          service.sendOtp('081234567890'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              contains(expectedFragment),
            ),
          ),
        );
      }

      await expectReason('token invalid', 'Token device Fonnte tidak valid');
      await expectReason('device disconnected', 'belum terhubung');
      await expectReason('insufficient quota', 'Kuota');
      await expectReason('invalid target', 'Nomor WhatsApp tujuan tidak valid');
    });

    test('handles network timeout, socket error, and HTTP 500', () async {
      final timeoutService = FonnteOtpService(
        token: 'my-device-token',
        client: MockClient((_) async => throw TimeoutException('timeout')),
      );
      await expectLater(
        timeoutService.sendOtp('081234567890'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('timeout'),
          ),
        ),
      );

      final offlineService = FonnteOtpService(
        token: 'my-device-token',
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      await expectLater(
        offlineService.sendOtp('081234567890'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Tidak ada koneksi internet'),
          ),
        ),
      );

      final serverErrorService = FonnteOtpService(
        token: 'my-device-token',
        client: MockClient((_) async => http.Response('Internal Error', 500)),
      );
      await expectLater(
        serverErrorService.sendOtp('081234567890'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('HTTP 500'),
          ),
        ),
      );
    });
  });
}
