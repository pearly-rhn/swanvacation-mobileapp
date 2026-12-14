import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';

/// Layanan sinkronisasi database Cloud Firestore (users, products, orders, store).
/// Catatan: OTP tidak disimpan/dikirim lewat Firebase, tetap khusus lewat Fonnte.
class FirestoreService {
  static bool enabled = false;
  static String? lastError;

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static void init({required bool firebaseReady}) {
    enabled = firebaseReady;
    lastError = null;
  }

  /// Buat ID dokumen user yang konsisten untuk akun Firebase maupun WhatsApp (Fonnte).
  static String buildUserKey({
    String? firebaseUid,
    required AppUser user,
  }) {
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      return firebaseUid;
    }
    if (user.phone.isNotEmpty) {
      final digits = user.phone.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isNotEmpty) return 'wa_$digits';
    }
    final mail = user.email.trim().toLowerCase();
    if (mail.isNotEmpty) {
      return 'email_${mail.replaceAll(RegExp(r'[^a-z0-9]'), '_')}';
    }
    return 'guest';
  }

  static Future<void> saveUserProfile({
    required String userKey,
    required AppUser user,
    required String authProvider,
  }) async {
    if (!enabled) return;
    try {
      await _db.collection('users').doc(userKey).set(
        {
          'name': user.name,
          'email': user.email,
          'phone': user.phone,
          'authProvider': authProvider,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      lastError = null;
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore saveUserProfile gagal: $e');
    }
  }

  static Future<Map<String, dynamic>?> loadUserDoc(String userKey) async {
    if (!enabled) return null;
    try {
      final snap = await _db.collection('users').doc(userKey).get();
      lastError = null;
      return snap.data();
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore loadUserDoc gagal: $e');
      return null;
    }
  }

  static Future<void> saveUserState({
    required String userKey,
    required Map<String, dynamic> data,
  }) async {
    if (!enabled) return;
    try {
      await _db.collection('users').doc(userKey).set(
        {
          ...data,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      lastError = null;
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore saveUserState gagal: $e');
    }
  }

  /// Muat katalog produk dari Firestore. Jika koleksi kosong, isi dengan katalog bawaan.
  static Future<List<Product>?> loadProducts() async {
    if (!enabled) return null;
    try {
      final snap = await _db.collection('products').get();
      lastError = null;
      if (snap.docs.isEmpty) {
        await saveProducts(products);
        return null;
      }
      final list = snap.docs
          .map((d) => Product.fromMap({'id': d.id, ...d.data()}))
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      return list;
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore loadProducts gagal: $e');
      return null;
    }
  }

  static Future<void> saveProducts(List<Product> list) async {
    if (!enabled) return;
    try {
      final col = _db.collection('products');
      final existing = await col.get();
      final keepIds = list.map((p) => p.id).toSet();
      final batch = _db.batch();
      for (final p in list) {
        batch.set(col.doc(p.id), {
          ...p.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      for (final doc in existing.docs) {
        if (!keepIds.contains(doc.id)) {
          batch.delete(doc.reference);
        }
      }
      await batch.commit();
      lastError = null;
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore saveProducts gagal: $e');
    }
  }

  static Future<List<Order>?> loadOrders({
    required String userKey,
    required bool isAdmin,
  }) async {
    if (!enabled) return null;
    try {
      final Query<Map<String, dynamic>> query = isAdmin
          ? _db.collection('orders')
          : _db.collection('orders').where('userKey', isEqualTo: userKey);
      final snap = await query.get();
      lastError = null;
      return snap.docs
          .map((d) => Order.fromMap({'id': d.id, ...d.data()}))
          .toList();
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore loadOrders gagal: $e');
      return null;
    }
  }

  static Future<void> saveOrders(
    List<Order> list, {
    required String userKey,
    required bool isAdmin,
  }) async {
    if (!enabled || list.isEmpty) return;
    try {
      final col = _db.collection('orders');
      final batch = _db.batch();
      for (final o in list) {
        final data = o.toMap(userKey: isAdmin ? null : userKey);
        batch.set(
          col.doc(o.id),
          {
            ...data,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
      await batch.commit();
      lastError = null;
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore saveOrders gagal: $e');
    }
  }

  static Future<Map<String, int>?> loadFinance() async {
    if (!enabled) return null;
    try {
      final snap = await _db.collection('store').doc('finance').get();
      lastError = null;
      final d = snap.data();
      if (d == null) return null;
      return {
        'escrow': (d['escrow'] as num?)?.toInt() ?? 0,
        'refunded': (d['refunded'] as num?)?.toInt() ?? 0,
        'paidSeller': (d['paidSeller'] as num?)?.toInt() ?? 0,
      };
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore loadFinance gagal: $e');
      return null;
    }
  }

  static Future<void> saveFinance({
    required int escrow,
    required int refunded,
    required int paidSeller,
  }) async {
    if (!enabled) return;
    try {
      await _db.collection('store').doc('finance').set(
        {
          'escrow': escrow,
          'refunded': refunded,
          'paidSeller': paidSeller,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      lastError = null;
    } catch (e) {
      lastError = e.toString();
      debugPrint('Firestore saveFinance gagal: $e');
    }
  }
}
