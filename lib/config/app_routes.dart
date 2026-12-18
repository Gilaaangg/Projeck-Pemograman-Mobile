import 'package:flutter/material.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/catalog/catalog_screen.dart';
import '../screens/catalog/product_detail_screen.dart';
import '../screens/cart/cart_screen.dart';
import '../screens/checkout/checkout_screen.dart';
import '../screens/order/order_history_screen.dart';
import '../screens/order/order_detail_screen.dart';
import '../screens/order/payment_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/admin/dashboard/admin_dashboard_screen.dart';
import '../screens/admin/products/product_form_screen.dart';
import '../screens/admin/products/admin_products_screen.dart';
import '../screens/admin/orders/admin_orders_screen.dart';
import '../screens/admin/orders/admin_order_detail_screen.dart';
import '../screens/splash_screen.dart';

/// Konfigurasi routing aplikasi Dapur Luna
class AppRoutes {
  AppRoutes._();

  // ─── Route Names ───
  static const String splash = '/';
  static const String home = '/home';
  static const String login = '/login';
  static const String register = '/register';
  static const String catalog = '/catalog';
  static const String productDetail = '/product-detail';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orderHistory = '/orders';
  static const String orderDetail = '/order-detail';
  static const String payment = '/payment';
  static const String profile = '/profile';

  // ─── Admin Routes ───
  static const String adminDashboard = '/admin';
  static const String adminProducts = '/admin/products';
  static const String adminProductForm = '/admin/products/form';
  static const String adminOrders = '/admin/orders';
  static const String adminOrderDetail = '/admin/orders/detail';

  /// Map seluruh route ke widget masing-masing
  static Map<String, WidgetBuilder> get routes {
    return {
      splash: (_) => const SplashScreen(),
      home: (_) => const HomeScreen(),
      login: (_) => const LoginScreen(),
      register: (_) => const RegisterScreen(),
      catalog: (_) => const CatalogScreen(),
      cart: (_) => const CartScreen(),
      checkout: (_) => const CheckoutScreen(),
      orderHistory: (_) => const OrderHistoryScreen(),
      profile: (_) => const ProfileScreen(),
      adminDashboard: (_) => const AdminDashboardScreen(),
      adminProducts: (_) => const AdminProductsScreen(),
      adminOrders: (_) => const AdminOrdersScreen(),
    };
  }

  /// Route yang membutuhkan argumen (pakai onGenerateRoute)
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case productDetail:
        final productId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => ProductDetailScreen(productId: productId),
          settings: settings,
        );

      case orderDetail:
        final orderId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderId: orderId),
          settings: settings,
        );

      case payment:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => PaymentScreen(
            snapUrl: args['snapUrl'] as String,
            orderId: args['orderId'] as String,
            midtransOrderId: args['midtransOrderId'] as String?,
          ),
          settings: settings,
        );

      case adminProductForm:
        final productId = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => ProductFormScreen(productId: productId),
          settings: settings,
        );

      case adminOrderDetail:
        final orderId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => AdminOrderDetailScreen(orderId: orderId),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Halaman tidak ditemukan'),
            ),
          ),
        );
    }
  }
}

