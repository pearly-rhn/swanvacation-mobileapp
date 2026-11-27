import 'package:flutter/material.dart';

const storeName = 'Swanvacation';

/// Email yang otomatis menjadi ADMIN (masuk ke dasbor admin, bukan tampilan pelanggan).
/// Ganti/tambah email di sini. Akun ini harus didaftarkan dulu lewat "Daftar" atau Google.
const adminEmails = {'farrelfarhan102@gmail.com'};

/// Rekening tujuan transfer pelanggan. WAJIB diganti dengan rekening asli toko.
const adminBank = 'BCA 1234567890 a.n. Admin Swanvacation';

/// Kode promo umum (sekali pakai per akun). Tambah/ubah sesuai kebutuhan.
const promoCodes = {'DISKONSUMMER': 15000};

final opt = <String, String>{
  '1': 'Ukuran: EU 38 • Warna: Pastel Yellow',
  '2': 'Ukuran: EU 37 • Warna: Soft Pink',
  '3': 'Ukuran: EU 39 • Warna: Sunshine',
  '4': 'Ukuran: All Size • Warna: Glitter Pink',
  '5': 'Ukuran: EU 38 • Warna: Off-White',
};

final desc = <String, String>{
  '1': 'Bantalan ekstra empuk & ringan',
  '2': 'Termasuk 3 free charms lucu',
  '3': 'Desain edisi karakter & charms',
  '4': 'Kilau glitter premium & slot charm',
  '5': 'Desain geometrik 3D anti lecet',
};

final fullDesc = <String, String>{
  '1':
      'Sandal Cloud Marshmallow Slide & Clog berbahan EVA Foam ultra-ringan dengan bantalan ekstra empuk. Anti-slip, tahan air, mudah dibersihkan, dan dilengkapi lubang ventilasi yang kompatibel dengan pin Jibbitz 12mm.',
  '2':
      'Pastel Blossom Clogs hadir dengan warna soft pink elegan dan strap tumit ergonomis yang bisa diputar ke depan maupun belakang. Paket pembelian sudah termasuk 3 free charms eksklusif.',
  '3':
      'Sunshine Foam Slide edisi spesial dengan grafis monokrom artistik, strap kuning cerah, serta set Jibbitz karakter 3D yang unik. Memberikan kenyamanan maksimal sepanjang hari.',
  '4':
      'Koleksi sandal glitter shimmering dengan lapisan kilau tahan lama dan set charm aksesoris pilihan. Cocok untuk tampil standout saat hangout maupun santai.',
  '5':
      'Marshmallow Geometric Strap Slide dengan pahatan 3D faceted modern. Sol tebal empuk yang menopang telapak kaki dengan sempurna serta tali belakang lembut anti lecet.',
};

final reviews = <String, int>{'1': 128, '2': 94, '3': 76, '4': 52, '5': 210};

final oldPrices = <String, int>{
  '1': 450000,
  '2': 380000,
  '3': 550000,
  '4': 65000,
  '5': 260000,
};

final productSold = <String, int>{
  '1': 340,
  '2': 285,
  '3': 190,
  '4': 520,
  '5': 410,
};

final productCats = <String, List<String>>{
  '1': ['Wanita', 'Pria', 'Slides', 'Clogs'],
  '2': ['Wanita', 'Clogs'],
  '3': ['Pria', 'Wanita', 'Clogs', 'Slides', 'Aksesoris'],
  '4': ['Wanita', 'Aksesoris', 'Clogs'],
  '5': ['Wanita', 'Pria', 'Slides', 'Clogs'],
};

int discountPct(String id, int price) {
  final old = oldPrices[id] ?? (price * 1.25).round();
  if (old <= price) return 20;
  return (((old - price) / old) * 100).round().clamp(5, 70);
}

const wallets = {'GoPay': 520000, 'OVO': 140000, 'DANA': 300000};

const payIcons = {
  'GoPay': Icons.account_balance_wallet,
  'OVO': Icons.account_balance_wallet_outlined,
  'DANA': Icons.payments,
  'QRIS': Icons.qr_code_2,
  'Transfer ke Admin': Icons.account_balance,
};

const payColors = {
  'GoPay': Color(0xFF00AA13),
  'OVO': Color(0xFF4C2A86),
  'DANA': Color(0xFF118EEA),
  'QRIS': Color(0xFFEE4D2D),
  'Transfer ke Admin': Color(0xFF6366F1),
};

const visualKeywords = {
  '1': ['slide', 'slipper', 'sandal', 'flip', 'foam', 'footwear', 'white'],
  '2': ['clog', 'shoe', 'footwear', 'flower', 'pink', 'sandal'],
  '3': ['slide', 'sandal', 'flip', 'foam', 'yellow', 'footwear'],
  '4': ['flower', 'daisy', 'charm', 'jewelry', 'accessory', 'badge', 'petal', 'yellow'],
  '5': ['strap', 'sandal', 'slide', 'footwear', 'slipper', 'beige'],
};

const faqs = [
  (
    'Bagaimana cara memesan?',
    'Pilih sandal di Beranda lalu tambahkan ke keranjang. Buka tab Keranjang, pilih barang, tekan Checkout, pilih alamat dan metode pembayaran, lalu tekan Bayar Sekarang.',
  ),
  (
    'Metode pembayaran apa saja yang tersedia?',
    'GoPay, OVO, DANA, QRIS, dan Transfer Virtual Account ke rekening Admin. Kamu bisa mengatur metode utama di Profil > Metode Pembayaran.',
  ),
  (
    'Berapa lama batas waktu pembayaran?',
    'Setelah pesanan dibuat, kamu punya waktu 30 menit untuk membayar. Jika lewat, pesanan otomatis dibatalkan. Di halaman Checkout juga ada batas waktu 15 menit.',
  ),
  (
    'Apakah uang saya aman?',
    'Ya. Pembayaranmu ditahan dulu oleh Admin (escrow) dan baru diteruskan ke penjual setelah kamu menerima pesanan.',
  ),
  (
    'Bagaimana cara menerima pesanan?',
    'Saat paket sampai, buka Pesanan Saya lalu tekan Terima Pesanan + Foto dan foto paketnya. Setelah itu kamu bisa memberi rating.',
  ),
  (
    'Barang bermasalah, bagaimana komplen atau refund?',
    'Di Pesanan Saya, tekan Ajukan Komplen dan jelaskan masalahnya. Admin akan memeriksa; jika disetujui, uangmu dikembalikan (refund).',
  ),
  (
    'Di mana memasukkan kode voucher?',
    'Di halaman Checkout, pada kolom kode promo. Contoh kode: DISKONSUMMER (sekali pakai per akun).',
  ),
  (
    'Bagaimana mengubah alamat pengiriman?',
    'Buka Profil > Alamat Saya untuk menambah, mengubah, menghapus, atau menjadikan alamat sebagai utama. Saat checkout kamu juga bisa memilih alamat lain.',
  ),
  (
    'Saya lupa kata sandi.',
    'Di halaman masuk, tekan "Lupa sandi?" lalu masukkan emailmu. Tautan reset akan dikirim ke email tersebut. Akun Google tidak memakai sandi aplikasi.',
  ),
  (
    'Bagaimana menghubungi penjual atau Admin?',
    'Tekan tombol Chat di bawah, lalu pilih ruang Penjual atau Admin. Kami siap membantu 24 jam.',
  ),
];
