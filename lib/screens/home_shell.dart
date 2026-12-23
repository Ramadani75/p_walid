import 'package:material_ui/material_ui.dart';
import '../state/app_store.dart';
import '../widgets/floating_bottom_nav.dart';
import 'admin/admin_dashboard_screen.dart';
import 'admin/admin_log_screen.dart';
import 'admin/admin_penanganan_screen.dart';
import 'admin/admin_penyakit_screen.dart';
import 'beranda_screen.dart';
import 'login_screen.dart';
import 'profil_screen.dart';
import 'riwayat_katalog_screen.dart';
import 'scan_screen.dart';

/// Gerbang utama aplikasi: wajib login (Petani atau Admin) sebelum masuk ke Beranda.
class HomeShell extends StatelessWidget {
  final AppStore store;

  const HomeShell({super.key, required this.store});

  static const _petaniNavItems = [
    NavItemData(icon: Icons.home_rounded, label: 'Beranda'),
    NavItemData(icon: Icons.document_scanner_rounded, label: 'Pindai'),
    NavItemData(icon: Icons.layers_rounded, label: 'Riwayat'),
    NavItemData(icon: Icons.person_rounded, label: 'Profil'),
  ];

  static const _adminNavItems = [
    NavItemData(icon: Icons.dashboard_rounded, label: 'Dashboard'),
    NavItemData(icon: Icons.coronavirus_rounded, label: 'Penyakit'),
    NavItemData(icon: Icons.healing_rounded, label: 'PHT'),
    NavItemData(icon: Icons.analytics_rounded, label: 'Log'),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!store.isLoggedIn) {
          return LoginScreen(store: store);
        }

        if (store.isAdminLoggedIn) {
          final adminScreens = [
            AdminDashboardScreen(store: store),
            AdminPenyakitScreen(store: store, embedded: true),
            AdminPenangananScreen(store: store, embedded: true),
            AdminLogScreen(store: store, embedded: true),
          ];
          final safeIdx =
              store.selectedNavIndex.clamp(0, adminScreens.length - 1);

          return Scaffold(
            extendBody: true,
            body: IndexedStack(
              index: safeIdx,
              children: adminScreens,
            ),
            bottomNavigationBar: FloatingBottomNav(
              items: _adminNavItems,
              currentIndex: safeIdx,
              badgeIndex: 3,
              badgeCount: store.pendingSyncCount,
              onTap: store.setNavIndex,
            ),
          );
        }

        final petaniScreens = [
          BerandaScreen(store: store),
          ScanScreen(store: store),
          RiwayatKatalogScreen(store: store),
          ProfilScreen(store: store),
        ];
        final safeIdx =
            store.selectedNavIndex.clamp(0, petaniScreens.length - 1);

        return Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: safeIdx,
            children: petaniScreens,
          ),
          bottomNavigationBar: FloatingBottomNav(
            items: _petaniNavItems,
            currentIndex: safeIdx,
            badgeIndex: 2,
            badgeCount: store.pendingSyncCount,
            onTap: store.setNavIndex,
          ),
        );
      },
    );
  }
}
