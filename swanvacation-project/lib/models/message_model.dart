import 'product_model.dart';

class Msg {
  final String text;
  final bool me;

  /// Bila diisi, pesan ini tampil sebagai kartu "tag produk" di percakapan.
  final Product? product;

  Msg(this.text, this.me, {this.product});

  Map<String, dynamic> toMap() => {
        'text': text,
        'me': me,
        if (product != null) 'product': product!.toMap(),
      };

  factory Msg.fromMap(Map<String, dynamic> m) => Msg(
        (m['text'] ?? '').toString(),
        m['me'] == true,
        product: m['product'] is Map
            ? Product.fromMap(Map<String, dynamic>.from(m['product'] as Map))
            : null,
      );
}
