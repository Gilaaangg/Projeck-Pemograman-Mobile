/// Konfigurasi Firebase untuk aplikasi Dapur Luna
///
/// PENTING: File ini berisi placeholder.
/// Konfigurasi sebenarnya akan di-generate oleh FlutterFire CLI.
/// Jalankan: flutterfire configure
class FirebaseConfig {
  FirebaseConfig._();

  // ─── Collection Names (Firestore) ───
  static const String usersCollection = 'users';
  static const String productsCollection = 'products';
  static const String ordersCollection = 'orders';
  static const String orderItemsSubcollection = 'order_items';

  // ─── Storage Paths ───
  static const String productImagesPath = 'product_images';

  // ─── Midtrans (Sandbox) ───
  // Client Key digunakan di app untuk Snap.js/SDK
  static const String midtransClientKey = 'SB-Mid-client-zhqiGiS1y0Bt28Vh';
  // Server Key untuk dev/demo sandbox langsung dari app
  static const String midtransServerKey = 'SB-Mid-server-uXs7c2yapea-QL0Dkz3E4D.3';
  static const String midtransBaseUrl =
      'https://app.sandbox.midtrans.com/snap/v1/transactions';
  static const String midtransSnapUrl =
      'https://app.sandbox.midtrans.com/snap/snap.js';

  // ─── Cloud Functions Base URL ───
  // Ganti dengan URL Cloud Functions yang sudah di-deploy
  static const String cloudFunctionsBaseUrl =
      'https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net';

  // ─── Order ID Prefix ───
  static const String orderIdPrefix = 'DL';

  // ─── DP Percentage (default dari dokumen spesifikasi) ───
  static const int defaultDpPersen = 50;

  // ─── Auto Cancel Duration (jam) ───
  static const int autoCancelHours = 24;

  // ─── Payment Methods ───
  static const List<String> paymentMethods = [
    'QRIS',
    'VA BCA',
    'GoPay',
  ];
}

