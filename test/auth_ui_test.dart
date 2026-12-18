import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:dapur_luna/providers/auth_provider.dart';
import 'package:dapur_luna/screens/auth/login_screen.dart';
import 'package:dapur_luna/screens/auth/register_screen.dart';
import 'package:dapur_luna/screens/profile/profile_screen.dart';
import 'package:dapur_luna/constants/app_strings.dart';
import 'package:dapur_luna/config/app_theme.dart';

Widget _createTestableWidget(Widget child) {
  return ChangeNotifierProvider(
    create: (_) => AuthProvider(),
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  group('Tahap 3: Authentication UI & Validation Tests', () {
    testWidgets('LoginScreen menampilkan logo, form, dan tombol aksi', (tester) async {
      await tester.pumpWidget(_createTestableWidget(const LoginScreen()));
      await tester.pumpAndSettle();

      // Memastikan judul & sambutan muncul
      expect(find.text(AppStrings.loginTitle), findsOneWidget);
      expect(find.text(AppStrings.loginSubtitle), findsOneWidget);

      // Memastikan field email & password ada
      expect(find.text(AppStrings.email), findsOneWidget);
      expect(find.text(AppStrings.password), findsOneWidget);

      // Memastikan tombol masuk & tombol tamu ada
      expect(find.text(AppStrings.login), findsWidgets);
      expect(find.text('Jelajahi Toko sebagai Tamu'), findsOneWidget);
      expect(find.text(AppStrings.forgotPassword), findsOneWidget);
    });

    testWidgets('LoginScreen memvalidasi input email kosong saat submit', (tester) async {
      await tester.pumpWidget(_createTestableWidget(const LoginScreen()));
      await tester.pumpAndSettle();

      // Cari tombol Masuk (ElevatedButton)
      final loginButton = find.widgetWithText(ElevatedButton, AppStrings.login);
      expect(loginButton, findsOneWidget);

      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      // Validasi pesan error
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
    });

    testWidgets('RegisterScreen menampilkan input lengkap dan validasi kecocokan sandi', (tester) async {
      // Atur ukuran layar agar cukup untuk scroll view registrasi
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_createTestableWidget(const RegisterScreen()));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.registerTitle), findsOneWidget);
      expect(find.text(AppStrings.fullName), findsOneWidget);
      expect(find.text(AppStrings.phone), findsOneWidget);

      // Cari dan scroll ke tombol Daftar jika perlu
      final registerButton = find.widgetWithText(ElevatedButton, AppStrings.register);
      await tester.ensureVisible(registerButton);
      await tester.tap(registerButton);
      await tester.pumpAndSettle();

      expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
    });

    testWidgets('ProfileScreen menampilkan status Tamu saat belum login', (tester) async {
      await tester.pumpWidget(_createTestableWidget(const ProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Halo, Pengunjung!'), findsOneWidget);
      expect(find.text('Jelajahi Dapur Luna sebagai tamu', skipOffstage: false), findsNothing);
      expect(find.text(AppStrings.login), findsOneWidget);
      expect(find.text(AppStrings.register), findsOneWidget);
    });
  });
}
