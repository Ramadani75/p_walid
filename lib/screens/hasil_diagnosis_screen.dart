import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/leaf_visual.dart';
import '../widgets/metric_tile.dart';
import '../widgets/status_badge.dart';

/// Halaman Hasil Diagnosis & Detail Penyakit
/// (mengadaptasi layout layar kanan mockup referensi: header gradien melengkung,
/// baris kartu horizontal prediksi teratas, dan bottom sheet putih bertab dengan
/// grid kartu metrik 2 kolom).
class HasilDiagnosisScreen extends StatefulWidget {
  final AppStore store;
  final LogScanModel? logScan;
  final PenyakitModel? penyakitOnly;

  const HasilDiagnosisScreen({
    super.key,
    required this.store,
    this.logScan,
    this.penyakitOnly,
  });

  @override
  State<HasilDiagnosisScreen> createState() => _HasilDiagnosisScreenState();
}

class _HasilDiagnosisScreenState extends State<HasilDiagnosisScreen> {
  int _activeTab = 0; // 0: Gejala, 1: Penanganan, 2: Info Model

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final liveLog = widget.logScan == null
            ? null
            : widget.store.logScanList.firstWhere(
                (l) => l.idScan == widget.logScan!.idScan,
                orElse: () => widget.logScan!,
              );

        final penyakit = widget.penyakitOnly ??
            widget.store.getPenyakitById(liveLog?.idPenyakit);

        final isCatalogMode = liveLog == null;
        final status = isCatalogMode
            ? StatusDiagnosis.yakin
            : liveLog.status;
        final confidence = liveLog?.confidence ?? 1.0;
        final kodeKelas =
            penyakit?.kodeKelas ?? liveLog?.kodeKelasPrediksi ?? 5;
        final waktuProses = liveLog?.waktuProsesMs ?? 0;
        final penangananList = penyakit == null
            ? <PenangananModel>[]
            : widget.store.getPenangananUntukPenyakit(penyakit.idPenyakit);

        final topProbs = liveLog?.probabilitas.take(3).toList() ?? [];

        final headerTitle = isCatalogMode
            ? (penyakit?.namaLokal ?? '-')
            : status == StatusDiagnosis.yakin
                ? (penyakit?.namaLokal ?? namaKelasStandar(kodeKelas))
                : status == StatusDiagnosis.ragu
                    ? 'Belum pasti'
                    : 'Tidak dapat dikenali';

        final headerSubtitle = isCatalogMode
            ? (penyakit?.patogen ?? '-')
            : status == StatusDiagnosis.yakin
                ? (penyakit?.patogen ?? 'Kelas $kodeKelas')
                : status == StatusDiagnosis.ragu
                    ? 'Perlu dicek & difoto ulang'
                    : 'Foto bukan daun padi atau keyakinan rendah';

        return Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              // Header melengkung gradien hijau-teal (seperti header kanan mockup)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 12, 20, 24),
                decoration: BoxDecoration(
                  gradient: status == StatusDiagnosis.tidakDikenali
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF87171), Color(0xFFDC2626)],
                        )
                      : status == StatusDiagnosis.ragu
                          ? const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                            )
                          : AppTheme.headerGradient,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(32),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                            tooltip: 'Kembali',
                          ),
                          const Spacer(),
                          StatusBadge.dariDiagnosis(status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    headerTitle,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    headerSubtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 12.5,
                                      fontStyle: status == StatusDiagnosis.yakin
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    isCatalogMode
                                        ? 'Kelas #$kodeKelas'
                                        : formatPersen(confidence),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 44,
                                      fontWeight: FontWeight.w800,
                                      height: 1.0,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  child: LeafVisual(
                                    assetPath: isCatalogMode
                                        ? penyakit?.assetImage
                                        : liveLog.assetPreview,
                                    kodeKelas: kodeKelas,
                                    size: 82,
                                    borderRadius: 18,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isCatalogMode
                                      ? 'Basis Pengetahuan'
                                      : formatJam(liveLog.waktu),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Strip horizontal "Kemungkinan Teratas" (seperti strip "Forecast / Morning Afternoon Evening")
                      if (topProbs.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Kemungkinan Teratas',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${waktuProses}ms',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 102,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            scrollDirection: Axis.horizontal,
                            itemCount: topProbs.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, idx) {
                              final item = topProbs[idx];
                              final isTop = idx == 0;
                              return Container(
                                width: 122,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isTop
                                      ? AppTheme.primaryLight
                                          .withValues(alpha: 0.75)
                                      : AppTheme.surfaceTint,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isTop
                                        ? AppTheme.primary
                                        : AppTheme.cardBorder,
                                    width: isTop ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      item.namaKelas,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isTop
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    Text(
                                      formatPersen(item.probability),
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: isTop
                                            ? AppTheme.heroDeep
                                            : AppTheme.textMuted,
                                      ),
                                    ),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: item.probability,
                                        minHeight: 5,
                                        backgroundColor: Colors.white,
                                        color: isTop
                                            ? AppTheme.primary
                                            : AppTheme.textMuted
                                                .withValues(alpha: 0.4),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],

                      // Panel saran untuk hasil Ragu / Tidak Dikenali + Persetujuan kirim foto (Privasi NFR #6)
                      if (!isCatalogMode && status != StatusDiagnosis.yakin)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: status == StatusDiagnosis.ragu
                                  ? AppTheme.raguBg
                                  : AppTheme.tidakDikenaliBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      status == StatusDiagnosis.ragu
                                          ? Icons.help_rounded
                                          : Icons.error_rounded,
                                      color: status == StatusDiagnosis.ragu
                                          ? const Color(0xFFB45309)
                                          : AppTheme.tidakDikenali,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        status == StatusDiagnosis.ragu
                                            ? 'Foto kurang jelas (60–79%). Coba foto ulang di tempat terang atau tanyakan ke penyuluh.'
                                            : 'Gambar tidak dapat dikenali sebagai daun padi. Pastikan memotret 1 daun padi dengan jelas.',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textDark,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Material(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  borderRadius: BorderRadius.circular(14),
                                  clipBehavior: Clip.antiAlias,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    child: SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      dense: true,
                                      value: liveLog.disetujuiKirimFoto,
                                      activeThumbColor: AppTheme.primary,
                                      title: const Text(
                                        'Izinkan kirim foto untuk perbaikan model',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: const Text(
                                        'Opsional & anonim tanpa identitas pribadi',
                                        style: TextStyle(fontSize: 10.5),
                                      ),
                                      onChanged: (val) => widget.store
                                          .setPersetujuanKirimFoto(
                                              liveLog.idScan, val),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      const SizedBox(height: 16),

                      // Elevated White Sheet bertab (identik dengan bagian bawah mockup kanan!)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(32),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.heroDeep.withValues(alpha: 0.08),
                              blurRadius: 20,
                              offset: const Offset(0, -6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 42,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Tab bar teks rapi seperti "Weather | Wind | Precipitation"
                            Row(
                              children: [
                                _SheetTab(
                                  label: 'Gejala',
                                  active: _activeTab == 0,
                                  onTap: () => setState(() => _activeTab = 0),
                                ),
                                const SizedBox(width: 20),
                                _SheetTab(
                                  label: 'Penanganan',
                                  active: _activeTab == 1,
                                  onTap: () => setState(() => _activeTab = 1),
                                ),
                                if (!isCatalogMode) ...[
                                  const SizedBox(width: 20),
                                  _SheetTab(
                                    label: 'Info Model',
                                    active: _activeTab == 2,
                                    onTap: () => setState(() => _activeTab = 2),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 18),

                            if (_activeTab == 0)
                              _buildTabGejala(penyakit, liveLog, kodeKelas)
                            else if (_activeTab == 1)
                              _buildTabPenanganan(penangananList, status)
                            else if (liveLog != null)
                              _buildTabInfoModel(liveLog),

                            const SizedBox(height: 22),

                            // Catatan wajib Blueprint (Subbab 11.4 & Wireframe 8.1b)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: AppTheme.raguBg.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppTheme.ragu.withValues(alpha: 0.3),
                                ),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    color: Color(0xFFB45309),
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Hasil ini adalah alat bantu, bukan pengganti penyuluh. Dosis pestisida wajib mengikuti label produk atau penyuluh setempat.',
                                      style: TextStyle(
                                        fontSize: 11.8,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF78350F),
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  widget.store.setNavIndex(1);
                                },
                                icon: Icon(
                                  status == StatusDiagnosis.yakin
                                      ? Icons.camera_alt_rounded
                                      : Icons.refresh_rounded,
                                ),
                                label: Text(
                                  status == StatusDiagnosis.yakin
                                      ? 'Foto Daun Lain'
                                      : 'Foto Ulang',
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
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabGejala(
    PenyakitModel? penyakit,
    LogScanModel? log,
    int kodeKelas,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Grid 2 kolom metrik (seperti UV Index / Humidity / Dew Point / Visibility)
        GridView(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 88,
          ),
          children: [
            MetricTile(
              icon: Icons.coronavirus_rounded,
              iconColor: AppTheme.primary,
              iconBgColor: AppTheme.primaryLight,
              label: 'Patogen',
              value: penyakit?.patogen ?? 'Tidak diketahui',
            ),
            MetricTile(
              icon: Icons.tag_rounded,
              iconColor: AppTheme.info,
              iconBgColor: AppTheme.infoBg,
              label: 'Kode Kelas',
              value: 'Kelas $kodeKelas',
              subtitle: namaKelasStandar(kodeKelas),
            ),
            MetricTile(
              icon: Icons.speed_rounded,
              iconColor: AppTheme.yakin,
              iconBgColor: AppTheme.yakinBg,
              label: 'Waktu Proses',
              value: log == null ? 'Katalog' : '${log.waktuProsesMs} ms',
              subtitle: 'Target < 3000 ms',
            ),
            MetricTile(
              icon: Icons.cloud_done_rounded,
              iconColor: log?.sudahDisinkronkan == false
                  ? const Color(0xFFB45309)
                  : AppTheme.primary,
              iconBgColor: log?.sudahDisinkronkan == false
                  ? AppTheme.raguBg
                  : AppTheme.surfaceAlt,
              label: 'Status Sync',
              value: log == null
                  ? 'Lokal'
                  : (log.sudahDisinkronkan ? 'Tersinkron' : 'Antrean'),
            ),
          ],
        ),
        if (penyakit != null) ...[
          const SizedBox(height: 16),
          _InfoCard(
            title: 'Ciri Visual / Gejala',
            icon: Icons.visibility_rounded,
            body: penyakit.gejala,
          ),
          const SizedBox(height: 12),
          _InfoCard(
            title: 'Deskripsi Penyakit',
            icon: Icons.menu_book_rounded,
            body: penyakit.deskripsi,
          ),
          const SizedBox(height: 8),
          Text(
            'Terakhir diperbarui: ${formatTanggalId(penyakit.diperbaruiPada)}',
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
          ),
        ] else ...[
          const SizedBox(height: 14),
          const _InfoCard(
            title: 'Informasi',
            icon: Icons.info_rounded,
            body:
                'Kelas ini merupakan kelas penolakan atau hasil di bawah ambang keyakinan 60%. Silakan foto ulang daun padi dari jarak dekat pada pencahayaan terang.',
          ),
        ],
      ],
    );
  }

  Widget _buildTabPenanganan(
    List<PenangananModel> list,
    StatusDiagnosis status,
  ) {
    if (status == StatusDiagnosis.tidakDikenali || list.isEmpty) {
      return const _InfoCard(
        title: 'Belum Ada Anjuran',
        icon: Icons.eco_outlined,
        body:
            'Anjuran penanganan hanya ditampilkan untuk hasil daun padi yang teridentifikasi dengan baik. Silakan foto ulang atau hubungi penyuluh pertanian setempat.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Disusun berurutan sesuai prinsip Pengendalian Hama Terpadu (PHT): Budidaya → Hayati → Kimiawi.',
          style: TextStyle(
            fontSize: 12.2,
            color: AppTheme.textMuted,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),
        ...list.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceTint,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatusBadge.dariJenisPenanganan(item.jenis),
                        Text(
                          'Urutan #${item.urutan}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.uraian,
                      style: const TextStyle(
                        fontSize: 13.2,
                        color: AppTheme.textDark,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 14,
                          color: AppTheme.primary,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Validasi: ${item.sumberValidasi} · ${formatTanggalId(item.diperbaruiPada)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildTabInfoModel(LogScanModel log) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 88,
          ),
          children: [
            MetricTile(
              icon: Icons.memory_rounded,
              iconColor: AppTheme.primary,
              iconBgColor: AppTheme.primaryLight,
              label: 'Arsitektur',
              value: 'MobileNetV2',
              subtitle: 'TFLite float16',
            ),
            MetricTile(
              icon: Icons.photo_size_select_large_rounded,
              iconColor: AppTheme.info,
              iconBgColor: AppTheme.infoBg,
              label: 'Input Citra',
              value: '224 × 224 px',
              subtitle: 'Normalisasi -1..1',
            ),
            MetricTile(
              icon: Icons.fingerprint_rounded,
              iconColor: const Color(0xFF7C3AED),
              iconBgColor: const Color(0xFFEDE9FE),
              label: 'ID Perangkat',
              value: log.idPerangkat,
              subtitle: 'Anonim',
            ),
            MetricTile(
              icon: Icons.history_edu_rounded,
              iconColor: AppTheme.yakin,
              iconBgColor: AppTheme.yakinBg,
              label: 'Versi Model',
              value: 'v1.0',
              subtitle: '6 kelas Softmax',
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Distribusi Probabilitas 6 Kelas',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),
        ...log.probabilitas.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${p.kodeKelas} · ${p.namaKelas}',
                        style: const TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        formatPersen(p.probability),
                        style: const TextStyle(
                          fontSize: 12.2,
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
                      value: p.probability,
                      minHeight: 7,
                      backgroundColor: AppTheme.surfaceTint,
                      color: p.kodeKelas == log.kodeKelasPrediksi
                          ? AppTheme.primary
                          : AppTheme.heroTop.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _SheetTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SheetTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? AppTheme.textDark : AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: active ? 24 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String body;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: AppTheme.primary),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textDark,
              height: 1.42,
            ),
          ),
        ],
      ),
    );
  }
}
