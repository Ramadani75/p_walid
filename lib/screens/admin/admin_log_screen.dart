import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';
import '../hasil_diagnosis_screen.dart';

/// Halaman Monitoring Log Pemindaian Admin (UC-07, FR-12, FR-13, Tabel 6.4).
class AdminLogScreen extends StatefulWidget {
  final AppStore store;
  final bool onlyLowConfidence;
  final bool embedded;

  const AdminLogScreen({
    super.key,
    required this.store,
    this.onlyLowConfidence = false,
    this.embedded = false,
  });

  @override
  State<AdminLogScreen> createState() => _AdminLogScreenState();
}

class _AdminLogScreenState extends State<AdminLogScreen> {
  late bool _lowOnly;

  @override
  void initState() {
    super.initState();
    _lowOnly = widget.onlyLowConfidence;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final logs = _lowOnly
            ? widget.store.lowConfidenceLogs
            : widget.store.logScanList;

        return Scaffold(
          backgroundColor: AppTheme.pageBg,
          appBar: AppBar(
            automaticallyImplyLeading: !widget.embedded,
            title: const Text(
              'Log Pemindaian',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              if (widget.store.pendingSyncCount > 0)
                TextButton.icon(
                  onPressed: () {
                    final n = widget.store.sinkronkanAntrean();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$n log disinkronkan (simulasi admin).'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: Text('Sync (${widget.store.pendingSyncCount})'),
                ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Log'),
                      selected: !_lowOnly,
                      selectedColor: AppTheme.primaryLight,
                      onSelected: (_) => setState(() => _lowOnly = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Low-Confidence'),
                      selected: _lowOnly,
                      selectedColor: AppTheme.raguBg,
                      onSelected: (_) => setState(() => _lowOnly = true),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: logs.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada log untuk ditampilkan.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          4,
                          20,
                          widget.embedded ? 110 : 40,
                        ),
                        itemCount: logs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final log = logs[idx];
                          final nama = widget.store
                                  .getPenyakitById(log.idPenyakit)
                                  ?.namaLokal ??
                              namaKelasStandar(log.kodeKelasPrediksi);

                          return InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => HasilDiagnosisScreen(
                                  store: widget.store,
                                  logScan: log,
                                ),
                              ),
                            ),
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppTheme.cardBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${log.idScan} · $nama',
                                        style: const TextStyle(
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                      Text(
                                        formatPersen(log.confidence),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      StatusBadge.dariDiagnosis(
                                        log.status,
                                        compact: true,
                                      ),
                                      StatusBadge(
                                        label: log.sudahDisinkronkan
                                            ? 'Tersinkron'
                                            : 'Antre Sync',
                                        color: log.sudahDisinkronkan
                                            ? AppTheme.primary
                                            : const Color(0xFFB45309),
                                        bgColor: log.sudahDisinkronkan
                                            ? AppTheme.primaryLight
                                            : AppTheme.raguBg,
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
                                  const SizedBox(height: 7),
                                  Text(
                                    '${formatTanggalId(log.waktu)} ${formatJam(log.waktu)} · ${log.waktuProsesMs}ms · ${log.idPerangkat}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
