import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimens.dart';
import '../../constants/app_strings.dart';
import '../../config/app_routes.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/app_dialog.dart';

/// Halaman Profil Pengguna (Pelanggan / Admin / Guest)
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showEditProfileBottomSheet(BuildContext context, AuthProvider auth) {
    final namaController = TextEditingController(text: auth.userDisplayName ?? '');
    final teleponController = TextEditingController(text: auth.userPhone ?? '');
    final alamatController = TextEditingController(text: auth.userAddress ?? '');
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimens.radiusXL)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            top: AppDimens.paddingXXL,
            left: AppDimens.paddingXXL,
            right: AppDimens.paddingXXL,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + AppDimens.paddingXXL,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ubah Profil',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: AppDimens.paddingL),
                  CustomTextField(
                    controller: namaController,
                    label: 'Nama Lengkap',
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: AppDimens.paddingL),
                  CustomTextField(
                    controller: teleponController,
                    label: 'Nomor Telepon',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: AppDimens.paddingL),
                  CustomTextField(
                    controller: alamatController,
                    label: 'Alamat Pengiriman',
                    prefixIcon: Icons.home_outlined,
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppDimens.paddingXXL),
                  CustomButton(
                    text: 'Simpan Perubahan',
                    onPressed: () async {
                      final success = await auth.updateProfile(
                        namaLengkap: namaController.text,
                        noTelepon: teleponController.text,
                        alamat: alamatController.text,
                      );
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        AppDialog.showSnackBar(
                          context,
                          message: success
                              ? 'Profil berhasil diperbarui'
                              : 'Gagal memperbarui profil',
                          isError: !success,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.profile),
        actions: [
          if (auth.isLoggedIn)
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppColors.textPrimary),
              tooltip: 'Ubah Profil',
              onPressed: () => _showEditProfileBottomSheet(context, auth),
            ),
        ],
      ),
      body: auth.isLoggedIn
          ? _buildLoggedInView(context, auth)
          : _buildGuestView(context),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAMPILAN USER LOGIN
  // ═══════════════════════════════════════════════════════════
  Widget _buildLoggedInView(BuildContext context, AuthProvider auth) {
    final user = auth.userData;
    final bool isAdmin = auth.isAdmin;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimens.paddingL),
      child: Column(
        children: [
          // Header Kartu Profil
          Container(
            padding: const EdgeInsets.all(AppDimens.paddingL),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimens.radiusXL),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.surfaceVariant,
                  child: Text(
                    (auth.userDisplayName != null && auth.userDisplayName!.isNotEmpty)
                        ? auth.userDisplayName![0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.brand,
                    ),
                  ),
                ),
                const SizedBox(width: AppDimens.paddingL),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              auth.userDisplayName ?? 'Pelanggan Dapur Luna',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Badge Role
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isAdmin
                                  ? AppColors.brandDark
                                  : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isAdmin ? 'ADMIN' : 'PELANGGAN',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isAdmin ? Colors.white : AppColors.brandDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        auth.userEmail ?? '',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: AppDimens.fontS,
                        ),
                      ),
                      if (auth.userPhone != null && auth.userPhone!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          auth.userPhone!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppDimens.fontS,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.paddingL),

          // Shortcut Khusus Admin jika akun adalah Admin
          if (isAdmin) ...[
            Container(
              padding: const EdgeInsets.all(AppDimens.paddingL),
              decoration: BoxDecoration(
                color: AppColors.brand.withValues(alpha: 0.1),
                border: Border.all(color: AppColors.brand, width: 1.5),
                borderRadius: BorderRadius.circular(AppDimens.radiusL),
              ),
              child: Row(
                children: [
                  const Icon(Icons.admin_panel_settings, color: AppColors.brand, size: 32),
                  const SizedBox(width: AppDimens.paddingM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Panel Pengelola Toko',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.brandDark,
                          ),
                        ),
                        Text(
                          'Kelola produk katalog dan status pesanan masuk',
                          style: TextStyle(
                            fontSize: AppDimens.fontS,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(AppRoutes.adminDashboard);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Buka'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.paddingL),
          ] else ...[
            // Mode Pengujian & Akses Admin untuk Evaluasi (Langkah 6 .md)
            Container(
              padding: const EdgeInsets.all(AppDimens.paddingL),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimens.radiusL),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.shield_outlined, color: AppColors.brand, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Akses Panel Admin (Pengujian)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppDimens.fontM,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Akun kamu saat ini berperan sebagai Pelanggan. Kamu dapat langsung membuka Dashboard Admin atau mengubah akun menjadi Admin di database Firebase (Langkah 6 .md).',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushNamed(AppRoutes.adminDashboard);
                          },
                          icon: const Icon(Icons.dashboard_outlined, size: 16),
                          label: const Text('Buka Admin', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.brandDark,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final success = await auth.setRole(UserRole.admin);
                            if (context.mounted) {
                              AppDialog.showSnackBar(
                                context,
                                message: success
                                    ? 'Peran akun berhasil diubah ke Admin di Firestore!'
                                    : 'Gagal memperbarui peran akun.',
                                isError: !success,
                              );
                            }
                          },
                          icon: const Icon(Icons.verified_user, size: 16),
                          label: const Text('Jadikan Admin', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brand,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.paddingL),
          ],

          // Informasi Alamat Pengiriman
          Container(
            padding: const EdgeInsets.all(AppDimens.paddingL),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimens.radiusXL),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.location_on_outlined, color: AppColors.brand, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Alamat Pengiriman Utama',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppDimens.fontM,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  (user?.alamat != null && user!.alamat!.isNotEmpty)
                      ? user.alamat!
                      : 'Belum ada alamat pengiriman tersimpan. Sentuh tombol edit di atas untuk melengkapi.',
                  style: TextStyle(
                    color: (user?.alamat != null && user!.alamat!.isNotEmpty)
                        ? AppColors.textPrimary
                        : AppColors.textHint,
                    fontSize: AppDimens.fontS,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.paddingL),

          // Menu Tambahan
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimens.radiusXL),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined, color: AppColors.brand),
                  title: const Text('Riwayat Pesanan'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRoutes.orderHistory);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.shopping_bag_outlined, color: AppColors.brand),
                  title: const Text('Keranjang Belanja'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).pushNamed(AppRoutes.cart);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.paddingXXL),

          // Tombol Keluar
          CustomButton(
            text: AppStrings.logout,
            type: ButtonType.outlined,
            icon: Icons.logout,
            onPressed: () async {
              final confirm = await AppDialog.showConfirmation(
                context: context,
                title: 'Konfirmasi Keluar',
                message: 'Yakin ingin keluar dari akunmu?',
                confirmText: 'Keluar',
                isDestructive: true,
              );
              if (confirm == true && context.mounted) {
                await auth.logout();
                if (context.mounted) {
                  AppDialog.showSnackBar(context, message: 'Kamu telah keluar akun');
                }
              }
            },
          ),
          const SizedBox(height: AppDimens.paddingXXL),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAMPILAN GUEST (TAMU)
  // ═══════════════════════════════════════════════════════════
  Widget _buildGuestView(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.paddingXXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                size: 54,
                color: AppColors.brand,
              ),
            ),
            const SizedBox(height: AppDimens.paddingL),
            Text(
              'Halo, Pengunjung!',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: AppDimens.paddingS),
            const Text(
              'Kamu sedang menjelajahi Dapur Luna sebagai tamu. Masuk atau daftar untuk melakukan checkout, melihat riwayat pesanan, dan melunasi Pre-Order.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppDimens.fontM,
              ),
            ),
            const SizedBox(height: AppDimens.paddingXXL),
            CustomButton(
              text: AppStrings.login,
              icon: Icons.login,
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.login);
              },
            ),
            const SizedBox(height: AppDimens.paddingM),
            CustomButton(
              text: AppStrings.register,
              type: ButtonType.outlined,
              icon: Icons.person_add_outlined,
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.register);
              },
            ),
            const SizedBox(height: AppDimens.paddingXXL),
            const Divider(),
            const SizedBox(height: AppDimens.paddingM),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.adminDashboard);
              },
              icon: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.brandDark),
              label: const Text(
                'Buka Panel Admin (Mode Uji / Demo)',
                style: TextStyle(
                  color: AppColors.brandDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
