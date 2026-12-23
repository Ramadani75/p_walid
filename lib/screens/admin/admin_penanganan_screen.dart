import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';

/// Halaman CRUD Data Penanganan PHT (UC-06, FR-11, Tabel 6.3).
/// Menampilkan urutan Budidaya -> Hayati -> Kimiawi serta validasi larangan dosis pestisida.
class AdminPenangananScreen extends StatefulWidget {
  final AppStore store;
  final bool embedded;

  const AdminPenangananScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  @override
  State<AdminPenangananScreen> createState() => _AdminPenangananScreenState();
}

class _AdminPenangananScreenState extends State<AdminPenangananScreen> {
  String? _selectedPenyakitId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final penyakitList = widget.store.penyakitList;
        final activeId = _selectedPenyakitId ??
            (penyakitList.isNotEmpty ? penyakitList.first.idPenyakit : null);
        final list = activeId == null
            ? <PenangananModel>[]
            : widget.store.getPenangananUntukPenyakit(activeId);

        return Scaffold(
          backgroundColor: AppTheme.pageBg,
          appBar: AppBar(
            automaticallyImplyLeading: !widget.embedded,
            title: const Text(
              'Kelola Penanganan (PHT)',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          floatingActionButton: Padding(
            padding: EdgeInsets.only(bottom: widget.embedded ? 84 : 0),
            child: FloatingActionButton.extended(
              onPressed: activeId == null
                  ? null
                  : () => _openForm(context, activeId, null),
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah'),
            ),
          ),
          body: Column(
            children: [
              // Pilihan penyakit horizontal
              SizedBox(
                height: 52,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: penyakitList.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final p = penyakitList[idx];
                    final selected = p.idPenyakit == activeId;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _selectedPenyakitId = p.idPenyakit),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.primary : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.cardBorder,
                          ),
                        ),
                        child: Text(
                          p.namaLokal,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : AppTheme.textMuted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada anjuran untuk penyakit ini.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          10,
                          20,
                          widget.embedded ? 170 : 100,
                        ),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final item = list[idx];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    StatusBadge.dariJenisPenanganan(item.jenis),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Urutan #${item.urutan}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      onPressed: () => _openForm(
                                        context,
                                        item.idPenyakit,
                                        item,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => widget.store
                                          .hapusPenanganan(item.idPenanganan),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: AppTheme.tidakDikenali,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.uraian,
                                  style: const TextStyle(
                                    fontSize: 13.2,
                                    height: 1.4,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Validasi: ${item.sumberValidasi} · ${formatTanggalId(item.diperbaruiPada)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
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

  void _openForm(
    BuildContext context,
    String idPenyakit,
    PenangananModel? existing,
  ) {
    var jenis = existing?.jenis ?? JenisPenanganan.budidaya;
    final urutanCtrl =
        TextEditingController(text: existing?.urutan.toString() ?? '1');
    final uraianCtrl = TextEditingController(text: existing?.uraian ?? '');
    final sumberCtrl = TextEditingController(
      text: existing?.sumberValidasi ?? 'Dr. Ir. Hendra Pratama',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      existing == null ? 'Tambah Anjuran PHT' : 'Ubah Anjuran PHT',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Jenis Penanganan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: JenisPenanganan.values.map((j) {
                        return ChoiceChip(
                          label: Text(j.label),
                          selected: jenis == j,
                          selectedColor: AppTheme.primaryLight,
                          onSelected: (_) => setModalState(() => jenis = j),
                        );
                      }).toList(),
                    ),
                    if (jenis == JenisPenanganan.kimiawi) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.raguBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Aturan PHT: untuk kimiawi hanya cantumkan bahan aktif, tanpa takaran dosis.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF78350F),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: urutanCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Urutan tampil',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: uraianCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Uraian anjuran',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: sumberCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Sumber validasi (pakar / instansi)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final uraian = uraianCtrl.text.trim();
                          final sumber = sumberCtrl.text.trim();
                          if (uraian.isEmpty || sumber.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Uraian dan sumber validasi wajib diisi.',
                                ),
                              ),
                            );
                            return;
                          }
                          final urutan = int.tryParse(urutanCtrl.text) ?? 1;

                          if (existing == null) {
                            widget.store.tambahPenanganan(
                              idPenyakit: idPenyakit,
                              jenis: jenis,
                              urutan: urutan,
                              uraian: uraian,
                              sumberValidasi: sumber,
                            );
                          } else {
                            widget.store.ubahPenanganan(
                              existing.copyWith(
                                jenis: jenis,
                                urutan: urutan,
                                uraian: uraian,
                                sumberValidasi: sumber,
                              ),
                            );
                          }

                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Anjuran penanganan disimpan.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
