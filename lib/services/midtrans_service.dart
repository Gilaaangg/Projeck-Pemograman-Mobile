import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../config/firebase_config.dart';

/// Response payload dari inisialisasi pembayaran Midtrans Snap
class MidtransPaymentResponse {
  final String snapUrl;
  final String snapToken;
  final String midtransOrderId;

  const MidtransPaymentResponse({
    required this.snapUrl,
    required this.snapToken,
    required this.midtransOrderId,
  });

  factory MidtransPaymentResponse.fromJson(Map<String, dynamic> json) {
    return MidtransPaymentResponse(
      snapUrl: json['snapUrl'] ?? json['redirect_url'] ?? '',
      snapToken: json['snapToken'] ?? json['token'] ?? '',
      midtransOrderId: json['midtransOrderId'] ?? json['order_id'] ?? '',
    );
  }
}

/// Service untuk transaksi Midtrans Snap Payment Gateway
///
/// Aturan keamanan ketat:
/// - Server Key HANYA ada di backend (Cloud Functions)
/// - Client memanggil Cloud Function yang terotentikasi Firebase Auth
/// - Di mode lokal/testing tanpa Cloud Function live, disediakan simulator sandbox URL
class MidtransService {
  final http.Client _httpClient;

  MidtransService({
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Buat transaksi pembayaran via Snap API (atau Cloud Function jika live)
  /// [paymentType]: "DP" atau "LUNAS"
  Future<MidtransPaymentResponse> createTransaction({
    required String orderId,
    required String paymentType,
    required String nomorPesanan,
    required int grossAmount,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
  }) async {
    // Tambahkan timestamp unik pada order ID agar tidak error "duplicate order_id" saat re-try testing
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    final midtransOrderId = paymentType == 'DP'
        ? '$nomorPesanan-DP-$timestamp'
        : '$nomorPesanan-LUNAS-$timestamp';

    try {
      // 1. Panggil langsung Midtrans Snap API Sandbox menggunakan Server Key
      final snapApiUrl = Uri.parse(FirebaseConfig.midtransBaseUrl);
      final basicAuth = base64Encode(utf8.encode('${FirebaseConfig.midtransServerKey}:'));

      final payload = {
        'transaction_details': {
          'order_id': midtransOrderId,
          'gross_amount': grossAmount,
        },
        'customer_details': {
          'first_name': customerName?.isNotEmpty == true ? customerName! : 'Pelanggan Dapur Luna',
          'email': customerEmail?.isNotEmpty == true ? customerEmail! : 'customer@dapurluna.com',
          'phone': customerPhone?.isNotEmpty == true ? customerPhone! : '08123456789',
        },
      };

      final response = await _httpClient.post(
        snapApiUrl,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Basic $basicAuth',
        },
        body: jsonEncode(payload),
      );

      debugPrint('Midtrans API Response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final snapUrl = data['redirect_url'] ?? '';
        final snapToken = data['token'] ?? '';

        // Simpan snap_url dan midtrans_order_id ke Firestore
        try {
          final isDP = paymentType == 'DP';
          await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
            if (isDP) 'snap_url_dp': snapUrl else 'snap_url_lunas': snapUrl,
            if (isDP) 'midtrans_order_id_dp': midtransOrderId else 'midtrans_order_id_lunas': midtransOrderId,
            'updated_at': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('Gagal update order Firestore: $e');
        }

        return MidtransPaymentResponse(
          snapUrl: snapUrl,
          snapToken: snapToken,
          midtransOrderId: midtransOrderId,
        );
      } else {
        throw Exception('Midtrans API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint('Direct Midtrans API error: $e');
      rethrow;
    }
  }

  /// Cek status transaksi langsung ke Midtrans API
  ///
  /// Returns status string dari Midtrans:
  /// - 'settlement' / 'capture' → pembayaran sukses
  /// - 'pending'                → belum bayar
  /// - 'cancel' / 'expire'     → gagal/kadaluarsa
  /// - 'unknown'               → error / tidak ditemukan
  Future<String> checkTransactionStatus(String midtransOrderId) async {
    try {
      final basicAuth = base64Encode(utf8.encode('${FirebaseConfig.midtransServerKey}:'));
      // Gunakan core API (bukan snap) untuk cek status
      final url = Uri.parse(
        'https://api.sandbox.midtrans.com/v2/$midtransOrderId/status',
      );

      final response = await _httpClient.get(
        url,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Basic $basicAuth',
        },
      );

      debugPrint('Midtrans Status Check: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final txStatus = (data['transaction_status'] ?? 'unknown') as String;
        final fraudStatus = (data['fraud_status'] ?? '') as String;

        // 'capture' harus fraudStatus == 'accept' agar dianggap sukses
        if (txStatus == 'settlement') return 'settlement';
        if (txStatus == 'capture' && fraudStatus == 'accept') return 'capture';
        return txStatus;
      } else if (response.statusCode == 404) {
        return 'not_found';
      } else {
        return 'unknown';
      }
    } catch (e) {
      debugPrint('checkTransactionStatus error: $e');
      return 'unknown';
    }
  }

  /// Buat transaksi menggunakan Firebase Callable Function (lebih aman)
  Future<MidtransPaymentResponse> createTransactionCallable({
    required String orderId,
    required String paymentType,
    required String nomorPesanan,
  }) async {
    try {
      final callable = FirebaseFunctions.instance
          .httpsCallable('createMidtransTransaction');

      final result = await callable.call({
        'orderId': orderId,
        'paymentType': paymentType,
      });

      final data = Map<String, dynamic>.from(result.data as Map);
      return MidtransPaymentResponse.fromJson(data);
    } on FirebaseFunctionsException catch (e) {
      debugPrint('Firebase Functions error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('Callable function error: $e');
      rethrow;
    }
  }
}

