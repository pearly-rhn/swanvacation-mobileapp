import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/address_model.dart';
import '../models/message_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../services/firestore_service.dart';

class AppState extends ChangeNotifier {
  final cart = <Product>[], orders = <Order>[];
  // data pribadi pengguna (dihapus dari memori lokal saat keluar akun)
  final addresses = <Address>[];
  int mainAddr = 0;
  String payPref = 'GoPay';
  final linked = <String>{'GoPay', 'OVO', 'DANA'};
  bool notifOrder = true, notifPromo = true;
  // poin, voucher & wishlist
  int points = 0, earned = 0;
  final wishlist = <String>{}, myVouchers = <String, int>{}, usedCodes = <String>{};

  String? _activeUserKey;
  bool _activeIsAdmin = false;
  bool _hydrating = false;
  Timer? _syncTimer;

  String get tier => earned >= 500
      ? 'VIP Member'
      : earned >= 200
          ? 'Gold Member'
          : 'Regular Member';

  List<String> get activeVouchers =>
      myVouchers.keys.where((k) => !usedCodes.contains(k)).toList();

  int? voucherValue(String k) =>
      usedCodes.contains(k) ? null : (myVouchers[k] ?? promoCodes[k]);

  String? redeem(int cost, int value) {
    if (points < cost) return null;
    final code = 'POIN${DateTime.now().microsecondsSinceEpoch % 900000 + 100000}';
    update(() {
      points -= cost;
      myVouchers[code] = value;
    });
    return code;
  }

  Address? get mainAddress => addresses.isEmpty
      ? null
      : addresses[mainAddr.clamp(0, addresses.length - 1)];

  void resetPersonal() {
    _syncTimer?.cancel();
    _activeUserKey = null;
    _activeIsAdmin = false;
    _hydrating = true;
    try {
      cart.clear();
      orders.clear();
      addresses.clear();
      mainAddr = 0;
      payPref = 'GoPay';
      linked
        ..clear()
        ..addAll({'GoPay', 'OVO', 'DANA'});
      notifOrder = notifPromo = true;
      points = earned = 0;
      wishlist.clear();
      myVouchers.clear();
      usedCodes.clear();
      chats['Penjual'] = [
        Msg('Halo! Selamat datang di Swanvacation. Ada yang bisa kami bantu?', false),
      ];
      chats['Admin'] = [
        Msg('Halo, ini Admin. Ada kendala pembayaran?', false),
      ];
      notifyListeners();
    } finally {
      _hydrating = false;
    }
  }

  final chats = <String, List<Msg>>{
    'Penjual': [
      Msg('Halo! Selamat datang di Swanvacation. Ada yang bisa kami bantu?', false),
    ],
    'Admin': [Msg('Halo, ini Admin. Ada kendala pembayaran?', false)],
  };

  int escrow = 0, refunded = 0, paidSeller = 0;

  int get cartTotal => cart.fold(0, (s, p) => s + p.price);

  void add(Product p) => update(() => cart.add(p));

  void update(VoidCallback f) {
    f();
    notifyListeners();
    if (!_hydrating) {
      _scheduleSync();
    }
  }

  /// Muat katalog produk dari Cloud Firestore.
  Future<void> loadCatalog() async {
    final remoteProducts = await FirestoreService.loadProducts();
    if (remoteProducts != null && remoteProducts.isNotEmpty) {
      _hydrating = true;
      try {
        products
          ..clear()
          ..addAll(remoteProducts);
        notifyListeners();
      } finally {
        _hydrating = false;
      }
    }
  }

  /// Muat data pengguna, pesanan, dan keuangan toko dari Cloud Firestore.
  Future<void> loadForUser(String userKey, {required bool isAdmin}) async {
    _activeUserKey = userKey;
    _activeIsAdmin = isAdmin;
    if (!FirestoreService.enabled) return;

    final userDoc = await FirestoreService.loadUserDoc(userKey);
    final remoteOrders = await FirestoreService.loadOrders(
      userKey: userKey,
      isAdmin: isAdmin,
    );
    final remoteFinance = await FirestoreService.loadFinance();

    _hydrating = true;
    try {
      if (userDoc != null) {
        final rawAddrs = userDoc['addresses'];
        if (rawAddrs is List) {
          addresses
            ..clear()
            ..addAll(
              rawAddrs
                  .whereType<Map>()
                  .map((e) => Address.fromMap(Map<String, dynamic>.from(e))),
            );
        }
        mainAddr = (userDoc['mainAddr'] as num?)?.toInt() ?? 0;
        payPref = (userDoc['payPref'] as String?) ?? 'GoPay';
        final rawLinked = userDoc['linked'];
        if (rawLinked is List) {
          linked
            ..clear()
            ..addAll(rawLinked.map((e) => e.toString()));
        }
        notifOrder = (userDoc['notifOrder'] as bool?) ?? true;
        notifPromo = (userDoc['notifPromo'] as bool?) ?? true;
        points = (userDoc['points'] as num?)?.toInt() ?? 0;
        earned = (userDoc['earned'] as num?)?.toInt() ?? 0;
        final rawWishlist = userDoc['wishlist'];
        if (rawWishlist is List) {
          wishlist
            ..clear()
            ..addAll(rawWishlist.map((e) => e.toString()));
        }
        final rawVouchers = userDoc['myVouchers'];
        if (rawVouchers is Map) {
          myVouchers
            ..clear()
            ..addAll(
              rawVouchers.map(
                (k, v) => MapEntry(k.toString(), (v as num).toInt()),
              ),
            );
        }
        final rawUsed = userDoc['usedCodes'];
        if (rawUsed is List) {
          usedCodes
            ..clear()
            ..addAll(rawUsed.map((e) => e.toString()));
        }
        final rawCart = userDoc['cart'];
        if (rawCart is List) {
          cart
            ..clear()
            ..addAll(
              rawCart
                  .whereType<Map>()
                  .map((e) => Product.fromMap(Map<String, dynamic>.from(e))),
            );
        }
        final rawChats = userDoc['chats'];
        if (rawChats is Map) {
          for (final entry in rawChats.entries) {
            if (entry.value is List) {
              chats[entry.key.toString()] = (entry.value as List)
                  .whereType<Map>()
                  .map((e) => Msg.fromMap(Map<String, dynamic>.from(e)))
                  .toList();
            }
          }
        }
      }

      if (remoteOrders != null) {
        orders
          ..clear()
          ..addAll(remoteOrders);
      }

      if (remoteFinance != null) {
        escrow = remoteFinance['escrow'] ?? escrow;
        refunded = remoteFinance['refunded'] ?? refunded;
        paidSeller = remoteFinance['paidSeller'] ?? paidSeller;
      }

      notifyListeners();
    } finally {
      _hydrating = false;
    }
  }

  void _scheduleSync() {
    if (!FirestoreService.enabled) return;
    final userKey = _activeUserKey;
    if (userKey == null || userKey.isEmpty) return;

    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 400), () {
      _syncNow(userKey, isAdmin: _activeIsAdmin);
    });
  }

  Future<void> _syncNow(String userKey, {required bool isAdmin}) async {
    await FirestoreService.saveUserState(
      userKey: userKey,
      data: {
        'addresses': addresses.map((a) => a.toMap()).toList(),
        'mainAddr': mainAddr,
        'payPref': payPref,
        'linked': linked.toList(),
        'notifOrder': notifOrder,
        'notifPromo': notifPromo,
        'points': points,
        'earned': earned,
        'wishlist': wishlist.toList(),
        'myVouchers': myVouchers,
        'usedCodes': usedCodes.toList(),
        'cart': cart.map((p) => p.toMap()).toList(),
        'chats': chats.map(
          (room, list) => MapEntry(room, list.map((m) => m.toMap()).toList()),
        ),
      },
    );

    if (orders.isNotEmpty) {
      await FirestoreService.saveOrders(
        orders,
        userKey: userKey,
        isAdmin: isAdmin,
      );
    }

    await FirestoreService.saveFinance(
      escrow: escrow,
      refunded: refunded,
      paidSeller: paidSeller,
    );

    if (isAdmin) {
      await FirestoreService.saveProducts(products);
    }
  }
}

final app = AppState();
final tab = ValueNotifier<int>(0);

Map<String, List<Product>> groupBy(Iterable<Product> l) {
  final g = <String, List<Product>>{};
  for (final p in l) {
    (g[p.id] ??= []).add(p);
  }
  return g;
}
