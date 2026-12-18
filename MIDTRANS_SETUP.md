# Setup Midtrans Payment Gateway - Dapur Luna

## 1. Daftar Akun Midtrans Sandbox
1. Buka https://dashboard.midtrans.com
2. Daftar / login
3. Pilih mode **Sandbox** (pojok kiri atas)
4. Pergi ke Settings > Access Keys
5. Catat:
   - **Server Key** (format: SB-Mid-server-XXXXX) → untuk Cloud Functions
   - **Client Key** (format: SB-Mid-client-XXXXX) → untuk Firebase Config

## 2. Update firebase_config.dart
Ganti placeholder di `lib/config/firebase_config.dart`:
```dart
static const String midtransClientKey = 'SB-Mid-client-XXXXX'; // Ganti ini
```

## 3. Deploy Cloud Functions
```bash
cd "E:\Semester 5\Dapur Luna"
npm install -g firebase-tools
firebase login
firebase init functions  # pilih project yang sudah ada
cd functions
npm install
firebase functions:config:set midtrans.server_key="SB-Mid-server-XXXXX"
firebase deploy --only functions
```

## 4. Update cloudFunctionsBaseUrl di firebase_config.dart
Setelah deploy, copy URL Cloud Functions dari terminal dan update:
```dart
static const String cloudFunctionsBaseUrl = 
    'https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net';
```

## 5. Test Pembayaran Sandbox
Gunakan kartu test Midtrans:
- **Kartu Kredit Sukses**: 4811 1111 1111 1114, CVV: 123, Exp: 01/25
- **VA BCA**: generate via Snap UI
- **GoPay**: approve via Midtrans Simulator di dashboard

## 6. Webhook (untuk auto-update status)
Di Midtrans Dashboard > Settings > Configuration:
- Payment Notification URL: `https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net/midtransWebhook`
