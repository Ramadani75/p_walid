import 'package:material_ui/material_ui.dart';
import '../database/database_helper.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';

/// Halaman Profil Akun untuk Petani (info akun, mode offline/online, sync, dan keluar).
class ProfilScreen extends StatelessWidget {
  final AppStore store;

  const ProfilScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final user = store.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.pageBg,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            decoration: const BoxDecoration(
              gradient: AppTheme.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.agriculture_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.namaLengkap ?? 'Petani',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Peran: Petani / Penyuluh',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GridView.count(
                    padding: EdgeInsets.zero,
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 86,
                    children: [
                      MetricTile(
                        icon: Icons.document_scanner_rounded,
                        iconColor: AppTheme.primary,
                        iconBgColor: AppTheme.primaryLight,
                        label: 'Total Scan',
                        value: '${store.logScanList.length}',
                      ),
                      MetricTile(
                        icon: Icons.cloud_upload_outlined,
                        iconColor: store.pendingSyncCount > 0
                            ? const Color(0xFFB45309)
                            : AppTheme.yakin,
                        iconBgColor: store.pendingSyncCount > 0
                            ? AppTheme.raguBg
                            : AppTheme.yakinBg,
                        label: 'Antrean Sync',
                        value: '${store.pendingSyncCount} log',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                      side: const BorderSide(color: AppTheme.cardBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: store.isOnline,
                          activeThumbColor: AppTheme.primary,
                          secondary: Icon(
                            store.isOnline
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                            color: AppTheme.primary,
                          ),
                          title: const Text(
                            'Mode Koneksi Online',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: const Text(
                            'Matikan untuk simulasi pemakaian di sawah tanpa sinyal',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          onChanged: (_) => store.toggleOnline(),
                        ),
                        const Divider(height: 1, color: AppTheme.cardBorder),
                        ListTile(
                          leading: const Icon(
                            Icons.sync_rounded,
                            color: AppTheme.info,
                          ),
                          title: const Text(
                            'Sinkronkan Antrean Log',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            store.pendingSyncCount > 0
                                ? '${store.pendingSyncCount} log menunggu dikirim'
                                : 'Semua log sudah tersinkron',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () async {
                            if (!store.isOnline) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Aktifkan Mode Koneksi Online terlebih dahulu.',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }
                            final res = await store.syncWithCloud();
                            if (!context.mounted) return;
                            final msg = store.isFirestoreActive
                                ? 'Sync Firestore selesai: ${res.uploadedLogs} log dikirim, ${res.pulledPenyakit} penyakit diperbarui.'
                                : '${res.uploadedLogs} log ditandai tersinkron (mode lokal).';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(msg),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, color: AppTheme.cardBorder),
                        ListTile(
                          leading: const Icon(
                            Icons.storage_rounded,
                            color: AppTheme.primary,
                          ),
                          title: const Text(
                            'Database Lokal',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            store.isSqliteActive
                                ? 'SQLite (${DatabaseHelper.dbName}) · Tersimpan offline'
                                : 'Memori sementara (aktif penuh di Android/iOS)',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                        const Divider(height: 1, color: AppTheme.cardBorder),
                        const ListTile(
                          leading: Icon(
                            Icons.memory_rounded,
                            color: AppTheme.yakin,
                          ),
                          title: Text(
                            'Versi Model AI',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${AppStore.modelVersion} · MobileNetV2',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: store.logout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Keluar / Ganti Akun'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.tidakDikenali,
                        side: const BorderSide(color: AppTheme.tidakDikenali),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
