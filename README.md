# 🍞 Dapur Luna

Aplikasi mobile penjualan & pemesanan roti/kue untuk UMKM Dapur Luna, Natar, Lampung Selatan.

## Tech Stack

| Layer | Teknologi |
|-------|-----------|
| Mobile App | Flutter (Dart) |
| Backend | Firebase (Auth, Firestore, Storage, Cloud Functions) |
| Payment | Midtrans Snap (Sandbox) |
| Local Storage | Hive (keranjang belanja) |
| State Management | Provider |

## Peran Pengguna

| Peran | Kemampuan |
|-------|-----------|
| **Guest** | Lihat katalog produk, isi keranjang |
| **Pelanggan** | Checkout, bayar, lihat riwayat, lunasi Pre-Order |
| **Admin** | Kelola produk (CRUD + soft delete), kelola pesanan |

## Struktur Project

```
Dapur Luna/
├── lib/
│   ├── config/           # Tema, routes, konfigurasi Firebase
│   ├── constants/        # Warna, string, dimensi
│   ├── models/           # Model data (User, Product, Order, Cart)
│   ├── providers/        # State management (Provider)
│   ├── services/         # Service layer (Auth, Firestore, Midtrans)
│   ├── screens/          # Halaman UI
│   │   ├── auth/         # Login, Register
│   │   ├── home/         # Home + Bottom Navigation
│   │   ├── catalog/      # Katalog, Detail Produk
│   │   ├── cart/         # Keranjang Belanja
│   │   ├── checkout/     # Checkout
│   │   ├── order/        # Riwayat, Detail Pesanan, Pembayaran
│   │   ├── profile/      # Profil Pengguna
│   │   └── admin/        # Panel Admin
│   │       ├── dashboard/
│   │       ├── products/ # CRUD Produk
│   │       └── orders/   # Kelola Pesanan
│   ├── widgets/          # Widget reusable
│   │   ├── common/       # Tombol, loading, snackbar, dll
│   │   ├── product/      # Card produk, grid produk
│   │   ├── cart/         # Item keranjang
│   │   └── order/        # Card pesanan, status badge
│   ├── utils/            # Utility (format rupiah, validasi, tanggal)
│   └── main.dart         # Entry point
├── cloud_functions/
│   └── functions/
│       ├── index.js      # Webhook Midtrans, auto-cancel, create transaction
│       └── package.json
├── firestore/
│   ├── firestore.rules   # Security rules Firestore
│   └── firestore.indexes.json
├── assets/
│   ├── images/
│   └── icons/
├── firebase.json
├── storage.rules
└── pubspec.yaml
```

## Setup & Instalasi

### Prasyarat
- Flutter SDK >= 3.47.0
- Node.js >= 20 (untuk Cloud Functions)
- Firebase CLI (`npm install -g firebase-tools`)
- FlutterFire CLI (`dart pub global activate flutterfire_cli`)
- Akun Firebase
- Akun Midtrans Sandbox

### Langkah 1: Clone & Install Dependencies

```bash
cd "Dapur Luna"
flutter pub get
```

### Langkah 2: Setup Firebase Project

1. Buat project baru di [Firebase Console](https://console.firebase.google.com/)
2. Aktifkan layanan berikut:
   - **Authentication** → Email/Password provider
   - **Cloud Firestore** → Buat database (mode production)
   - **Storage** → Buat bucket
   - **Cloud Functions** → Aktifkan (perlu Blaze plan)
3. Konfigurasi Flutter app:

```bash
firebase login
flutterfire configure --project=YOUR_PROJECT_ID
```

4. Update `.firebaserc` dengan project ID kamu

### Langkah 3: Deploy Firestore Rules & Indexes

```bash
firebase deploy --only firestore:rules,firestore:indexes
firebase deploy --only storage
```

### Langkah 4: Setup Cloud Functions

```bash
cd cloud_functions/functions
npm install

# Set environment variable Midtrans Server Key
firebase functions:secrets:set MIDTRANS_SERVER_KEY
# Masukkan: SB-Mid-server-XXXXXXX (dari dashboard Midtrans Sandbox)

# Deploy
firebase deploy --only functions
```

### Langkah 5: Setup Midtrans Sandbox

1. Daftar di [Midtrans Sandbox](https://dashboard.sandbox.midtrans.com/)
2. Ambil **Client Key** dan **Server Key** dari Settings → Access Keys
3. Update `lib/config/firebase_config.dart` dengan Client Key
4. Set Server Key sebagai secret di Cloud Functions (langkah 4)
5. Set **Notification URL** di dashboard Midtrans:
   ```
   https://REGION-PROJECT_ID.cloudfunctions.net/midtransWebhook
   ```

### Langkah 6: Buat Admin User

Setelah app berjalan, daftar sebagai pelanggan biasa, lalu ubah role-nya menjadi admin langsung di Firestore Console:

```
Collection: users → Document: {uid} → Field: role = "admin"
```

### Langkah 7: Jalankan Aplikasi

```bash
flutter run
```

## Aturan Bisnis Penting

1. **DP Pre-Order**: `jumlah_dp = ceil(total × dp_persen / 100)`, sisa = total − jumlah_dp
2. **Status pesanan & pembayaran dipisah** (`status_pesanan` & `status_pembayaran`)
3. **Keranjang di local storage** (Hive) — guest & pelanggan
4. **Setelah login dari checkout**, keranjang tetap utuh
5. **Order ID Midtrans unik**: `DL-XXXX-DP` dan `DL-XXXX-LUNAS`
6. **Soft delete produk**: produk yang pernah dipesan tidak boleh dihapus permanen
7. **Harga disalin ke order_items** saat pesanan dibuat
8. **Auto-cancel** pesanan belum bayar setelah 24 jam

## Palet Warna

| Peran | Kode | Contoh |
|-------|------|--------|
| Brand | `#B8793A` | 🟤 |
| Tombol | `#9A5F26` | 🟫 |
| Latar Belakang | `#FFF8E7` | 🟡 |
| Teks Utama | `#3E2A1A` | ⬛ |

## Lisensi

Hak Cipta © 2026 Dapur Luna. Hanya untuk keperluan akademik.
