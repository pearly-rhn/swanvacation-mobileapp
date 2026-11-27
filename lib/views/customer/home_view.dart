import 'dart:io';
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

// ───────────── DATA KATEGORI & GALERI KATALOG ─────────────
const _catalogFilterPills = [
  'Semua',
  'Wanita',
  'Pria',
  'Clogs',
  'Slides',
  'Aksesoris',
];

const _categoryCatalogItems = [
  (
    title: 'Platform Slides',
    sub: 'Bantalan tebal & ringan',
    prodId: '1',
    filter: 'Slides',
    bg: Color(0xFFFCE7F3),
  ),
  (
    title: 'Classic Clogs',
    sub: 'Pastel ikonik & nyaman',
    prodId: '2',
    filter: 'Clogs',
    bg: Color(0xFFF1EEFB),
  ),
  (
    title: 'Charm Edition',
    sub: 'Edisi motif & karakter 3D',
    prodId: '3',
    filter: 'Pria',
    bg: Color(0xFFFEF3C7),
  ),
  (
    title: 'Glitter Series',
    sub: 'Kilau glamor & elegan',
    prodId: '4',
    filter: 'Wanita',
    bg: Color(0xFFFCE7F3),
  ),
  (
    title: 'Geometric Clogs',
    sub: 'Sol 3D modern anti-slip',
    prodId: '5',
    filter: 'Slides',
    bg: Color(0xFFF1EEFB),
  ),
  (
    title: 'Jibbitz & Pins',
    sub: 'Kustomisasi pin 12mm',
    prodId: '3',
    filter: 'Aksesoris',
    bg: Color(0xFFFEF3C7),
  ),
];

bool matchesProductFilter(Product p, String filter, String query) {
  if (query.isNotEmpty) {
    final q = query.toLowerCase();
    final d = (desc[p.id] ?? '').toLowerCase();
    final c = (productCats[p.id] ?? const <String>[]).join(' ').toLowerCase();
    if (!p.name.toLowerCase().contains(q) && !d.contains(q) && !c.contains(q)) {
      return false;
    }
  }
  if (filter == 'Semua') return true;
  final cats = productCats[p.id];
  if (cats != null && cats.contains(filter)) return true;
  // Produk baru dari admin cocok dengan kategori default
  return filter == 'Wanita' || filter == 'Slides' || filter == 'Clogs';
}

List<Product> sortCatalogProducts(List<Product> list, String sortBy) {
  final res = List<Product>.from(list);
  switch (sortBy) {
    case 'Termurah':
      res.sort((a, b) => a.price.compareTo(b.price));
    case 'Termahal':
      res.sort((a, b) => b.price.compareTo(a.price));
    case 'Rating ★':
      res.sort((a, b) => b.rating.compareTo(a.rating));
    default:
      res.sort(
        (a, b) =>
            (productSold[b.id] ?? 100).compareTo(productSold[a.id] ?? 100),
      );
  }
  return res;
}

void openProductDetail(BuildContext context, Product p) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ProductDetailPage(p)),
  );
}

// ───────────── KARTU PRODUK KATALOG (PROPORSIONAL & TIDAK KEPOTONG) ─────────────
Widget buildCatalogProductCard(
  BuildContext context,
  Product p,
  int i, {
  required VoidCallback onRefresh,
}) {
  final fav = app.wishlist;
  final isFav = fav.contains(p.id);
  final old = oldPrices[p.id] ?? (p.price * 1.25).round();
  final disc = discountPct(p.id, p.price);

  return pop(
    i,
    Bouncy(
      onTap: () => openProductDetail(context, p),
      child: Container(
        decoration: card(),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Area visual produk: proporsi portrait-square (0.90) via Expanded
            // sehingga foto sandal utuh dari ujung atas hingga bawah tanpa terpotong
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: soft.withValues(alpha: .45),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ph(p, r: 16),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: pink,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .12),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Text(
                          '-$disc%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Bouncy(
                        onTap: () {
                          app.update(
                            () => isFav ? fav.remove(p.id) : fav.add(p.id),
                          );
                          onRefresh();
                        },
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .94),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .10),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (w, a) =>
                                ScaleTransition(scale: a, child: w),
                            child: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              key: ValueKey(isFav),
                              color: pink,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                const SizedBox(width: 2),
                Text(
                  '${p.rating}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                Text(
                  ' (${reviews[p.id] ?? 60})',
                  style: const TextStyle(fontSize: 10, color: Colors.black54),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: lav,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${productSold[p.id] ?? 120}+ terjual',
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: pink,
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
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
                color: ink,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              desc[p.id] ?? 'Sandal nyaman berkualitas',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        rp(p.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: pink,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        rp(old),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.black38,
                          fontSize: 10,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ),
                ),
                Bouncy(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Chat Penjual')),
                        body: const ChatRoom('Penjual'),
                      ),
                    ),
                  ),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: lav,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: pink,
                      size: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Bouncy(
                  onTap: () {
                    app.add(p);
                    toast(context, '${p.name} masuk keranjang');
                  },
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [pink, pink2]),
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: [
                        BoxShadow(
                          color: pink.withValues(alpha: .28),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_shopping_cart_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

// Kartu mode tampilan daftar (List View)
Widget buildCatalogListTile(
  BuildContext context,
  Product p,
  int i, {
  required VoidCallback onRefresh,
}) {
  final fav = app.wishlist;
  final isFav = fav.contains(p.id);
  final old = oldPrices[p.id] ?? (p.price * 1.25).round();
  final disc = discountPct(p.id, p.price);

  return pop(
    i,
    Bouncy(
      onTap: () => openProductDetail(context, p),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: card(),
        child: Row(
          children: [
             Stack(
              children: [
                ph(p, h: 112, w: 102, r: 16),
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: pink,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '-$disc%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${p.rating} (${reviews[p.id] ?? 60} ulasan)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Bouncy(
                        onTap: () {
                          app.update(
                            () => isFav ? fav.remove(p.id) : fav.add(p.id),
                          );
                          onRefresh();
                        },
                        child: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: pink,
                          size: 18,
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
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc[p.id] ?? 'Sandal nyaman berkualitas',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  if (opt[p.id] != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      opt[p.id]!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: pink),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rp(p.price),
                            style: const TextStyle(
                              color: pink,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            rp(old),
                            style: const TextStyle(
                              color: Colors.black38,
                              fontSize: 10,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      sbtn('+ Keranjang', () {
                        app.add(p);
                        toast(context, '${p.name} masuk keranjang');
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget buildResponsiveCatalogGrid(
  BuildContext context,
  List<Product> list, {
  required bool isListView,
  required VoidCallback onRefresh,
}) {
  if (list.isEmpty) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: soft,
            child: const Icon(Icons.search_off_rounded, color: pink, size: 28),
          ),
          const SizedBox(height: 10),
          const Text(
            'Produk tidak ditemukan',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 4),
          const Text(
            'Coba gunakan kata kunci atau filter kategori lain.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  if (isListView) {
    return Column(
      children: [
        for (var i = 0; i < list.length; i++)
          buildCatalogListTile(context, list[i], i, onRefresh: onRefresh),
      ],
    );
  }

  return LayoutBuilder(
    builder: (ctx, constraints) {
      final cardW = (constraints.maxWidth - 12) / 2;
      // Rasio gambar 0.90 + tinggi info bawah 114px -> tidak pernah kepotong atau overflow
      final imgH = ((cardW - 20) / 0.90).clamp(135.0, 240.0);
      final cardH = imgH + 114;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: cardH,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) =>
            buildCatalogProductCard(ctx, list[i], i, onRefresh: onRefresh),
      );
    },
  );
}

// ───────────── BERANDA & KATALOG UTAMA ─────────────
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const _fallbackProduct = Product(
    '1',
    'Cloud Marshmallow Slide',
    '🩴',
    350000,
    4.9,
  );

  String g = 'Semua';
  String sortBy = 'Terpopuler';
  bool isListView = false;
  int bannerIdx = 0;
  final searchCtrl = TextEditingController();
  final bannerCtrl = PageController();

  Set<String> get fav => app.wishlist;

  @override
  void dispose() {
    searchCtrl.dispose();
    bannerCtrl.dispose();
    super.dispose();
  }

  Product _prodById(String id) => products.firstWhere(
        (p) => p.id == id,
        orElse: () => products.isNotEmpty ? products.first : _fallbackProduct,
      );

  Future<void> scan() async {
    final f = await ImagePicker().pickImage(source: ImageSource.camera);
    if (f == null || !mounted) return;
    toast(context, 'Menganalisis foto...', secs: 2);
    final m = await visualMatch(f.path); // ML Kit Image Labeling (di perangkat)
    if (!mounted) return;
    final r = m.products;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (b) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(f.path),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Produk mirip yang ditemukan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            if (m.labels.isNotEmpty)
              Text(
                'Terdeteksi: ${m.labels.take(4).join(', ')}',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            for (final p in r.take(3))
              ListTile(
                onTap: () {
                  Navigator.pop(b);
                  openProductDetail(context, p);
                },
                leading: ph(p, h: 48, w: 48),
                title: Text(p.name),
                subtitle: Text(rp(p.price)),
                trailing: Bouncy(
                  onTap: () {
                    app.add(p);
                    Navigator.pop(b);
                    toast(context, '${p.name} masuk keranjang');
                  },
                  child: const Icon(Icons.add_shopping_cart, color: pink),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (b) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filter & Urutkan Katalog',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  Bouncy(
                    onTap: () {
                      setState(() {
                        g = 'Semua';
                        sortBy = 'Terpopuler';
                      });
                      Navigator.pop(b);
                    },
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        color: pink,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Kategori Katalog',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in _catalogFilterPills)
                    pill(
                      k,
                      sel: g == k,
                      onTap: () {
                        setModal(() => g = k);
                        setState(() => g = k);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Urutkan Berdasarkan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in [
                    'Terpopuler',
                    'Termurah',
                    'Termahal',
                    'Rating ★',
                  ])
                    pill(
                      s,
                      sel: sortBy == s,
                      onTap: () {
                        setModal(() => sortBy = s);
                        setState(() => sortBy = s);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 20),
              PButton('Terapkan Filter', () => Navigator.pop(b)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPromoCarousel() {
    final slides = [
      (
        tag: 'Spesial Minggu Ini',
        tagIcon: Icons.local_fire_department_rounded,
        title: 'Promo Bundle',
        highlight: 'Beli 2 Diskon 20%',
        sub: 'Kombinasi sandal chic & charms',
        btn: 'Klaim Promo',
        prod: _prodById('1'),
        grad: const [Color(0xFFFCE7F3), Color(0xFFFEF08A)],
        dark: false,
        onTap: () => toast(context, 'Promo Bundle diskon 20% berhasil diklaim!'),
      ),
      (
        tag: 'Mega Sale',
        tagIcon: Icons.bolt_rounded,
        title: 'Diskon Spesial',
        highlight: 'Potongan Rp 15rb',
        sub: 'Pakai kode: DISKONSUMMER',
        btn: 'Salin Kode',
        prod: _prodById('2'),
        grad: const [pink, pink2],
        dark: true,
        onTap: () {
          Clipboard.setData(const ClipboardData(text: 'DISKONSUMMER'));
          toast(context, 'Kode DISKONSUMMER disalin! Gunakan saat checkout.');
        },
      ),
      (
        tag: 'Koleksi Baru',
        tagIcon: Icons.auto_awesome_rounded,
        title: 'Custom Jibbitz',
        highlight: 'Gratis 3 Charms',
        sub: 'Untuk koleksi Clogs pilihanmu',
        btn: 'Lihat Katalog',
        prod: _prodById('3'),
        grad: const [lav, soft],
        dark: false,
        onTap: () => open(
          context,
          const CatalogPage(
            title: 'Koleksi Custom & Charms',
            initialCat: 'Aksesoris',
          ),
        ),
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 162,
          child: PageView.builder(
            controller: bannerCtrl,
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => bannerIdx = i),
            itemBuilder: (_, i) {
              final s = slides[i];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 1),
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: s.grad,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: s.dark ? pink : gold,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: pink.withValues(alpha: .12),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: s.dark ? gold : pink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  s.tagIcon,
                                  color: s.dark ? ink : Colors.white,
                                  size: 12,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  s.tag,
                                  style: TextStyle(
                                    color: s.dark ? ink : Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: s.dark ? Colors.white : ink,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            s.highlight,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: s.dark ? gold : pink,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: s.dark ? Colors.white70 : Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Bouncy(
                            onTap: s.onTap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: s.dark ? gold : pink,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: .12),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.btn,
                                    style: TextStyle(
                                      color: s.dark ? ink : Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: s.dark ? ink : Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Bouncy(
                      onTap: () => openProductDetail(context, s.prod),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .10),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        // Rasio portrait-square 104x118 (0.88) agar foto sandal di banner utuh tidak kepotong
                        child: ph(s.prod, h: 118, w: 104, r: 14),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: bannerIdx == i ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: bannerIdx == i ? pink : pink.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFlashDealsSection(List<Product> allProducts) {
    final deals = allProducts.take(5).toList();
    if (deals.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 10),
          child: Row(
            children: [
              const Text(
                'Flash Deals',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.bolt_rounded, color: Colors.amber, size: 22),
              const Spacer(),
              Bouncy(
                onTap: () => open(
                  context,
                  const CatalogPage(title: 'Flash Deals ⚡'),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: 12,
                        color: pink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: pink),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 224,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: deals.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final p = deals[i];
              final old = oldPrices[p.id] ?? (p.price * 1.25).round();
              final disc = discountPct(p.id, p.price);
              final isFav = fav.contains(p.id);
              return Bouncy(
                onTap: () => openProductDetail(context, p),
                child: Container(
                  width: 156,
                  padding: const EdgeInsets.all(10),
                  decoration: card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: soft.withValues(alpha: .45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ph(p, r: 14),
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Bouncy(
                                  onTap: () {
                                    app.update(
                                      () => isFav
                                          ? fav.remove(p.id)
                                          : fav.add(p.id),
                                    );
                                    setState(() {});
                                  },
                                  child: CircleAvatar(
                                    radius: 13,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: .92,
                                    ),
                                    child: Icon(
                                      isFav
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: pink,
                                      size: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rp(p.price),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    color: ink,
                                  ),
                                ),
                                Text(
                                  rp(old),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.black38,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '-$disc%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: app,
            builder: (_, _) {
              final rawList = products
                  .where((p) => matchesProductFilter(p, g, searchCtrl.text))
                  .toList();
              final list = sortCatalogProducts(rawList, sortBy);

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                children: [
                  // ───── HEADER GREETING & IKON AKSI ─────
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: pink.withValues(alpha: .35),
                            width: 1.5,
                          ),
                        ),
                        child: const CircleAvatar(
                          radius: 20,
                          backgroundColor: soft,
                          child: Icon(Icons.storefront_rounded, color: pink),
                        ),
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
                        onTap: () => open(
                          c,
                          const CatalogPage(
                            title: 'Wishlist Favorit',
                            wishlistOnly: true,
                          ),
                        ),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Badge.count(
                            count: app.wishlist.length,
                            isLabelVisible: app.wishlist.isNotEmpty,
                            backgroundColor: pink,
                            child: Icon(
                              app.wishlist.isNotEmpty
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: pink,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Bouncy(
                        onTap: () => tab.value = 2,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Badge.count(
                            count: app.cart.length,
                            isLabelVisible: app.cart.isNotEmpty,
                            backgroundColor: pink,
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: pink,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ───── SEARCH BAR INTERAKTIF + VISUAL SEARCH + FILTER ─────
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: pink.withValues(alpha: .15),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: pink.withValues(alpha: .06),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                color: Colors.black45,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: searchCtrl,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(fontSize: 13.5),
                                  decoration: const InputDecoration(
                                    hintText: 'Cari sandal & aksesoris...',
                                    hintStyle: TextStyle(
                                      color: Colors.black45,
                                      fontSize: 13.5,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                ),
                              ),
                              if (searchCtrl.text.isNotEmpty) ...[
                                Bouncy(
                                  onTap: () {
                                    searchCtrl.clear();
                                    setState(() {});
                                  },
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.black38,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Bouncy(
                                onTap: scan,
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  color: pink,
                                  size: 21,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Bouncy(
                        onTap: showFilterSheet,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [pink, pink2],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: pink.withValues(alpha: .28),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ───── BANNER PROMO CAROUSEL (ALA REFERENSI) ─────
                  _buildPromoCarousel(),
                  const SizedBox(height: 12),

                  // ───── KATEGORI POPULER (4 IKON + LIHAT SEMUA KE HALAMAN KATEGORI) ─────
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kategori Populer',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        Bouncy(
                          onTap: () => open(c, const CategoriesCatalogPage()),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lihat Semua',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: pink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 3),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: pink,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      for (final cat in [
                        (
                          label: 'Platform',
                          filter: 'Slides',
                          id: '1',
                          bg: soft,
                        ),
                        (
                          label: 'Clogs',
                          filter: 'Clogs',
                          id: '2',
                          bg: lav,
                        ),
                        (
                          label: 'Aksesoris',
                          filter: 'Aksesoris',
                          id: '3',
                          bg: yel,
                        ),
                        (
                          label: 'Wanita',
                          filter: 'Wanita',
                          id: '4',
                          bg: soft,
                        ),
                      ])
                        Expanded(
                          child: Bouncy(
                            onTap: () => open(
                              c,
                              CatalogPage(
                                title: 'Kategori ${cat.label}',
                                initialCat: cat.filter,
                              ),
                            ),
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: cat.bg,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: g == cat.filter
                                          ? pink
                                          : pink.withValues(alpha: .22),
                                      width: g == cat.filter ? 2 : 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: pink.withValues(alpha: .08),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ph(
                                    _prodById(cat.id),
                                    h: 64,
                                    w: 64,
                                    r: 18,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cat.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: g == cat.filter
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: g == cat.filter ? pink : ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),

                  // ───── FLASH DEALS ⚡ (ALA REFERENSI) ─────
                  _buildFlashDealsSection(products),
                  const SizedBox(height: 16),

                  // ───── BANNER KOLEKSI AKSESORIS & PINS ─────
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
                            Icons.extension_rounded,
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
                          'Lihat',
                          () => open(
                            c,
                            const CatalogPage(
                              title: 'Aksesoris & Pins',
                              initialCat: 'Aksesoris',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ───── KATALOG PRODUK UTAMA (FILTER PILLS + GRID/LIST) ─────
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pilihan Terlaris',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                            Text(
                              'Menampilkan ${list.length} produk • $sortBy',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Bouncy(
                        onTap: showFilterSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: pink.withValues(alpha: .2),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.sort_rounded, size: 15, color: pink),
                              SizedBox(width: 4),
                              Text(
                                'Urutkan',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: pink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Bouncy(
                        onTap: () => setState(() => isListView = !isListView),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: pink.withValues(alpha: .2),
                            ),
                          ),
                          child: Icon(
                            isListView
                                ? Icons.grid_view_rounded
                                : Icons.view_agenda_outlined,
                            size: 18,
                            color: pink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Baris Filter Kategori (All / Wanita / Pria / Clogs / Slides / Aksesoris)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final k in _catalogFilterPills) ...[
                          pill(
                            k,
                            sel: g == k,
                            onTap: () => setState(() => g = k),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Grid / List Produk Katalog yang Proporsional & Tidak Kepotong
                  buildResponsiveCatalogGrid(
                    c,
                    list,
                    isListView: isListView,
                    onRefresh: () => setState(() {}),
                  ),
                ],
              );
            },
          ),
        ),
      );
}

// ───────────── HALAMAN KATEGORI KATALOG (SESUAI LAYAR CATEGORIES REFERENSI) ─────────────
class CategoriesCatalogPage extends StatefulWidget {
  const CategoriesCatalogPage({super.key});
  @override
  State<CategoriesCatalogPage> createState() => _CategoriesCatalogPageState();
}

class _CategoriesCatalogPageState extends State<CategoriesCatalogPage> {
  final qCtrl = TextEditingController();

  @override
  void dispose() {
    qCtrl.dispose();
    super.dispose();
  }

  Product _prod(String id) => products.firstWhere(
        (p) => p.id == id,
        orElse: () => products.first,
      );

  @override
  Widget build(BuildContext context) {
    final q = qCtrl.text.trim().toLowerCase();
    final cats = _categoryCatalogItems
        .where(
          (c) =>
              q.isEmpty ||
              c.title.toLowerCase().contains(q) ||
              c.sub.toLowerCase().contains(q),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Kategori Katalog',
          style: TextStyle(fontWeight: FontWeight.w800, color: ink),
        ),
        actions: [
          Bouncy(
            onTap: () => open(
              context,
              const CatalogPage(title: 'Semua Katalog Sandal'),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Icon(Icons.grid_view_rounded, color: pink),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Search categories bar
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: pink.withValues(alpha: .15)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, color: Colors.black45),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: qCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Cari kategori sandal...',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      if (qCtrl.text.isNotEmpty)
                        Bouncy(
                          onTap: () {
                            qCtrl.clear();
                            setState(() {});
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Colors.black45,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Bouncy(
                onTap: () => open(
                  context,
                  const CatalogPage(title: 'Katalog Lengkap'),
                ),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: soft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.tune_rounded, color: pink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2-Column Category Grid (seperti layar Categories di referensi)
          LayoutBuilder(
            builder: (ctx, constraints) {
              final cardW = (constraints.maxWidth - 12) / 2;
              final imgH = ((cardW - 24) / 0.92).clamp(125.0, 210.0);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: imgH + 74,
                ),
                itemCount: cats.length,
                itemBuilder: (_, i) {
                  final item = cats[i];
                  final p = _prod(item.prodId);
                  return pop(
                    i,
                    Bouncy(
                      onTap: () => open(
                        context,
                        CatalogPage(
                          title: item.title,
                          initialCat: item.filter,
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: card(),
                        child: Column(
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: item.bg,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ph(p, r: 16),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 18),

          // Special Offer Bottom Banner (seperti bagian bawah layar Categories referensi)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [pink, pink2],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: pink.withValues(alpha: .28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Penawaran Spesial',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Diskon Hingga 30% OFF',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Bouncy(
                        onTap: () => open(
                          context,
                          const CatalogPage(title: 'Promo Spesial 30% OFF'),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: gold,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Belanja Sekarang',
                                style: TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: ink,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: gold,
                    size: 38,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────── HALAMAN KATALOG LENGKAP / WISHLIST (SESUAI LAYAR FASHION REFERENSI) ─────────────
class CatalogPage extends StatefulWidget {
  final String title;
  final String initialCat;
  final bool wishlistOnly;

  const CatalogPage({
    super.key,
    this.title = 'Katalog Produk',
    this.initialCat = 'Semua',
    this.wishlistOnly = false,
  });

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late String cat = widget.initialCat;
  String sortBy = 'Terpopuler';
  bool showSearch = false;
  bool isListView = false;
  final qCtrl = TextEditingController();

  @override
  void dispose() {
    qCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          var list = products.where((p) {
            if (widget.wishlistOnly && !app.wishlist.contains(p.id)) {
              return false;
            }
            return matchesProductFilter(p, cat, qCtrl.text);
          }).toList();
          list = sortCatalogProducts(list, sortBy);

          return Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              title: Text(
                widget.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: ink,
                  fontSize: 18,
                ),
              ),
              actions: [
                Bouncy(
                  onTap: () => setState(() => showSearch = !showSearch),
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.search_rounded, color: ink),
                  ),
                ),
                Bouncy(
                  onTap: () => setState(() => isListView = !isListView),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14, left: 6),
                    child: Icon(
                      isListView
                          ? Icons.grid_view_rounded
                          : Icons.view_agenda_outlined,
                      color: pink,
                    ),
                  ),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
              children: [
                if (showSearch) ...[
                  Container(
                    height: 46,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(color: pink.withValues(alpha: .2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: Colors.black45),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: qCtrl,
                            autofocus: true,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Cari di katalog ini...',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        if (qCtrl.text.isNotEmpty)
                          Bouncy(
                            onTap: () {
                              qCtrl.clear();
                              setState(() {});
                            },
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Colors.black45,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                // Baris Filter Pills (All / Wanita / Pria / Clogs / Slides / Aksesoris)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final k in _catalogFilterPills) ...[
                        pill(
                          k,
                          sel: cat == k,
                          onTap: () => setState(() => cat = k),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${list.length} produk tersedia',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (v) => setState(() => sortBy = v),
                      itemBuilder: (_) => [
                        for (final s in [
                          'Terpopuler',
                          'Termurah',
                          'Termahal',
                          'Rating ★',
                        ])
                          PopupMenuItem(value: s, child: Text('Urutkan: $s')),
                      ],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.swap_vert_rounded,
                              size: 16, color: pink),
                          const SizedBox(width: 4),
                          Text(
                            sortBy,
                            style: const TextStyle(
                              fontSize: 12,
                              color: pink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                buildResponsiveCatalogGrid(
                  context,
                  list,
                  isListView: isListView,
                  onRefresh: () => setState(() {}),
                ),
              ],
            ),
          );
        },
      );
}

// ───────────── HALAMAN DETAIL PRODUK LENGKAP (SESUAI LAYAR DETAIL REFERENSI) ─────────────
class ProductDetailPage extends StatefulWidget {
  final Product product;
  const ProductDetailPage(this.product, {super.key});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const _sizes = ['EU 36', 'EU 37', 'EU 38', 'EU 39', 'EU 40', 'EU 41'];
  static const _colorOptions = [
    ('Pastel Yellow', Color(0xFFFDE047)),
    ('Soft Pink', Color(0xFFF9A8D4)),
    ('Off-White', Color(0xFFF5F5F4)),
    ('Sunshine', Color(0xFFFACC15)),
    ('Glitter Pink', Color(0xFFEC4899)),
  ];

  // 5 sudut tampilan thumbnail (seperti 5 kotak thumbnail di bawah gambar utama pada referensi)
  static const _galleryViews = [
    (label: 'Utama', scale: 1.0, align: null),
    (label: 'Upper', scale: 1.28, align: Alignment(-0.15, -0.15)),
    (label: 'Insole', scale: 1.30, align: Alignment(0.18, 0.22)),
    (label: 'Detail', scale: 1.38, align: Alignment(-0.22, 0.06)),
    (label: 'Pasangan', scale: 1.14, align: Alignment(0.0, 0.04)),
  ];

  int selectedThumb = 0;
  String selectedSize = 'EU 38';
  String selectedColor = 'Pastel Yellow';
  int qty = 1;

  Product get p => widget.product;

  @override
  void initState() {
    super.initState();
    final curOpt = opt[p.id] ?? '';
    for (final s in _sizes) {
      if (curOpt.contains(s)) {
        selectedSize = s;
        break;
      }
    }
    for (final (name, _) in _colorOptions) {
      if (curOpt.toLowerCase().contains(name.toLowerCase())) {
        selectedColor = name;
        break;
      }
    }
  }

  void openFullPhoto() {
    showDialog(
      context: context,
      builder: (d) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                color: Colors.black,
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: ph(p, fit: BoxFit.contain),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Bouncy(
                onTap: () => Navigator.pop(d),
                child: const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.close_rounded, color: ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showSizeGuide() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (b) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Panduan Ukuran Sandal (EU)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ukur panjang telapak kakimu dari ujung tumit hingga ujung jari terpanjang:',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            for (final (eu, cm) in [
              ('EU 36', '22.5 - 23.0 cm'),
              ('EU 37', '23.1 - 23.5 cm'),
              ('EU 38', '23.6 - 24.0 cm'),
              ('EU 39', '24.1 - 24.5 cm'),
              ('EU 40', '24.6 - 25.2 cm'),
              ('EU 41', '25.3 - 26.0 cm'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      eu,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      cm,
                      style: const TextStyle(color: pink, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            PButton('Mengerti', () => Navigator.pop(b)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFav = app.wishlist.contains(p.id);
    final old = oldPrices[p.id] ?? (p.price * 1.25).round();
    final disc = discountPct(p.id, p.price);
    final view = _galleryViews[selectedThumb];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Detail Produk',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: ink,
          ),
        ),
        centerTitle: true,
        actions: [
          Bouncy(
            onTap: () {
              app.update(
                () => isFav
                    ? app.wishlist.remove(p.id)
                    : app.wishlist.add(p.id),
              );
              setState(() {});
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: pink,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Bouncy(
            onTap: () {
              Clipboard.setData(
                ClipboardData(text: '${p.name} - ${rp(p.price)} di $storeName'),
              );
              toast(context, 'Info produk disalin untuk dibagikan!');
            },
            child: Container(
              width: 38,
              height: 38,
              margin: const EdgeInsets.only(right: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.share_outlined, color: ink, size: 19),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // ───── HERO IMAGE SHOWCASE (TIDAK KEPOTONG & BISA DIZOOM) ─────
          Container(
            decoration: card(),
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 0.94,
                  child: Container(
                    decoration: BoxDecoration(
                      color: soft.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 3.2,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: KeyedSubtree(
                                key: ValueKey(selectedThumb),
                                child: ph(
                                  p,
                                  r: 18,
                                  scale: view.scale,
                                  align: view.align,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: pink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Hemat $disc%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: Bouncy(
                            onTap: openFullPhoto,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .92),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: .10),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_out_map_rounded,
                                    size: 14,
                                    color: pink,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Foto Utuh',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ───── 5 THUMBNAIL STRIP (SESUAI REFERENSI DETAIL PRODUK) ─────
                Row(
                  children: [
                    for (var i = 0; i < _galleryViews.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Bouncy(
                          onTap: () => setState(() => selectedThumb = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 64,
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              color: selectedThumb == i ? soft : lav,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selectedThumb == i
                                    ? pink
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ph(
                                  p,
                                  r: 11,
                                  scale: _galleryViews[i].scale,
                                  align: _galleryViews[i].align,
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: .48,
                                      ),
                                      borderRadius: const BorderRadius.vertical(
                                        bottom: Radius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      _galleryViews[i].label,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ───── JUDUL, RATING & HARGA (SESUAI LAYOUT REFERENSI) ─────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (var s = 0; s < 5; s++)
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 17,
                      ),
                    const SizedBox(width: 6),
                    Text(
                      '${p.rating} (${reviews[p.id] ?? 120} ulasan)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Stok Tersedia',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      rp(p.price),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: pink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      rp(old),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black38,
                        decoration: TextDecoration.lineThrough,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '-$disc%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 26),

                // ───── PILIH UKURAN (SELECT SIZE ALA REFERENSI) ─────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pilih Ukuran',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: ink,
                      ),
                    ),
                    Bouncy(
                      onTap: showSizeGuide,
                      child: const Text(
                        'Panduan Ukuran',
                        style: TextStyle(
                          fontSize: 12,
                          color: pink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 0; i < _sizes.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: Bouncy(
                          onTap: () => setState(() => selectedSize = _sizes[i]),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: selectedSize == _sizes[i]
                                  ? const LinearGradient(colors: [pink, pink2])
                                  : null,
                              color: selectedSize == _sizes[i] ? null : lav,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: selectedSize == _sizes[i]
                                  ? [
                                      BoxShadow(
                                        color: pink.withValues(alpha: .28),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Text(
                              _sizes[i].replaceAll('EU ', ''),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: selectedSize == _sizes[i]
                                    ? Colors.white
                                    : ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),

                // ───── PILIH WARNA ─────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pilih Warna',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: ink,
                      ),
                    ),
                    Text(
                      selectedColor,
                      style: const TextStyle(
                        fontSize: 12,
                        color: pink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (name, col) in _colorOptions)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Bouncy(
                            onTap: () => setState(() => selectedColor = name),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: selectedColor == name ? soft : lav,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selectedColor == name
                                      ? pink
                                      : Colors.transparent,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: col,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.black26),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    name,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: selectedColor == name ? pink : ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ───── JUMLAH (QUANTITY STEPPER ALA REFERENSI) ─────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Jumlah',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: ink,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: lav,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Bouncy(
                            onTap: () {
                              if (qty > 1) setState(() => qty--);
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.remove_rounded,
                                size: 16,
                                color: ink,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              '$qty',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: ink,
                              ),
                            ),
                          ),
                          Bouncy(
                            onTap: () => setState(() => qty++),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: pink,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ───── DESKRIPSI & KEUNGGULAN PRODUK ─────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Deskripsi & Spesifikasi',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  fullDesc[p.id] ??
                      desc[p.id] ??
                      'Sandal nyaman berkualitas premium dengan bantalan empuk dan slot charm 12mm.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (ic, t) in [
                      (Icons.cloud_outlined, 'EVA Foam Empuk'),
                      (Icons.water_drop_outlined, 'Tahan Air'),
                      (Icons.auto_awesome_outlined, 'Slot Charm 12mm'),
                      (Icons.verified_user_outlined, '100% Original'),
                    ])
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: soft.withValues(alpha: .65),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(ic, size: 14, color: pink),
                            const SizedBox(width: 5),
                            Text(
                              t,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),

      // ───── BOTTOM BAR: ADD TO CART + WISHLIST HEART (PERSIS REFERENSI) ─────
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12)],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Bouncy(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Chat Penjual')),
                      body: const ChatRoom('Penjual'),
                    ),
                  ),
                ),
                child: Container(
                  width: 50,
                  height: 52,
                  decoration: BoxDecoration(
                    color: lav,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: pink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PButton(
                  'Tambah ke Keranjang • ${rp(p.price * qty)}',
                  () {
                    opt[p.id] = 'Ukuran: $selectedSize • Warna: $selectedColor';
                    app.update(() {
                      for (var i = 0; i < qty; i++) {
                        app.cart.add(p);
                      }
                    });
                    toast(
                      context,
                      '${qty}x ${p.name} ($selectedSize) masuk keranjang',
                    );
                  },
                  icon: Icons.shopping_bag_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Bouncy(
                onTap: () {
                  app.update(
                    () => isFav
                        ? app.wishlist.remove(p.id)
                        : app.wishlist.add(p.id),
                  );
                  setState(() {});
                },
                child: Container(
                  width: 50,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isFav ? soft : lav,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isFav ? pink : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: pink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
