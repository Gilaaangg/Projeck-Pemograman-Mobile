import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../catalog/catalog_screen.dart';
import '../order/order_history_screen.dart';
import '../profile/profile_screen.dart';
import '../../providers/auth_provider.dart';
import '../../config/app_routes.dart';
import 'home_tab_view.dart';

/// Halaman Utama Aplikasi Dapur Luna dengan Bottom Navigation Bar
/// Tab Admin menggunakan push navigation (bukan IndexedStack)
/// untuk menghindari konflik AppBar saat admin menekan "Tampilan Pelanggan"
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Index ini hanya untuk tab yang masuk IndexedStack (non-admin tabs)
  // 0=Beranda, 1=Katalog, 2=Pesanan, 3=Profil
  int _pageIndex = 0;

  // Index tampilan BottomNavigationBar (termasuk tab Admin jika ada)
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final bool isAdmin = auth.isAdmin;

    // Pages di IndexedStack: Beranda(0), Katalog(1), Pesanan(2), Profil(3)
    final List<Widget> pages = [
      HomeTabView(onNavigateTab: (pageIdx) {
        setState(() {
          _pageIndex = pageIdx;
          _navIndex = pageIdx;
        });
      }),
      const CatalogScreen(),
      const OrderHistoryScreen(),
      const ProfileScreen(),
    ];

    // Pastikan index aman (tidak melebihi panjang pages)
    final int safePageIndex = _pageIndex.clamp(0, pages.length - 1);

    // Pastikan nav index aman
    final int navItemCount = isAdmin ? 5 : 4;
    final int safeNavIndex = _navIndex.clamp(0, navItemCount - 1);

    return Scaffold(
      body: IndexedStack(
        index: safePageIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: safeNavIndex,
        onTap: (navIdx) {
          if (isAdmin) {
            // Mapping nav index ke page index untuk mode admin:
            // navIdx: 0=Beranda, 1=Katalog, 2=Pesanan, 3=Admin(push), 4=Profil
            if (navIdx == 3) {
              // Tab Admin → push ke AdminDashboard sebagai halaman terpisah
              Navigator.of(context).pushNamed(AppRoutes.adminDashboard);
              return; // Jangan update _navIndex agar tab sebelumnya tetap aktif
            } else if (navIdx == 4) {
              // Tab Profil (index 4) → page index 3
              setState(() {
                _navIndex = navIdx;
                _pageIndex = 3;
              });
            } else {
              // Tab biasa (Beranda=0, Katalog=1, Pesanan=2)
              setState(() {
                _navIndex = navIdx;
                _pageIndex = navIdx;
              });
            }
          } else {
            // Mode non-admin: nav index = page index langsung (0-3)
            setState(() {
              _navIndex = navIdx;
              _pageIndex = navIdx;
            });
          }
        },
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_outlined),
            activeIcon: Icon(Icons.grid_view),
            label: 'Katalog',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Pesanan',
          ),
          if (isAdmin)
            const BottomNavigationBarItem(
              icon: Icon(Icons.admin_panel_settings_outlined),
              activeIcon: Icon(Icons.admin_panel_settings),
              label: 'Admin',
            ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
