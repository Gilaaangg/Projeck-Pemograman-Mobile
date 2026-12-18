import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../config/firebase_config.dart';
import '../models/enums.dart';

/// Service untuk inisialisasi / seeding data awal produk Dapur Luna di Firestore
class SeedService {
  final FirebaseFirestore? _firestore;

  SeedService({FirebaseFirestore? firestore})
      : _firestore = firestore ??
            (Firebase.apps.isNotEmpty ? FirebaseFirestore.instance : null);

  /// Daftar produk awal khas UMKM Dapur Luna Natar
  static final List<Map<String, dynamic>> defaultProducts = [
    // ─── Roti Basah ───
    {
      'nama': 'Bolen Pisang Keju Spesial',
      'deskripsi':
          'Pastry renyah dengan isian pisang raja manis, keju cheddar gurih, dan taburan keju di atasnya. Isi 10 pcs.',
      'harga': 35000,
      'kategori': ProductCategory.rotBasah.value,
      'gambar_url': 'https://images.unsplash.com/photo-1608198093002-ad4e005484ec?auto=format&fit=crop&w=600&q=80',
      'stok': 25,
      'aktif': true,
    },
    {
      'nama': 'Bolen Coklat Lumer',
      'deskripsi':
          'Pastry lapis dengan isian coklat premium yang meleleh di mulut dipadu potongan pisang manis. Isi 10 pcs.',
      'harga': 35000,
      'kategori': ProductCategory.rotBasah.value,
      'gambar_url': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=600&q=80',
      'stok': 20,
      'aktif': true,
    },
    {
      'nama': 'Lapis Legit Original Wisman',
      'deskripsi':
          'Lapis legit tradisional beraroma spekuk harum dengan mentega wisman asli. Tekstur lembut dan legit berlayer sempurna.',
      'harga': 130000,
      'kategori': ProductCategory.rotBasah.value,
      'gambar_url': 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=600&q=80',
      'stok': 10,
      'aktif': true,
    },
    {
      'nama': 'Lapis Legit Prunes Premium',
      'deskripsi':
          'Lapis legit kaya rasa dengan selipan buah prunes asam manis segar. Cocok untuk hidangan hari raya dan acara keluarga.',
      'harga': 150000,
      'kategori': ProductCategory.rotBasah.value,
      'gambar_url': 'https://images.unsplash.com/photo-1588195538326-c5b1e9f80a1b?auto=format&fit=crop&w=600&q=80',
      'stok': 8,
      'aktif': true,
    },
    {
      'nama': 'Roti Sobek Coklat Keju',
      'deskripsi':
          'Roti sobek lembut khas rumahan dengan isian kombinasi coklat pasta manis dan gurihnya parutan keju cheddar.',
      'harga': 28000,
      'kategori': ProductCategory.rotBasah.value,
      'gambar_url': 'https://images.unsplash.com/photo-1549931319-a545dcf3bc73?auto=format&fit=crop&w=600&q=80',
      'stok': 15,
      'aktif': true,
    },

    // ─── Roti Kering ───
    {
      'nama': 'Nastar Nanas Klasik (Toples 500g)',
      'deskripsi':
          'Kue kering mentega lumer di mulut dengan selai nanas asli buatan sendiri yang legit asam manis. Bebas bahan pengawet.',
      'harga': 85000,
      'kategori': ProductCategory.rotiKering.value,
      'gambar_url': 'https://images.unsplash.com/photo-1558961363-fa8fdf82db35?auto=format&fit=crop&w=600&q=80',
      'stok': 30,
      'aktif': true,
    },
    {
      'nama': 'Kastengel Keju Edam (Toples 500g)',
      'deskripsi':
          'Kue kering gurih dan renyah dibuat dengan paduan keju edam tua asli dan taburan cheddar renyah di atasnya.',
      'harga': 95000,
      'kategori': ProductCategory.rotiKering.value,
      'gambar_url': 'https://images.unsplash.com/photo-1499636136210-6f4ee915583e?auto=format&fit=crop&w=600&q=80',
      'stok': 25,
      'aktif': true,
    },
    {
      'nama': 'Putri Salju Mede (Toples 500g)',
      'deskripsi':
          'Kue kering dengan campuran kacang mede halus bertabur gula dingin manis yang langsung meleleh saat dimakan.',
      'harga': 80000,
      'kategori': ProductCategory.rotiKering.value,
      'gambar_url': 'https://images.unsplash.com/photo-1590080875515-8a3a8dc5735e?auto=format&fit=crop&w=600&q=80',
      'stok': 20,
      'aktif': true,
    },
    {
      'nama': 'Sagu Keju Renyah (Toples 450g)',
      'deskripsi':
          'Kue kering sagu bertekstur sangat lembut dengan aroma santan dan keju gurih yang otentik.',
      'harga': 75000,
      'kategori': ProductCategory.rotiKering.value,
      'gambar_url': 'https://images.unsplash.com/photo-1548848221-0c2e497ed557?auto=format&fit=crop&w=600&q=80',
      'stok': 20,
      'aktif': true,
    },
  ];

  /// Masukkan data produk ke Firestore jika koleksi masih kosong
  Future<int> seedInitialProducts({bool forceOverwrite = false}) async {
    if (_firestore == null) return defaultProducts.length;

    final productsCollection =
        _firestore.collection(FirebaseConfig.productsCollection);

    if (!forceOverwrite) {
      final existing = await productsCollection.limit(1).get();
      if (existing.docs.isNotEmpty) {
        return 0;
      }
    }

    final batch = _firestore.batch();
    final now = DateTime.now();

    for (final prod in defaultProducts) {
      final docRef = productsCollection.doc();
      final data = Map<String, dynamic>.from(prod);
      data['created_at'] = Timestamp.fromDate(now);
      data['updated_at'] = Timestamp.fromDate(now);
      batch.set(docRef, data);
    }

    await batch.commit();
    return defaultProducts.length;
  }
}
