import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/app_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/visual_search_controller.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/product_model.dart';
import '../widgets/common_widgets.dart';
import 'chat_view.dart';
import 'voucher_view.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const _fallbackProduct =
      Product('1', 'Cloud Marshmallow Slide', '🩴', 350000, 4.9);

  /// Pemetaan segmen produk untuk filter pill (Wanita / Pria / Unisex).
  static const _productSegment = <String, String>{
    '1': 'Wanita',
    '2': 'Wanita',
    '3': 'Unisex',
    '4': 'Unisex',
    '5': 'Pria',
  };

  /// Kategori populer di baris lingkaran + kata kunci pencocokan katalog.
  static const _popularCategories = [
    ('Platform Slides', '1', ['slide', 'platform', 'marshmallow']),
    ('Clogs', '2', ['clog', 'blossom', 'crocs']),
    ('Chunky Mules', '3', ['foam', 'sunshine', 'mule', 'chunky']),
    ('Gladiators', '5', ['strap', 'gladiator', 'sandal']),
  ];

  static const _allCategoryList = [
    ('Platform Slides', Icons.hiking_outlined, ['slide', 'platform', 'marshmallow']),
    ('Clogs', Icons.spa_outlined, ['clog', 'blossom']),
    ('Chunky Mules', Icons.style_outlined, ['foam', 'sunshine', 'mule']),
    ('Gladiators', Icons.wb_sunny_outlined, ['strap', 'gladiator']),
    ('Slides', Icons.beach_access_outlined, ['slide']),
    ('Jibbitz & Charms', Icons.extension_outlined, ['jibbitz', 'charm', 'pin', 'daisy']),
  ];

  final _searchCtrl = TextEditingController();
  String _query = '';
  String _segment = 'Semua'; // Semua | Wanita | Pria | Unisex | Koleksi Baru | Wishlist
  String? _selectedCategory;
  String _sort = 'populer'; // populer | murah | mahal | rating

  Set<String> get fav => app.wishlist;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _hasActiveFilter =>
      _query.trim().isNotEmpty ||
      _segment != 'Semua' ||
      _selectedCategory != null ||
      _sort != 'populer';

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _segment = 'Semua';
      _selectedCategory = null;
      _sort = 'populer';
    });
  }

  bool _matchesCategory(Product p, String catName) {
    final lower = '${p.name} ${desc[p.id] ?? ''} ${opt[p.id] ?? ''}'.toLowerCase();
    for (final c in _allCategoryList) {
      if (c.$1 == catName) {
        return c.$3.any(lower.contains);
      }
    }
    return true;
  }

  List<Product> _filteredProducts() {
    final q = _query.trim().toLowerCase();
    final list = <Product>[];

    for (final p in products) {
      final seg = _productSegment[p.id] ?? 'Unisex';
      if (_segment == 'Wanita' && seg != 'Wanita' && seg != 'Unisex') {
        continue;
      }
      if (_segment == 'Pria' && seg != 'Pria' && seg != 'Unisex') {
        continue;
      }
      if (_segment == 'Unisex' && seg != 'Unisex') {
        continue;
      }
      if (_segment == 'Wishlist' && !fav.contains(p.id)) {
        continue;
      }
      if (_selectedCategory != null && !_matchesCategory(p, _selectedCategory!)) {
        continue;
      }
      if (q.isNotEmpty) {
        final hay =
            '${p.name} ${desc[p.id] ?? ''} ${opt[p.id] ?? ''} $seg'.toLowerCase();
        if (!hay.contains(q)) continue;
      }
      list.add(p);
    }

    if (_segment == 'Koleksi Baru') {
      list.sort((a, b) {
        final ai = int.tryParse(a.id) ?? 0;
        final bi = int.tryParse(b.id) ?? 0;
        return bi.compareTo(ai);
      });
    }

    switch (_sort) {
      case 'murah':
        list.sort((a, b) => a.price.compareTo(b.price));
      case 'mahal':
        list.sort((a, b) => b.price.compareTo(a.price));
      case 'rating':
        list.sort((a, b) {
          final r = b.rating.compareTo(a.rating);
          return r != 0 ? r : (reviews[b.id] ?? 0).compareTo(reviews[a.id] ?? 0);
        });
    }
    return list;
  }

  List<String> _sizesFor(Product p) {
    final raw = productSizes[p.id];
    if (raw == null) return const ['EU 37', 'EU 38', 'EU 39', 'EU 40'];
    if (raw.toLowerCase().contains('all size')) return const ['All Size'];
    final m = RegExp(r'(\d+)\s*-\s*(?:EU\s*)?(\d+)').firstMatch(raw);
    if (m != null) {
      final start = int.parse(m.group(1)!);
      final end = int.parse(m.group(2)!);
      if (end >= start && end - start <= 10) {
        return [for (var n = start; n <= end; n++) 'EU $n'];
      }
    }
    return [raw];
  }

  String _sortLabel() => switch (_sort) {
        'murah' => 'Termurah',
        'mahal' => 'Termahal',
        'rating' => 'Rating Tertinggi',
        _ => 'Populer',
      };

  Future<void> _sortSheet(BuildContext c) async {
    const opts = [
      ('populer', 'Paling populer', Icons.trending_up),
      ('murah', 'Harga termurah', Icons.arrow_downward),
      ('mahal', 'Harga termahal', Icons.arrow_upward),
      ('rating', 'Rating tertinggi', Icons.star_outline),
    ];
    final pick = await showModalBottomSheet<String>(
      context: c,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (b) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                'Urutkan produk',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ),
            for (final o in opts)
              ListTile(
                leading: Icon(
                  o.$3,
                  size: 20,
                  color: _sort == o.$1 ? pink : Colors.black45,
                ),
                title: Text(
                  o.$2,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        _sort == o.$1 ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: _sort == o.$1
                    ? const Icon(Icons.check, color: pink, size: 18)
                    : null,
                onTap: () => Navigator.pop(b, o.$1),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (pick != null && mounted) setState(() => _sort = pick);
  }

  Future<void> _allCategories(BuildContext c) async {
    await showModalBottomSheet<void>(
      context: c,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (b) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Semua kategori',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  if (_selectedCategory != null)
                    sbtn('Reset', () {
                      Navigator.pop(b);
                      setState(() => _selectedCategory = null);
                    }),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in _allCategoryList)
                    pill(
                      k.$1,
                      sel: _selectedCategory == k.$1,
                      ic: k.$2,
                      onTap: () {
                        Navigator.pop(b);
                        setState(() {
                          _selectedCategory =
                              _selectedCategory == k.$1 ? null : k.$1;
                        });
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> scan() async {
    final f = await ImagePicker().pickImage(
      source: kIsWeb ? ImageSource.gallery : ImageSource.camera,
      imageQuality: 80,
      maxWidth: 1024,
    );
    if (f == null || !mounted) return;
    final bytes = await f.readAsBytes();
    if (!mounted) return;
    toast(context, 'Menganalisis foto...', secs: 2);
    final m = await visualMatch(f.path); // ML Kit Image Labeling (di perangkat)
    if (!mounted) return;
    final r = m.products;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (b) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 170,
                  width: double.infinity,
                  color: lav,
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Produk mirip yang ditemukan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              if (m.labels.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Terdeteksi: ${m.labels.take(4).join(', ')}',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ),
              const SizedBox(height: 6),
              for (final p in r.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ph(p, h: 48, w: 48, r: 10),
                  title: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    rp(p.price),
                    style: const TextStyle(
                      color: pink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: Bouncy(
                    onTap: () {
                      app.add(p);
                      Navigator.pop(b);
                      toast(context, '${p.name} masuk keranjang');
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: soft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.add_shopping_cart,
                        color: pink,
                        size: 20,
                      ),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(b);
                    previewProduct(p);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openFullImage(Product p) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (d) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 3.5,
              child: ph(
                p,
                r: 20,
                fit: BoxFit.contain,
                bgColor: Colors.black,
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(d),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void previewProduct(Product p) {
    final sizes = _sizesFor(p);
    var selectedSize = sizes.contains('EU 38') ? 'EU 38' : sizes.first;
    var qty = 1;
    final stock = productStock[p.id];
    final maxQty = (stock != null && stock > 0) ? stock.clamp(1, 20) : 20;
    final soldOut = stock != null && stock <= 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (b) => StatefulBuilder(
        builder: (b, setModal) => SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 560,
                maxHeight: MediaQuery.of(context).size.height * .88,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.black12,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    // Foto utuh (BoxFit.contain) agar sandal tidak terpotong + tombol zoom & wishlist
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: () => _openFullImage(p),
                          child: ph(
                            p,
                            h: 265,
                            w: double.infinity,
                            r: 20,
                            fit: BoxFit.contain,
                            bgColor: lav,
                          ),
                        ),
                        if (p.rating >= 4.8)
                          Positioned(
                            left: 10,
                            top: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: pink,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'Terlaris',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Bouncy(
                                onTap: () => _openFullImage(p),
                                child: CircleAvatar(
                                  radius: 17,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: .94),
                                  child: const Icon(
                                    Icons.fullscreen,
                                    color: ink,
                                    size: 19,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Bouncy(
                                onTap: () {
                                  app.update(
                                    () => fav.contains(p.id)
                                        ? fav.remove(p.id)
                                        : fav.add(p.id),
                                  );
                                  setModal(() {});
                                  setState(() {});
                                },
                                child: CircleAvatar(
                                  radius: 17,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: .94),
                                  child: Icon(
                                    fav.contains(p.id)
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: pink,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            p.name,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: ink,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: yel,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${p.rating} (${reviews[p.id] ?? 0})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          rp(p.price),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: pink,
                          ),
                        ),
                        const Spacer(),
                        if (stock != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: soldOut
                                  ? Colors.red.withValues(alpha: .12)
                                  : (stock <= 5 ? yel : soft),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              soldOut
                                  ? 'Stok Habis'
                                  : (stock <= 5
                                      ? 'Sisa $stock lagi'
                                      : 'Stok $stock tersedia'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: soldOut
                                    ? Colors.red
                                    : (stock <= 5 ? Colors.brown : pink),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (opt[p.id] != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          opt[p.id]!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    Text(
                      desc[p.id] ?? 'Sandal nyaman berkualitas premium',
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Pilih Ukuran',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in sizes)
                          pill(
                            s,
                            sel: selectedSize == s,
                            ic: selectedSize == s ? Icons.check : null,
                            onTap: () => setModal(() => selectedSize = s),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Text(
                          'Jumlah',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          decoration: BoxDecoration(
                            color: lav,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Bouncy(
                                onTap: () {
                                  if (qty > 1) setModal(() => qty--);
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.remove,
                                    size: 18,
                                    color: pink,
                                  ),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  '$qty',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Bouncy(
                                onTap: () {
                                  if (qty < maxQty) setModal(() => qty++);
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.add,
                                    size: 18,
                                    color: pink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    PButton(
                      soldOut
                          ? 'Stok Habis'
                          : 'Tambah ke Keranjang • ${rp(p.price * qty)}',
                      () {
                        if (soldOut) {
                          toast(context, 'Maaf, stok produk sedang habis');
                          return false;
                        }
                        for (var k = 0; k < qty; k++) {
                          app.add(p);
                        }
                        Navigator.pop(b);
                        toast(
                          context,
                          '$qty× ${p.name} ($selectedSize) masuk keranjang',
                        );
                      },
                      icon: Icons.add_shopping_cart,
                    ),
                    const SizedBox(height: 10),
                    PButton(
                      'Chat Penjual',
                      () {
                        Navigator.pop(b);
                        openSellerChat(context, product: p);
                      },
                      icon: Icons.chat_bubble_outline,
                      outline: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _productCard(Product p, int i, double imageHeight) {
    final stock = productStock[p.id];
    final lowStock = stock != null && stock > 0 && stock <= 5;
    final soldOut = stock != null && stock <= 0;

    return pop(
      i,
      Bouncy(
        onTap: () => previewProduct(p),
        child: Container(
          decoration: card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(20)),
                    child: ph(
                      p,
                      h: imageHeight,
                      w: double.infinity,
                      r: 0,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Bouncy(
                      onTap: () {
                        app.update(
                          () => fav.contains(p.id)
                              ? fav.remove(p.id)
                              : fav.add(p.id),
                        );
                        setState(() {});
                      },
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors.white.withValues(alpha: .95),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (w, a) =>
                              ScaleTransition(scale: a, child: w),
                          child: Icon(
                            fav.contains(p.id)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            key: ValueKey(fav.contains(p.id)),
                            color: pink,
                            size: 17,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (soldOut || lowStock || p.rating >= 4.8)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: soldOut
                              ? Colors.red.shade600
                              : (lowStock ? Colors.amber.shade700 : pink),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          soldOut
                              ? 'Habis'
                              : (lowStock ? 'Sisa $stock' : 'Terlaris'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: Colors.amber,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${p.rating}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: ink,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              ' (${reviews[p.id] ?? 0})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc[p.id] ?? 'Sandal nyaman premium',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.black54,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        rp(p.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: pink,
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: miniBtn(
                              soldOut ? 'Habis' : '+ Keranjang',
                              () {
                                if (soldOut) {
                                  toast(context, 'Maaf, stok ${p.name} habis');
                                  return;
                                }
                                app.add(p);
                                toast(context, '${p.name} masuk keranjang');
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          Bouncy(
                            onTap: () => openSellerChat(context, product: p),
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: soft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.chat_bubble_outline,
                                color: pink,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _claimPromo(BuildContext c) {
    final promoKey =
        promoCodes.keys.isNotEmpty ? promoCodes.keys.first : 'DISKONSUMMER';
    Clipboard.setData(ClipboardData(text: promoKey));
    toast(
      c,
      'Kode promo $promoKey disalin! Gunakan di keranjang atau lihat Voucher.',
      secs: 3,
    );
    open(c, const VoucherPage());
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                children: [
                  // ── Header Sapaan & Keranjang ──
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: soft,
                        child: Icon(Icons.storefront, color: pink),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, ${Auth.name}!',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: pink,
                              ),
                            ),
                            const Text(
                              'Cari sandal & aksesoris favoritmu',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Bouncy(
                        onTap: () => tab.value = 2,
                        child: ListenableBuilder(
                          listenable: app,
                          builder: (_, _) => Badge.count(
                            count: app.cart.length,
                            isLabelVisible: app.cart.isNotEmpty,
                            backgroundColor: pink,
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: pink,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ── Search Bar Aktif + Visual Search + Urutkan ──
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: lav,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.search, color: Colors.black45),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (v) => setState(() => _query = v),
                                  textInputAction: TextInputAction.search,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: ink,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'Cari sandal & aksesoris...',
                                    hintStyle: TextStyle(
                                      color: Colors.black45,
                                      fontSize: 14,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                              if (_query.isNotEmpty)
                                Bouncy(
                                  onTap: () {
                                    _searchCtrl.clear();
                                    setState(() => _query = '');
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.only(right: 6),
                                    child: Icon(
                                      Icons.close,
                                      size: 18,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ),
                              Bouncy(
                                onTap: scan,
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: pink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Bouncy(
                        onTap: () => _sortSheet(c),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _sort == 'populer' ? lav : soft,
                                shape: BoxShape.circle,
                                border: _sort == 'populer'
                                    ? null
                                    : Border.all(color: pink, width: 1.2),
                              ),
                              child: Icon(
                                Icons.tune,
                                color:
                                    _sort == 'populer' ? Colors.black54 : pink,
                              ),
                            ),
                            if (_sort != 'populer')
                              const Positioned(
                                right: 2,
                                top: 2,
                                child: CircleAvatar(
                                  radius: 5,
                                  backgroundColor: pink,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── Filter Pills Segmen ──
                  ListenableBuilder(
                    listenable: app,
                    builder: (_, _) => SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          pill(
                            'Semua',
                            sel: _segment == 'Semua',
                            ic: _segment == 'Semua' ? Icons.check : null,
                            onTap: () => setState(() => _segment = 'Semua'),
                          ),
                          const SizedBox(width: 8),
                          pill(
                            'Wanita',
                            sel: _segment == 'Wanita',
                            ic: _segment == 'Wanita' ? Icons.check : null,
                            onTap: () => setState(() => _segment = 'Wanita'),
                          ),
                          const SizedBox(width: 8),
                          pill(
                            'Pria',
                            sel: _segment == 'Pria',
                            ic: _segment == 'Pria' ? Icons.check : null,
                            onTap: () => setState(() => _segment = 'Pria'),
                          ),
                          const SizedBox(width: 8),
                          pill(
                            'Unisex',
                            sel: _segment == 'Unisex',
                            ic: _segment == 'Unisex' ? Icons.check : null,
                            onTap: () => setState(() => _segment = 'Unisex'),
                          ),
                          const SizedBox(width: 8),
                          pill(
                            'Koleksi Baru',
                            sel: _segment == 'Koleksi Baru',
                            ic: Icons.auto_awesome,
                            bgc: yel,
                            onTap: () =>
                                setState(() => _segment = 'Koleksi Baru'),
                          ),
                          if (fav.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            pill(
                              'Wishlist (${fav.length})',
                              sel: _segment == 'Wishlist',
                              ic: Icons.favorite,
                              onTap: () => setState(() => _segment = 'Wishlist'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── Promo Bundle Banner (proporsional & tidak kepotong) ──
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFCE7F3), Color(0xFFFEF08A)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: gold),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pink,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.local_fire_department_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                      SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Spesial Minggu Ini',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Promo Bundle:',
                                  style: TextStyle(
                                    fontSize: 18,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                ),
                                const Text(
                                  'Beli 2 Diskon 20%',
                                  style: TextStyle(
                                    fontSize: 18,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    color: pink,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Kombinasi sandal chic & charms favoritmu',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: 152,
                                  child: PButton(
                                    'Klaim Promo',
                                    () => _claimPromo(c),
                                    icon: Icons.arrow_forward,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: Transform.rotate(
                              angle: .05,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: .08),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ph(
                                  products.isNotEmpty
                                      ? products.first
                                      : _fallbackProduct,
                                  h: 108,
                                  w: 96,
                                  r: 13,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.center,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Kategori Populer ──
                  head(
                    'Kategori Populer',
                    'Lihat Semua',
                    () => _allCategories(c),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in _popularCategories)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Column(
                              children: [
                                Bouncy(
                                  onTap: () => setState(() {
                                    _selectedCategory =
                                        _selectedCategory == e.$1 ? null : e.$1;
                                  }),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    padding: const EdgeInsets.all(2.5),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: _selectedCategory == e.$1
                                            ? pink
                                            : pink.withValues(alpha: .28),
                                        width: _selectedCategory == e.$1
                                            ? 2.5
                                            : 1.5,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: SizedBox(
                                        width: 62,
                                        height: 62,
                                        child: ph(
                                          products.firstWhere(
                                            (p) => p.id == e.$2,
                                            orElse: () => products.isNotEmpty
                                                ? products.first
                                                : _fallbackProduct,
                                          ),
                                          h: 62,
                                          w: 62,
                                          r: 0,
                                          fit: BoxFit.cover,
                                          alignment: Alignment.center,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  e.$1,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.2,
                                    fontWeight: _selectedCategory == e.$1
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: _selectedCategory == e.$1
                                        ? pink
                                        : ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ── Banner Aksesoris & Pins ──
                  box(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: yel,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.extension,
                            color: Colors.brown,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Koleksi Aksesoris & Pins',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Kustom sandalmu mulai Rp 15.000',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        sbtn(
                          _selectedCategory == 'Jibbitz & Charms'
                              ? 'Semua'
                              : 'Lihat',
                          () => setState(() {
                            _selectedCategory =
                                _selectedCategory == 'Jibbitz & Charms'
                                    ? null
                                    : 'Jibbitz & Charms';
                          }),
                        ),
                      ],
                    ),
                  ),

                  // ── Katalog Pilihan Terlaris (Responsif & Anti-Kepotong) ──
                  ListenableBuilder(
                    listenable: app,
                    builder: (_, _) {
                      final list = _filteredProducts();
                      final sectionTitle = _selectedCategory ??
                          (_segment == 'Semua'
                              ? 'Pilihan Terlaris'
                              : 'Koleksi $_segment');

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    sectionTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${list.length} produk',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_hasActiveFilter)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (_selectedCategory != null)
                                    pill(
                                      _selectedCategory!,
                                      sel: true,
                                      ic: Icons.category_outlined,
                                      onTap: () => setState(
                                        () => _selectedCategory = null,
                                      ),
                                    ),
                                  if (_sort != 'populer')
                                    pill(
                                      'Urut: ${_sortLabel()}',
                                      sel: true,
                                      ic: Icons.swap_vert,
                                      onTap: () => _sortSheet(c),
                                    ),
                                  sbtn('Reset Filter', _resetFilters),
                                ],
                              ),
                            ),
                          if (list.isEmpty)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 32,
                              ),
                              decoration: card(),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 72,
                                    height: 72,
                                    decoration: const BoxDecoration(
                                      color: soft,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.search_off_rounded,
                                      size: 36,
                                      color: pink,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'Produk tidak ditemukan',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Coba ubah kata kunci pencarian atau reset filter untuk melihat seluruh koleksi sandal.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 220),
                                    child: PButton(
                                      'Reset Filter',
                                      _resetFilters,
                                      icon: Icons.refresh,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            LayoutBuilder(
                              builder: (_, constraints) {
                                final w = constraints.maxWidth;
                                final cols = w >= 840
                                    ? 4
                                    : (w >= 580 ? 3 : 2);
                                const spacing = 14.0;
                                final cardW =
                                    (w - spacing * (cols - 1)) / cols;
                                // Proporsi gambar mendekati 1:1 agar sandal di tengah
                                // foto tampil penuh, dengan tinggi kartu pasti anti-overflow.
                                final imageH = cardW.clamp(148.0, 192.0);
                                final tileExtent = imageH + 178.0;

                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    mainAxisSpacing: spacing,
                                    crossAxisSpacing: spacing,
                                    mainAxisExtent: tileExtent,
                                  ),
                                  itemCount: list.length,
                                  itemBuilder: (_, i) =>
                                      _productCard(list[i], i, imageH),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
