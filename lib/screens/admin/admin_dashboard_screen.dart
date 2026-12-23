import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/metric_tile.dart';
import '../../widgets/status_badge.dart';
import '../hasil_diagnosis_screen.dart';
import 'admin_log_screen.dart';

/// Dashboard Admin (Wireframe 8.2d + Indikator Monitoring Subbab 11.3).
class AdminDashboardScreen extends StatelessWidget {
  final AppStore store;

  const AdminDashboardScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final admin = store.currentAdmin;
    final raguPct = (store.proporsiRaguAtauGagal * 100).round();
    final bukanDaunPct = (store.proporsiBukanDaun * 100).round();
    final avgMs = store.rataRataWaktuProsesMs;
    final lowLogs = store.lowConfidenceLogs.take(4).toList();
    final dist = store.distribusiKelas;
    final totalLog = store.logScanList.isEmpty ? 1 : store.logScanList.length;

    final warnRagu = raguPct > 20;
    final warnBukanDaun = bukanDaunPct > 15;
    final warnWaktu = avgMs > 3000;

    return Scaffold(
      backgroundColor: AppTheme.pageBg,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 24),
            decoration: const BoxDecoration(
              gradient: AppTheme.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dashboard Admin',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              admin?.namaLengkap ?? 'Pakar Agronomi',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: store.logoutAdmin,
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                        ),
                        tooltip: 'Keluar Admin',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _HeaderBadge(
                        icon: Icons.memory_rounded,
                        label: 'Model v1.0',
                      ),
                      _HeaderBadge(
                        icon: store.isFirebaseAuthActive
                            ? Icons.verified_user_rounded
                            : Icons.cloud_off_rounded,
                        label: store.isFirebaseAuthActive
                            ? 'Firebase Auth'
                            : 'Mode Demo Lokal',
                      ),
                      _HeaderBadge(
                        icon: store.isSqliteActive
                            ? Icons.storage_rounded
                            : Icons.memory_rounded,
                        label: store.isSqliteActive
                            ? 'SQLite Aktif'
                            : 'Memori Lokal',
                      ),
                      if (store.pendingSyncCount > 0)
                        _HeaderBadge(
                          icon: Icons.schedule_rounded,
                          label: '${store.pendingSyncCount} Antre Sync',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Indikator Monitoring (Subbab 11.3 Blueprint)
                  const Text(
                    'Indikator Monitoring',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 88,
                    ),
                    children: [
                      MetricTile(
                        icon: Icons.document_scanner_rounded,
                        iconColor: AppTheme.primary,
                        iconBgColor: AppTheme.primaryLight,
                        label: 'Scan Hari Ini',
                        value: '${store.scanHariIni}',
                        subtitle: 'Total ${store.logScanList.length} log',
                      ),
                      MetricTile(
                        icon: Icons.help_outline_rounded,
                        iconColor: warnRagu
                            ? AppTheme.tidakDikenali
                            : const Color(0xFFB45309),
                        iconBgColor: warnRagu
                            ? AppTheme.tidakDikenaliBg
                            : AppTheme.raguBg,
                        label: 'Ragu/Gagal (7hr)',
                        value: '$raguPct%',
                        subtitle: warnRagu ? 'Perlu tinjau (>20%)' : 'Batas ≤20%',
                      ),
                      MetricTile(
                        icon: Icons.hide_image_outlined,
                        iconColor: warnBukanDaun
                            ? AppTheme.tidakDikenali
                            : AppTheme.info,
                        iconBgColor: warnBukanDaun
                            ? AppTheme.tidakDikenaliBg
                            : AppTheme.infoBg,
                        label: 'Bukan Daun',
                        value: '$bukanDaunPct%',
                        subtitle: warnBukanDaun
                            ? 'Perjelas panduan (>15%)'
                            : 'Batas ≤15%',
                      ),
                      MetricTile(
                        icon: Icons.speed_rounded,
                        iconColor:
                            warnWaktu ? AppTheme.tidakDikenali : AppTheme.yakin,
                        iconBgColor: warnWaktu
                            ? AppTheme.tidakDikenaliBg
                            : AppTheme.yakinBg,
                        label: 'Rata-rata Proses',
                        value: '${avgMs}ms',
                        subtitle:
                            warnWaktu ? 'Cek perangkat (>3s)' : 'Target <3000ms',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Tombol pengelolaan data (Wireframe 8.2d)
                  const Text(
                    'Pengelolaan Data',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _AdminActionCard(
                    icon: Icons.coronavirus_rounded,
                    color: AppTheme.primary,
                    bgColor: AppTheme.primaryLight,
                    title: 'Kelola Data Penyakit',
                    subtitle:
                        '${store.penyakitList.length} kelas aktif (Tambah, ubah, hapus)',
                    onTap: () => store.setNavIndex(1),
                  ),
                  const SizedBox(height: 10),
                  _AdminActionCard(
                    icon: Icons.healing_rounded,
                    color: AppTheme.yakin,
                    bgColor: AppTheme.yakinBg,
                    title: 'Kelola Data Penanganan (PHT)',
                    subtitle:
                        '${store.penangananList.length} anjuran tervalidasi (Budidaya/Hayati/Kimiawi)',
                    onTap: () => store.setNavIndex(2),
                  ),
                  const SizedBox(height: 10),
                  _AdminActionCard(
                    icon: Icons.analytics_outlined,
                    color: AppTheme.info,
                    bgColor: AppTheme.infoBg,
                    title: 'Pantau Log Pemindaian',
                    subtitle:
                        '${store.logScanList.length} log · ${store.pendingSyncCount} menunggu sinkronisasi',
                    onTap: () => store.setNavIndex(3),
                  ),
                  const SizedBox(height: 20),

                  // Low-confidence terbaru (Wireframe 8.2d)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Low-Confidence Terbaru',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdminLogScreen(
                              store: store,
                              onlyLowConfidence: true,
                            ),
                          ),
                        ),
                        child: const Text('Semua'),
                      ),
                    ],
                  ),
                  if (lowLogs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: const Text(
                        'Belum ada hasil ragu atau tidak dikenali.',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    )
                  else
                    ...lowLogs.map((log) {
                      final nama = store.getPenyakitById(log.idPenyakit)?.namaLokal ??
                          namaKelasStandar(log.kodeKelasPrediksi);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => HasilDiagnosisScreen(
                                store: store,
                                logScan: log,
                              ),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppTheme.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${formatJam(log.waktu)} · $nama',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          StatusBadge.dariDiagnosis(
                                            log.status,
                                            compact: true,
                                          ),
                                          if (log.disetujuiKirimFoto)
                                            const StatusBadge(
                                              label: 'Foto Disetujui',
                                              color: AppTheme.info,
                                              bgColor: AppTheme.infoBg,
                                              compact: true,
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  log.confidence.toStringAsFixed(2),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.heroDeep,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 14),

                  // Distribusi Kelas (Monitoring data drift 11.3 #4)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Distribusi Kelas Pemindaian',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Pemantauan perubahan sebaran kelas (data drift).',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(6, (kode) {
                          final count = dist[kode] ?? 0;
                          final ratio = count / totalLog;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      namaKelasStandar(kode),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '$count scan',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 7,
                                    backgroundColor: AppTheme.surfaceTint,
                                    color: kode == 5
                                        ? AppTheme.textMuted
                                        : AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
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

class _HeaderBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminActionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminActionCard({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.cardBorder),
          boxShadow: AppTheme.softShadow(opacity: 0.04),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.primary),
          ],
        ),
      ),
    );
  }
}
