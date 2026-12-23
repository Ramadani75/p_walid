import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/leaf_visual.dart';
import '../widgets/status_badge.dart';
import 'hasil_diagnosis_screen.dart';

/// Halaman Riwayat Pemindaian (FR-07) & Katalog Penyakit (basis pengetahuan lokal).
class RiwayatKatalogScreen extends StatefulWidget {
  final AppStore store;

  const RiwayatKatalogScreen({super.key, required this.store});

  @override
  State<RiwayatKatalogScreen> createState() => _RiwayatKatalogScreenState();
}

class _RiwayatKatalogScreenState extends State<RiwayatKatalogScreen> {
  int _segment = 0; // 0: Riwayat, 1: Katalog
  String _query = '';
  StatusDiagnosis? _filterStatus;

  @override
  Widget build(BuildContext context) {
    final pending = widget.store.pendingSyncCount;

    return Scaffold(
      backgroundColor: AppTheme.pageBg,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Riwayat & Katalog',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (pending > 0)
                        GestureDetector(
                          onTap: () => _syncNow(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.sync_rounded,
                                  color: Colors.white,
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Sync ($pending)',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Pencarian
                  TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: _segment == 0
                          ? 'Cari riwayat scan...'
                          : 'Cari penyakit atau patogen...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppTheme.primary,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Segmented toggle
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        _SegmentBtn(
                          label: 'Riwayat Scan (${widget.store.logScanList.length})',
                          active: _segment == 0,
                          onTap: () => setState(() => _segment = 0),
                        ),
                        _SegmentBtn(
                          label: 'Katalog (${widget.store.penyakitList.length})',
                          active: _segment == 1,
                          onTap: () => setState(() => _segment = 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: _segment == 0 ? _buildRiwayat() : _buildKatalog(),
          ),
        ],
      ),
    );
  }

  Widget _buildRiwayat() {
    final logs = widget.store.logScanList.where((log) {
      if (_filterStatus != null && log.status != _filterStatus) return false;
      if (_query.isEmpty) return true;
      final penyakit = widget.store.getPenyakitById(log.idPenyakit);
      final nama = (penyakit?.namaLokal ?? namaKelasStandar(log.kodeKelasPrediksi))
          .toLowerCase();
      return nama.contains(_query.toLowerCase()) ||
          log.idScan.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Column(
      children: [
        // Filter chips status
        SizedBox(
          height: 52,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            scrollDirection: Axis.horizontal,
            children: [
              _FilterChipItem(
                label: 'Semua',
                selected: _filterStatus == null,
                onTap: () => setState(() => _filterStatus = null),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'Yakin',
                selected: _filterStatus == StatusDiagnosis.yakin,
                onTap: () => setState(() => _filterStatus = StatusDiagnosis.yakin),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'Ragu',
                selected: _filterStatus == StatusDiagnosis.ragu,
                onTap: () => setState(() => _filterStatus = StatusDiagnosis.ragu),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'Tidak Dikenali',
                selected: _filterStatus == StatusDiagnosis.tidakDikenali,
                onTap: () => setState(
                    () => _filterStatus = StatusDiagnosis.tidakDikenali),
              ),
            ],
          ),
        ),
        Expanded(
          child: logs.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada riwayat sesuai filter.',
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final log = logs[idx];
                    final penyakit = widget.store.getPenyakitById(log.idPenyakit);
                    final nama = penyakit?.namaLokal ??
                        namaKelasStandar(log.kodeKelasPrediksi);

                    return InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => HasilDiagnosisScreen(
                              store: widget.store,
                              logScan: log,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppTheme.cardBorder),
                          boxShadow: AppTheme.softShadow(opacity: 0.04),
                        ),
                        child: Row(
                          children: [
                            LeafVisual(
                              assetPath: log.assetPreview,
                              kodeKelas: log.kodeKelasPrediksi,
                              size: 56,
                              borderRadius: 16,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          nama,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.textDark,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        formatPersen(log.confidence),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      StatusBadge.dariDiagnosis(
                                        log.status,
                                        compact: true,
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        log.sudahDisinkronkan
                                            ? Icons.cloud_done_rounded
                                            : Icons.cloud_off_rounded,
                                        size: 14,
                                        color: log.sudahDisinkronkan
                                            ? AppTheme.primary
                                            : AppTheme.ragu,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        log.sudahDisinkronkan
                                            ? 'Sync'
                                            : 'Antre',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: log.sudahDisinkronkan
                                              ? AppTheme.textMuted
                                              : const Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${formatTanggalId(log.waktu)} · ${formatJam(log.waktu)} · ${log.waktuProsesMs}ms',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  widget.store.hapusLogScan(log.idScan),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppTheme.textMuted,
                              ),
                              tooltip: 'Hapus riwayat',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildKatalog() {
    final list = widget.store.penyakitList.where((p) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.namaLokal.toLowerCase().contains(q) ||
          p.namaInggris.toLowerCase().contains(q) ||
          p.patogen.toLowerCase().contains(q);
    }).toList();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final item = list[idx];
        final jumlahAnjuran =
            widget.store.getPenangananUntukPenyakit(item.idPenyakit).length;

        return InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HasilDiagnosisScreen(
                  store: widget.store,
                  penyakitOnly: item,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.cardBorder),
              boxShadow: AppTheme.softShadow(opacity: 0.04),
            ),
            child: Row(
              children: [
                LeafVisual(
                  assetPath: item.assetImage,
                  kodeKelas: item.kodeKelas,
                  size: 62,
                  borderRadius: 18,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Kelas ${item.kodeKelas}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.heroDeep,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$jumlahAnjuran anjuran PHT',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.namaLokal,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        item.patogen,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.primary,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _syncNow(BuildContext context) {
    if (!widget.store.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Mode Offline aktif. Ubah ke Online di Beranda untuk sinkronisasi.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final count = widget.store.sinkronkanAntrean();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$count log berhasil disinkronkan ke cloud (simulasi).'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: active ? AppTheme.primary : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.textMuted,
          ),
        ),
      ),
    );
  }
}
