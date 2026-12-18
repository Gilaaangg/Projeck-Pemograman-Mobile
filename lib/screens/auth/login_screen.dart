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

/// Halaman Masuk (Login) Pelanggan & Admin
/// Mengikuti referensi Figma dan palet warna Dapur Luna
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin({bool fromCheckout = false}) async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final success = await auth.login(
      _emailController.text,
      _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      AppDialog.showSnackBar(context, message: 'Selamat datang kembali!');

      if (fromCheckout) {
        // Kembali ke checkout dengan keranjang utuh
        Navigator.of(context).pop(true);
      } else if (auth.isAdmin) {
        // Admin diarahkan ke dashboard admin
        Navigator.of(context).pushReplacementNamed(AppRoutes.adminDashboard);
      } else {
        // Pelanggan diarahkan ke Home
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      }
    } else if (auth.error != null) {
      AppDialog.showSnackBar(context, message: auth.error!, isError: true);
    }
  }

  void _showForgotPasswordDialog() {
    final emailResetController = TextEditingController(text: _emailController.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lupa Kata Sandi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan email kamu untuk menerima tautan pemulihan kata sandi.',
              style: TextStyle(fontSize: AppDimens.fontS),
            ),
            const SizedBox(height: AppDimens.paddingM),
            CustomTextField(
              controller: emailResetController,
              hint: 'Email kamu',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = emailResetController.text.trim();
              if (Validators.email(email) == null) {
                Navigator.of(ctx).pop();
                final success = await context.read<AuthProvider>().resetPassword(email);
                if (mounted) {
                  AppDialog.showSnackBar(
                    context,
                    message: success
                        ? 'Tautan reset kata sandi telah dikirim ke email kamu.'
                        : 'Gagal mengirim email reset.',
                    isError: !success,
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.button,
              foregroundColor: Colors.white,
            ),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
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
        leading: fromCheckout
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingXXL),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo & Brand Header
                  Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(AppDimens.radiusXXL),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brand.withValues(alpha: 0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.bakery_dining_rounded,
                        size: 52,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimens.paddingL),

                  // Salam Sambutan Ramah
                  Text(
                    AppStrings.loginTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                  ),
                  const SizedBox(height: AppDimens.paddingXS),
                  Text(
                    fromCheckout
                        ? 'Masuk sebentar ya untuk menyelesaikan pesananmu'
                        : AppStrings.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: AppDimens.paddingXXL),

                  // Input Email
                  CustomTextField(
                    controller: _emailController,
                    label: AppStrings.email,
                    hint: 'nama@email.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: AppDimens.paddingL),

                  // Input Password
                  CustomTextField(
                    controller: _passwordController,
                    label: AppStrings.password,
                    hint: '••••••••',
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                    validator: Validators.password,
                  ),

                  // Lupa Password Link
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showForgotPasswordDialog,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text(
                        AppStrings.forgotPassword,
                        style: TextStyle(
                          fontSize: AppDimens.fontS,
                          color: AppColors.brand,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimens.paddingM),

                  // Tombol Masuk
                  CustomButton(
                    text: AppStrings.login,
                    isLoading: auth.isLoading,
                    onPressed: () => _handleLogin(fromCheckout: fromCheckout),
                  ),
                  const SizedBox(height: AppDimens.paddingL),

                  // Pilihan Masuk Sebagai Tamu / Browse Katalog Dulu
                  if (!fromCheckout) ...[
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
                      },
                      icon: const Icon(Icons.storefront_outlined, size: 20),
                      label: const Text('Jelajahi Toko sebagai Tamu'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brandDark,
                        side: const BorderSide(color: AppColors.border),
                        minimumSize: const Size.fromHeight(AppDimens.buttonHeight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppDimens.radiusL),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimens.paddingL),
                  ],

                  // Belum punya akun? Daftar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        AppStrings.noAccount,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pushNamed(
                            AppRoutes.register,
                            arguments: {'fromCheckout': fromCheckout},
                          );
                        },
                        child: const Text(
                          AppStrings.register,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.brand,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
