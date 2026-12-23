import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/leaf_visual.dart';

/// Halaman CRUD Data Penyakit (UC-05, FR-10, Tabel 6.2, Wireframe 8.2e).
class AdminPenyakitScreen extends StatelessWidget {
  final AppStore store;
  final bool embedded;

  const AdminPenyakitScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.penyakitList;

        return Scaffold(
          backgroundColor: AppTheme.pageBg,
          appBar: AppBar(
            automaticallyImplyLeading: !embedded,
            title: const Text(
              'Kelola Data Penyakit',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          floatingActionButton: Padding(
            padding: EdgeInsets.only(bottom: embedded ? 84 : 0),
            child: FloatingActionButton.extended(
              onPressed: () => _openForm(context, null),
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah'),
            ),
          ),
          body: ListView.separated(
            padding: EdgeInsets.fromLTRB(20, 8, 20, embedded ? 170 : 100),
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
                child: Row(
                  children: [
                    LeafVisual(
                      assetPath: item.assetImage,
                      kodeKelas: item.kodeKelas,
                      size: 54,
                      borderRadius: 15,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kelas ${item.kodeKelas} · ${item.namaLokal}',
                            style: const TextStyle(
                              fontSize: 14.5,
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
                          const SizedBox(height: 3),
                          Text(
                            'Diperbarui: ${formatTanggalId(item.diperbaruiPada)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openForm(context, item),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppTheme.primary,
                      ),
                      tooltip: 'Ubah',
                    ),
                    IconButton(
                      onPressed: () => _confirmDelete(context, item),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.tidakDikenali,
                      ),
                      tooltip: 'Hapus',
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, PenyakitModel item) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Hapus Data Penyakit?'),
        content: Text(
          'Menghapus "${item.namaLokal}" juga akan menghapus anjuran penanganan terkait.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.tidakDikenali,
            ),
            onPressed: () {
              store.hapusPenyakit(item.idPenyakit);
              Navigator.pop(context);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _openForm(BuildContext context, PenyakitModel? existing) {
    final kodeCtrl =
        TextEditingController(text: existing?.kodeKelas.toString() ?? '0');
    final namaLokalCtrl = TextEditingController(text: existing?.namaLokal ?? '');
    final namaInggrisCtrl =
        TextEditingController(text: existing?.namaInggris ?? '');
    final patogenCtrl = TextEditingController(text: existing?.patogen ?? '');
    final deskripsiCtrl = TextEditingController(text: existing?.deskripsi ?? '');
    final gejalaCtrl = TextEditingController(text: existing?.gejala ?? '');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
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
                  existing == null ? 'Tambah Data Penyakit' : 'Ubah Data Penyakit',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: kodeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kode kelas (0–4)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: namaLokalCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama lokal',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: namaInggrisCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Inggris',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: patogenCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Patogen / penyebab',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: gejalaCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Gejala visual pada daun',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deskripsiCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi singkat',
                  ),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Diperbarui: ${formatTanggalId(existing.diperbaruiPada)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final nama = namaLokalCtrl.text.trim();
                      final gejala = gejalaCtrl.text.trim();
                      if (nama.isEmpty || gejala.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Nama lokal dan gejala wajib diisi.'),
                          ),
                        );
                        return;
                      }
                      final kode = int.tryParse(kodeCtrl.text.trim()) ?? 0;

                      if (existing == null) {
                        store.tambahPenyakit(
                          kodeKelas: kode,
                          namaLokal: nama,
                          namaInggris: namaInggrisCtrl.text,
                          patogen: patogenCtrl.text,
                          deskripsi: deskripsiCtrl.text,
                          gejala: gejala,
                        );
                      } else {
                        store.ubahPenyakit(
                          existing.copyWith(
                            kodeKelas: kode,
                            namaLokal: nama,
                            namaInggris: namaInggrisCtrl.text.trim(),
                            patogen: patogenCtrl.text.trim(),
                            deskripsi: deskripsiCtrl.text.trim(),
                            gejala: gejala,
                          ),
                        );
                      }

                      Navigator.pop(sheetCtx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Data penyakit berhasil disimpan.'),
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
  }
}
