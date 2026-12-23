import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/leaf_visual.dart';
import '../widgets/status_badge.dart';
import 'hasil_diagnosis_screen.dart';

/// Halaman Beranda (mengadaptasi layout layar kiri mockup referensi:
/// latar gradien penuh hijau-teal, kapsul pencarian atas, hero besar + ilustrasi 3D +
/// statistik samping, baris kartu kaca horizontal, dan tombol utama pindai).
class BerandaScreen extends StatelessWidget {
  final AppStore store;

  const BerandaScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final recentLogs = store.logScanList.take(5).toList();
    final today = DateTime.now();
    final yakinCount = store.logScanList
        .where((l) => l.status == StatusDiagnosis.yakin)
        .length;
    final avgMs = store.rataRataWaktuProsesMs;
    final latestConfidence = store.logScanList.isNotEmpty
        ? store.logScanList.first.confidence
        : 0.92;

    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris tanggal & saklar Mode Offline/Online (FR-08)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (store.currentUser != null)
                          Text(
                            'Halo, ${store.currentUser!.namaLengkap}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        Text(
                          'Hari ini, ${formatTanggalId(today)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.86),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      store.toggleOnline();
                      final msg = store.isOnline
                          ? 'Mode Online aktif · Siap sinkronisasi log'
                          : 'Mode Offline aktif · Diagnosis tetap berjalan';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            store.isOnline
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            store.isOnline ? 'Online' : 'Offline',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Kapsul pencarian / lokasi cepat (seperti bar "Kebumen, Indonesia")
              GestureDetector(
                onTap: () => store.setNavIndex(2),
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: AppTheme.softShadow(opacity: 0.12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.eco_rounded,
                        color: AppTheme.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'PadiScan · Oryza sativa',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          size: 18,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Angka Hero besar (seperti "18°C" pada mockup kiri)
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatPersen(latestConfidence),
                    style: const TextStyle(
                      fontSize: 60,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 0.95,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'MobileNetV2',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Akurasi scan terakhir',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Baris Tengah: Ilustrasi 3D daun padi + statistik kanan (seperti Wind / Humid / Detailed)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 6,
                    child: Center(
                      child: Container(
                        width: 176,
                        height: 176,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(40),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.heroDeep.withValues(alpha: 0.25),
                              blurRadius: 30,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(40),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Positioned(
                                left: -59.8,
                                top: -27.2,
                                width: 265.0,
                                height: 223.2,
                                child: Image.asset(
                                  'assets/images/padi_bergoyang.gif',
                                  fit: BoxFit.fill,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) => Container(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    child: const Icon(
                                      Icons.eco_rounded,
                                      size: 84,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _HeroMetric(
                          label: 'Total Scan',
                          value: '${store.logScanList.length}',
                        ),
                        const SizedBox(height: 14),
                        _HeroMetric(
                          label: 'Yakin',
                          value: '$yakinCount',
                        ),
                        const SizedBox(height: 14),
                        _HeroMetric(
                          label: 'Kecepatan',
                          value: '${avgMs}ms',
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () => _showPanduanFotoDialog(context),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Panduan',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.open_in_new_rounded,
                                size: 15,
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Tombol aksi utama ramah satu tangan (NFR Kemudahan penggunaan)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => store.setNavIndex(1),
                  icon: const Icon(Icons.camera_alt_rounded, size: 20),
                  label: const Text('Ambil Foto & Deteksi Daun'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.heroDeep,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Banner kecil antrean sinkronisasi offline jika ada
              if (store.pendingSyncCount > 0)
                GestureDetector(
                  onTap: () => _handleQuickSync(context),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_upload_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${store.pendingSyncCount} log menunggu sinkronisasi ke cloud',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          store.isOnline ? 'Kirim' : 'Nanti',
                          style: const TextStyle(
                            color: AppTheme.gold,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const SizedBox(height: 8),

              // Bagian horizontal "Riwayat Terakhir" (seperti "Other City / View All")
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Riwayat Terakhir',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => store.setNavIndex(2),
                    child: Text(
                      'Lihat Semua',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              SizedBox(
                height: 132,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recentLogs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final log = recentLogs[index];
                    final penyakit = store.getPenyakitById(log.idPenyakit);
                    final nama =
                        penyakit?.namaLokal ?? namaKelasStandar(log.kodeKelasPrediksi);

                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => HasilDiagnosisScreen(
                              store: store,
                              logScan: log,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: 210,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                LeafVisual(
                                  assetPath: log.assetPreview,
                                  kodeKelas: log.kodeKelasPrediksi,
                                  size: 40,
                                  borderRadius: 12,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        log.status.label,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        nama,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: _GlassMiniStat(
                                    label: 'Yakin',
                                    value: formatPersen(log.confidence),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: _GlassMiniStat(
                                    label: 'Waktu',
                                    value: '${log.waktuProsesMs}ms',
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: _GlassMiniStat(
                                    label: 'Sync',
                                    value: log.sudahDisinkronkan ? 'OK' : 'Antre',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // Tips cepat memotret (Wireframe 8.1a)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.light_mode_rounded,
                        color: AppTheme.gold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tips: foto di siang hari, 1 daun memenuhi bingkai, dan fokus pada bercak gejala.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.94),
                          fontSize: 12.5,
                          height: 1.35,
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
    );
  }

  void _handleQuickSync(BuildContext context) {
    if (!store.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Aktifkan mode Online di kanan atas untuk mengirim antrean log.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final count = store.sinkronkanAntrean();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$count log pemindaian berhasil disinkronkan (simulasi).'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showPanduanFotoDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.tips_and_updates_rounded, color: AppTheme.primary),
            SizedBox(width: 8),
            Text(
              'Panduan Foto Terbaik',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TipLine(text: 'Ambil foto pada cahaya siang hari agar tidak gelap.'),
            _TipLine(text: 'Pastikan satu daun padi memenuhi bingkai kamera.'),
            _TipLine(text: 'Fokuskan pada bagian bercak atau perubahan warna.'),
            _TipLine(text: 'Hindari tangan bergoyang agar foto tidak buram.'),
            _TipLine(text: 'Resolusi minimal foto adalah 224 × 224 piksel.'),
            SizedBox(height: 10),
            StatusBadge(
              label: 'Hasil adalah alat bantu, bukan pengganti penyuluh',
              color: Color(0xFFB45309),
              bgColor: AppTheme.raguBg,
              compact: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _GlassMiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _GlassMiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 10,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _TipLine extends StatelessWidget {
  final String text;

  const _TipLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: AppTheme.yakin,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}
