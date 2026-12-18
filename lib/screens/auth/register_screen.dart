import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../constants/app_strings.dart';
import '../../config/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/app_dialog.dart';

/// Halaman Registrasi Pelanggan Baru
/// Sesuai alur spesifikasi & gaya bahasa ramah Dapur Luna
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _teleponController = TextEditingController();
  final _alamatController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _teleponController.dispose();
    _alamatController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister({bool fromCheckout = false}) async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final success = await auth.register(
      email: _emailController.text,
      password: _passwordController.text,
      nama: _namaController.text,
      telepon: _teleponController.text,
      alamat: _alamatController.text.isNotEmpty ? _alamatController.text : null,
    );

    if (!mounted) return;

    if (success) {
      AppDialog.showSnackBar(
        context,
        message: 'Akun berhasil dibuat! Selamat bergabung di Dapur Luna.',
      );

      if (fromCheckout) {
        // Kembali ke alur checkout dengan keranjang utuh
        Navigator.of(context).pop(); // Tutup register
        Navigator.of(context).pop(true); // Tutup login & kembali ke checkout
      } else {
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      }
    } else if (auth.error != null) {
      AppDialog.showSnackBar(context, message: auth.error!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final bool fromCheckout = args?['fromCheckout'] == true;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingXXL),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Text(
                  AppStrings.registerTitle,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                ),
                const SizedBox(height: AppDimens.paddingXS),
                Text(
                  'Daftarkan dirimu untuk memesan roti & kue lezat kapan saja.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: AppDimens.paddingXL),

                // Nama Lengkap
                CustomTextField(
                  controller: _namaController,
                  label: AppStrings.fullName,
                  hint: 'Contoh: Budi Santoso',
                  prefixIcon: Icons.person_outline,
                  validator: Validators.fullName,
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Email
                CustomTextField(
                  controller: _emailController,
                  label: AppStrings.email,
                  hint: 'nama@email.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Nomor Telepon
                CustomTextField(
                  controller: _teleponController,
                  label: AppStrings.phone,
                  hint: 'Contoh: 081234567890',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Alamat (opsional)
                CustomTextField(
                  controller: _alamatController,
                  label: 'Alamat (Opsional)',
                  hint: 'Jl. Merpati No. 12, Natar',
                  prefixIcon: Icons.home_outlined,
                  maxLines: 2,
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Kata Sandi
                CustomTextField(
                  controller: _passwordController,
                  label: AppStrings.password,
                  hint: 'Minimal 6 karakter',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Konfirmasi Kata Sandi
                CustomTextField(
                  controller: _confirmPasswordController,
                  label: AppStrings.confirmPassword,
                  hint: 'Ulangi kata sandi',
                  prefixIcon: Icons.lock_reset_outlined,
                  isPassword: true,
                  validator: (val) {
                    return Validators.confirmPassword(_passwordController.text)(val);
                  },
                ),
                const SizedBox(height: AppDimens.paddingXXL),

                // Tombol Daftar
                CustomButton(
                  text: AppStrings.register,
                  isLoading: auth.isLoading,
                  onPressed: () => _handleRegister(fromCheckout: fromCheckout),
                ),
                const SizedBox(height: AppDimens.paddingL),

                // Sudah punya akun? Masuk
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      AppStrings.hasAccount,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        AppStrings.login,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.brand,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.paddingXXL),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
