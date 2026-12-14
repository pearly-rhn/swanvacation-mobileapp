import 'product_model.dart';

class Order {
  final String id, method;
  final List<Product> items;
  final int total;
  String status = 'Menunggu Pembayaran';
  int rating = 0;
  String? proof, complaint, payProof, resi, courier;
  Order(this.id, this.items, this.total, this.method);

  Map<String, dynamic> toMap({String? userKey}) => {
        'id': id,
        'userKey': ?userKey,
        'method': method,
        'items': items.map((p) => p.toMap()).toList(),
        'total': total,
        'status': status,
        'rating': rating,
        'proof': proof,
        'complaint': complaint,
        'payProof': payProof,
        'resi': resi,
        'courier': courier,
      };

  factory Order.fromMap(Map<String, dynamic> m) {
    final rawItems = (m['items'] as List?) ?? const [];
    final parsedItems = rawItems
        .whereType<Map>()
        .map((e) => Product.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    final o = Order(
      (m['id'] ?? '').toString(),
      parsedItems,
      (m['total'] as num?)?.toInt() ?? 0,
      (m['method'] ?? '').toString(),
    );
    o.status = (m['status'] ?? 'Menunggu Pembayaran').toString();
    o.rating = (m['rating'] as num?)?.toInt() ?? 0;
    o.proof = m['proof'] as String?;
    o.complaint = m['complaint'] as String?;
    o.payProof = m['payProof'] as String?;
    o.resi = m['resi'] as String?;
    o.courier = m['courier'] as String?;
    return o;
  }

  /// Tahapan yang ditampilkan pada pelacak status pengiriman.
  static const shipSteps = ['Dikemas', 'Dikirim', 'Diterima'];

  /// Posisi pesanan pada [shipSteps]; -1 bila belum masuk tahap pengiriman
  /// (belum dibayar, menunggu verifikasi, atau dibatalkan).
  int get shipStep {
    switch (status) {
      case 'Dikemas':
        return 0;
      case 'Dikirim':
        return 1;
      case 'Diterima':
      case 'Selesai':
      case 'Komplain':
      case 'Refund':
        return 2;
      default:
        return -1;
    }
  }
}
