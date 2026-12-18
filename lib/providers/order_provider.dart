import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/order_model.dart';
import '../models/cart_item_model.dart';
import '../services/order_service.dart';
import '../services/midtrans_service.dart';

/// Provider untuk mengelola pesanan, kalkulasi DP, dan alur pembayaran Midtrans
class OrderProvider extends ChangeNotifier {
  final OrderService _orderService;
  final MidtransService _midtransService;

  List<OrderModel> _customerOrders = [];
  OrderModel? _currentOrderDetail;
  bool _isLoading = false;
  String? _error;

  OrderProvider({
    OrderService? orderService,
    MidtransService? midtransService,
  })  : _orderService = orderService ?? OrderService(),
        _midtransService = midtransService ?? MidtransService();

  // ─── Getters ───
  List<OrderModel> get customerOrders => _customerOrders;
  OrderModel? get currentOrderDetail => _currentOrderDetail;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Buat pesanan baru dari checkout
  Future<OrderModel?> checkoutOrder({
    required String userId,
    required List<CartItemModel> items,
    required OrderType jenisPesanan,
    required DeliveryMethod metodePengambilan,
    String? alamatPengiriman,
    String? catatan,
    int dpPersen = 50,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final order = await _orderService.createOrder(
        userId: userId,
        items: items,
        jenisPesanan: jenisPesanan,
        metodePengambilan: metodePengambilan,
        alamatPengiriman: alamatPengiriman,
        catatan: catatan,
        dpPersen: dpPersen,
      );

      _currentOrderDetail = order;
      _isLoading = false;
      notifyListeners();
      return order;
    } catch (e) {
      _isLoading = false;
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  /// Request Midtrans Snap Transaction URL
  Future<MidtransPaymentResponse?> requestMidtransPayment({
    required OrderModel order,
    required String paymentType, // "DP" atau "LUNAS"
    String? customerName,
    String? customerEmail,
    String? customerPhone,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Panggil Midtrans Snap API Sandbox langsung (sangat cepat & andal untuk demo)
      final int amount = paymentType == 'DP'
          ? (order.jumlahDp ?? order.totalHarga)
          : (order.perluLunasan ? (order.sisaPembayaran ?? order.totalHarga) : order.totalHarga);

      final response = await _midtransService.createTransaction(
        orderId: order.id,
        paymentType: paymentType,
        nomorPesanan: order.nomorPesanan,
        grossAmount: amount,
        customerName: customerName,
        customerEmail: customerEmail,
        customerPhone: customerPhone,
      );
      _isLoading = false;
      notifyListeners();
      return response;
    } catch (e) {
      _isLoading = false;
      _error = 'Gagal memproses pembayaran: $e';
      notifyListeners();
      return null;
    }
  }

  /// Ambil riwayat pesanan pelanggan
  Future<void> fetchCustomerOrders(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _orderService.getCustomerOrdersStream(userId).listen((orders) {
        _customerOrders = orders;
        _isLoading = false;
        notifyListeners();
      });
    } catch (e) {
      _isLoading = false;
      _error = 'Gagal memuat riwayat pesanan.';
      notifyListeners();
    }
  }

  /// Ambil detail 1 pesanan lengkap dengan items
  Future<void> fetchOrderDetail(String orderId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final order = await _orderService.getOrderWithItems(orderId);
      _currentOrderDetail = order;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = 'Gagal memuat detail pesanan.';
      notifyListeners();
    }
  }

  /// Batalkan pesanan oleh pelanggan
  Future<bool> cancelOrder(String orderId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _orderService.cancelOrderByCustomer(orderId);
      await fetchOrderDetail(orderId);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

