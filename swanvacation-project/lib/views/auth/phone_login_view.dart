import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme.dart';
import '../../models/user_model.dart';
import '../widgets/common_widgets.dart';

class PhoneLogin extends StatefulWidget {
  const PhoneLogin({super.key});
  @override
  State<PhoneLogin> createState() => _PhoneState();
}

class _PhoneState extends State<PhoneLogin> {
  final phone = TextEditingController(), code = TextEditingController();
  bool sent = false;
  bool resending = false;
  String sentPhone = '';
  String? errorText;
  int left = 0;
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  void _countdown([int seconds = 60]) {
    _t?.cancel();
    setState(() => left = seconds);
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => left--);
      if (left <= 0) t.cancel();
    });
  }

  void _changeNumber() {
    _t?.cancel();
    Auth.clearOtpSession();
    code.clear();
    setState(() {
      sent = false;
      sentPhone = '';
      left = 0;
      errorText = null;
    });
  }

  Future<bool> send({bool resend = false}) async {
    if (resend && resending) return false;
    setState(() {
      errorText = null;
      if (resend) resending = true;
    });

    String normalized;
    try {
      normalized = await Auth.sendOtp(phone.text, resend: resend);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          errorText = e.message;
          resending = false;
        });
        toast(context, e.message, secs: 4);
      }
      return false;
    } catch (e) {
      final msg = 'Gagal mengirim OTP: $e';
      if (mounted) {
        setState(() {
          errorText = msg;
          resending = false;
        });
        toast(context, msg, secs: 4);
      }
      return false;
    }

    if (!mounted) return true;
    code.clear();
    setState(() {
      sent = true;
      sentPhone = normalized;
      resending = false;
      errorText = null;
    });
    _countdown(60);
    toast(
      context,
      'Kode OTP dikirim ke WhatsApp $normalized',
      secs: 3,
    );
    return true;
  }

  Future<bool> verify() async {
    setState(() => errorText = null);
    return authRun(context, () async {
      try {
        await Auth.verifyOtp(code.text, phone: sentPhone);
      } on AuthException catch (e) {
        if (mounted) {
          setState(() {
            errorText = e.message;
            if (!Auth.hasActiveOtp) {
              code.clear();
            }
          });
        }
        rethrow;
      } catch (e) {
        if (mounted) {
          setState(() => errorText = 'Gagal memverifikasi OTP: $e');
        }
        rethrow;
      }
    });
  }

  Widget _errorBanner(String message) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: Colors.red.shade900,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext c) => Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: ink,
        ),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            authHeader(
              'Masuk dengan WhatsApp',
              'Kami kirim kode OTP 6 digit lewat WhatsApp. Tanpa sandi.',
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Nomor WhatsApp',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (sent)
                        Bouncy(
                          onTap: _changeNumber,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Text(
                              'Ganti nomor',
                              style: TextStyle(
                                color: pink,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TextField(
                      controller: phone,
                      enabled: !sent,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) {
                        if (errorText != null) setState(() => errorText = null);
                      },
                      decoration: InputDecoration(
                        hintText: '0812xxxxxxxx',
                        prefixIcon: const Icon(Icons.phone_android, color: pink),
                        filled: true,
                        fillColor: sent ? Colors.grey.shade200 : lav,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  if (errorText != null) _errorBanner(errorText!),
                  if (!sent)
                    PButton(
                      'Kirim Kode OTP via WhatsApp',
                      send,
                      icon: Icons.chat_outlined,
                    ),
                  if (sent) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: soft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mark_chat_read_outlined,
                            color: pink,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Kode OTP dikirim ke WhatsApp $sentPhone. Berlaku selama 5 menit.',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'Kode OTP',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: code,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) {
                        if (errorText != null) setState(() => errorText = null);
                      },
                      style: const TextStyle(
                        fontSize: 26,
                        letterSpacing: 10,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '••••••',
                        filled: true,
                        fillColor: lav,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    PButton(
                      'Verifikasi & Masuk',
                      verify,
                      icon: Icons.verified_user,
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: left > 0
                          ? Text(
                              'Kirim ulang kode dalam ${left}s',
                              style: const TextStyle(color: Colors.black54),
                            )
                          : resending
                              ? const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: pink,
                                    ),
                                  ),
                                )
                              : Bouncy(
                                  onTap: () => send(resend: true),
                                  child: const Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Text(
                                      'Kirim ulang kode',
                                      style: TextStyle(
                                        color: pink,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}
