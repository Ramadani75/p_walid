import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_models.dart';
import 'firebase_config.dart';

/// Layanan sinkronisasi data Cloud Firestore (`penyakit`, `penanganan`, `log_scan`)
/// mengikuti Kamus Data Bab 6.4 & alur offline-first FR-08 / FR-10 / FR-11 / FR-12.
class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // -------------------- PENYAKIT --------------------

  Future<List<PenyakitModel>> fetchAllPenyakit() async {
    final snap = await _firestore
        .collection(FirebaseConfig.colPenyakit)
        .orderBy('kode_kelas')
        .get();
    return snap.docs.map((doc) {
      final d = doc.data();
      final ts = d['diperbarui_pada'];
      return PenyakitModel(
        idPenyakit: (d['id_penyakit'] as String?) ?? doc.id,
        kodeKelas: (d['kode_kelas'] as int?) ?? 0,
        namaLokal: (d['nama_lokal'] as String?) ?? '',
        namaInggris: (d['nama_inggris'] as String?) ?? '',
        patogen: (d['patogen'] as String?) ?? '',
        deskripsi: (d['deskripsi'] as String?) ?? '',
        gejala: (d['gejala'] as String?) ?? '',
        assetImage: (d['asset_image'] as String?) ?? '',
        idAdmin: (d['id_admin'] as String?) ?? '',
        diperbaruiPada:
            ts is Timestamp ? ts.toDate() : DateTime.now(),
      );
    }).toList();
  }

  Future<void> upsertPenyakit(PenyakitModel item) async {
    await _firestore
        .collection(FirebaseConfig.colPenyakit)
        .doc(item.idPenyakit)
        .set({
      'id_penyakit': item.idPenyakit,
      'kode_kelas': item.kodeKelas,
      'nama_lokal': item.namaLokal,
      'nama_inggris': item.namaInggris,
      'patogen': item.patogen,
      'deskripsi': item.deskripsi,
      'gejala': item.gejala,
      'asset_image': item.assetImage,
      'id_admin': item.idAdmin,
      'diperbarui_pada': Timestamp.fromDate(item.diperbaruiPada),
    });
  }

  Future<void> deletePenyakit(String idPenyakit) async {
    await _firestore
        .collection(FirebaseConfig.colPenyakit)
        .doc(idPenyakit)
        .delete();
  }

  // -------------------- PENANGANAN --------------------

  Future<List<PenangananModel>> fetchAllPenanganan() async {
    final snap =
        await _firestore.collection(FirebaseConfig.colPenanganan).get();
    return snap.docs.map((doc) {
      final d = doc.data();
      final ts = d['diperbarui_pada'];
      return PenangananModel(
        idPenanganan: (d['id_penanganan'] as String?) ?? doc.id,
        idPenyakit: (d['id_penyakit'] as String?) ?? '',
        jenis: JenisPenanganan.values.firstWhere(
          (e) => e.name == d['jenis'],
          orElse: () => JenisPenanganan.budidaya,
        ),
        urutan: (d['urutan'] as int?) ?? 1,
        uraian: (d['uraian'] as String?) ?? '',
        sumberValidasi: (d['sumber_validasi'] as String?) ?? '',
        diperbaruiPada:
            ts is Timestamp ? ts.toDate() : DateTime.now(),
      );
    }).toList();
  }

  Future<void> upsertPenanganan(PenangananModel item) async {
    await _firestore
        .collection(FirebaseConfig.colPenanganan)
        .doc(item.idPenanganan)
        .set({
      'id_penanganan': item.idPenanganan,
      'id_penyakit': item.idPenyakit,
      'jenis': item.jenis.name,
      'urutan': item.urutan,
      'uraian': item.uraian,
      'sumber_validasi': item.sumberValidasi,
      'diperbarui_pada': Timestamp.fromDate(item.diperbaruiPada),
    });
  }

  Future<void> deletePenanganan(String idPenanganan) async {
    await _firestore
        .collection(FirebaseConfig.colPenanganan)
        .doc(idPenanganan)
        .delete();
  }

  // -------------------- LOG SCAN --------------------

  Future<void> pushLogScan(LogScanModel log) async {
    await _firestore.collection(FirebaseConfig.colLogScan).doc(log.idScan).set({
      'id_scan': log.idScan,
      'waktu': Timestamp.fromDate(log.waktu),
      'id_penyakit': log.idPenyakit,
      'kode_kelas_prediksi': log.kodeKelasPrediksi,
      'confidence': log.confidence,
      'status': log.status.dbValue,
      'versi_model': log.versiModel,
      'waktu_proses_ms': log.waktuProsesMs,
      'id_perangkat': log.idPerangkat,
      'url_foto': log.urlFoto,
      'disetujui_kirim_foto': log.disetujuiKirimFoto,
    });
  }

  Future<int> pushLogsBatch(List<LogScanModel> logs) async {
    if (logs.isEmpty) return 0;
    final batch = _firestore.batch();
    for (final log in logs) {
      final ref =
          _firestore.collection(FirebaseConfig.colLogScan).doc(log.idScan);
      batch.set(ref, {
        'id_scan': log.idScan,
        'waktu': Timestamp.fromDate(log.waktu),
        'id_penyakit': log.idPenyakit,
        'kode_kelas_prediksi': log.kodeKelasPrediksi,
        'confidence': log.confidence,
        'status': log.status.dbValue,
        'versi_model': log.versiModel,
        'waktu_proses_ms': log.waktuProsesMs,
        'id_perangkat': log.idPerangkat,
        'url_foto': log.urlFoto,
        'disetujui_kirim_foto': log.disetujuiKirimFoto,
      });
    }
    await batch.commit();
    return logs.length;
  }
}
