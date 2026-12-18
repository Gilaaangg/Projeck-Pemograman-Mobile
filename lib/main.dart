import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'config/app_theme.dart';
import 'config/app_routes.dart';
import 'firebase_options.dart';
import 'constants/app_strings.dart';
import 'providers/providers.dart';

/// Entry point aplikasi Dapur Luna
///
/// Inisialisasi:
/// 1. Orientasi layar (portrait)
/// 2. Local storage Hive untuk keranjang offline
/// 3. Inisialisasi Firebase (aman jika belum dikonfigurasi)
/// 4. State management global (MultiProvider)
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ─── Orientasi portrait only ───
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // ─── Inisialisasi Hive (local storage keranjang) ───
  await Hive.initFlutter();
  await Hive.openBox(CartProvider.boxName); // Box untuk keranjang belanja

  // ─── Inisialisasi format tanggal Indonesia ───
  await initializeDateFormatting('id_ID', null);

  // ─── Inisialisasi Firebase ───
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  } catch (e) {
    debugPrint('Error: Firebase gagal diinisialisasi: $e');
  }

  runApp(const DapurLunaApp());
}

class DapurLunaApp extends StatelessWidget {
  const DapurLunaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,

        // ─── Tema ───
        theme: AppTheme.lightTheme,

        // ─── Routes ───
        initialRoute: AppRoutes.splash,
        routes: AppRoutes.routes,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
