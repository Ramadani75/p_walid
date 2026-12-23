import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/app_models.dart';

/// Helper database lokal SQLite (`padiscan.db`) mengikuti Kamus Data Bab 6.4
/// Blueprint: tabel `admin`, `penyakit`, `penanganan`, dan `log_scan`.
class DatabaseHelper {
  static const String dbName = 'padiscan.db';
  static const int dbVersion = 1;

  static const String tableAdmin = 'admin';
  static const String tablePenyakit = 'penyakit';
  static const String tablePenanganan = 'penanganan';
  static const String tableLogScan = 'log_scan';

  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;

  bool get isOpen => _db != null && _db!.isOpen;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, dbName);

    _db = await openDatabase(
      fullPath,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabel 6.1 Kamus Data Admin
    await db.execute('''
      CREATE TABLE $tableAdmin (
        id_admin TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        nama_lengkap TEXT NOT NULL,
        dibuat_pada INTEGER NOT NULL
      )
    ''');

    // Tabel 6.2 Kamus Data Penyakit
    await db.execute('''
      CREATE TABLE $tablePenyakit (
        id_penyakit TEXT PRIMARY KEY,
        kode_kelas INTEGER NOT NULL,
        nama_lokal TEXT NOT NULL,
        nama_inggris TEXT NOT NULL,
        patogen TEXT NOT NULL,
        deskripsi TEXT NOT NULL,
        gejala TEXT NOT NULL,
        asset_image TEXT NOT NULL,
        id_admin TEXT NOT NULL,
        diperbarui_pada INTEGER NOT NULL
      )
    ''');

    // Tabel 6.3 Kamus Data Penanganan (PHT)
    await db.execute('''
      CREATE TABLE $tablePenanganan (
        id_penanganan TEXT PRIMARY KEY,
        id_penyakit TEXT NOT NULL,
        jenis TEXT NOT NULL,
        urutan INTEGER NOT NULL,
        uraian TEXT NOT NULL,
        sumber_validasi TEXT NOT NULL,
        diperbarui_pada INTEGER NOT NULL,
        FOREIGN KEY (id_penyakit) REFERENCES $tablePenyakit (id_penyakit)
          ON DELETE CASCADE
      )
    ''');

    // Tabel 6.4 Kamus Data Log Scan
    await db.execute('''
      CREATE TABLE $tableLogScan (
        id_scan TEXT PRIMARY KEY,
        waktu INTEGER NOT NULL,
        id_penyakit TEXT,
        kode_kelas_prediksi INTEGER NOT NULL,
        confidence REAL NOT NULL,
        status TEXT NOT NULL,
        versi_model TEXT NOT NULL,
        waktu_proses_ms INTEGER NOT NULL,
        id_perangkat TEXT NOT NULL,
        url_foto TEXT,
        sudah_disinkronkan INTEGER NOT NULL DEFAULT 0,
        disetujui_kirim_foto INTEGER NOT NULL DEFAULT 0,
        asset_preview TEXT,
        probabilitas_json TEXT NOT NULL
      )
    ''');
  }

  /// Mengisi data awal Blueprint bila database baru pertama kali dibuat.
  Future<void> seedIfEmpty({
    required AdminModel admin,
    required List<PenyakitModel> penyakitList,
    required List<PenangananModel> penangananList,
    required List<LogScanModel> logScanList,
  }) async {
    final db = await database;
    final countResult =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM $tablePenyakit');
    final count = Sqflite.firstIntValue(countResult) ?? 0;
    if (count > 0) return;

    await db.transaction((txn) async {
      await txn.insert(
        tableAdmin,
        _adminToMap(admin),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      for (final item in penyakitList) {
        await txn.insert(
          tablePenyakit,
          _penyakitToMap(item),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final item in penangananList) {
        await txn.insert(
          tablePenanganan,
          _penangananToMap(item),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final item in logScanList) {
        await txn.insert(
          tableLogScan,
          _logScanToMap(item),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  // -------------------- PENYAKIT --------------------

  Future<List<PenyakitModel>> getAllPenyakit() async {
    final db = await database;
    final rows = await db.query(tablePenyakit, orderBy: 'kode_kelas ASC');
    return rows.map(_penyakitFromMap).toList();
  }

  Future<void> insertPenyakit(PenyakitModel item) async {
    final db = await database;
    await db.insert(
      tablePenyakit,
      _penyakitToMap(item),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updatePenyakit(PenyakitModel item) async {
    final db = await database;
    await db.update(
      tablePenyakit,
      _penyakitToMap(item),
      where: 'id_penyakit = ?',
      whereArgs: [item.idPenyakit],
    );
  }

  Future<void> deletePenyakit(String idPenyakit) async {
    final db = await database;
    await db.delete(
      tablePenyakit,
      where: 'id_penyakit = ?',
      whereArgs: [idPenyakit],
    );
  }

  // -------------------- PENANGANAN --------------------

  Future<List<PenangananModel>> getAllPenanganan() async {
    final db = await database;
    final rows = await db.query(tablePenanganan, orderBy: 'urutan ASC');
    return rows.map(_penangananFromMap).toList();
  }

  Future<void> insertPenanganan(PenangananModel item) async {
    final db = await database;
    await db.insert(
      tablePenanganan,
      _penangananToMap(item),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updatePenanganan(PenangananModel item) async {
    final db = await database;
    await db.update(
      tablePenanganan,
      _penangananToMap(item),
      where: 'id_penanganan = ?',
      whereArgs: [item.idPenanganan],
    );
  }

  Future<void> deletePenanganan(String idPenanganan) async {
    final db = await database;
    await db.delete(
      tablePenanganan,
      where: 'id_penanganan = ?',
      whereArgs: [idPenanganan],
    );
  }

  // -------------------- LOG SCAN --------------------

  Future<List<LogScanModel>> getAllLogScan() async {
    final db = await database;
    final rows = await db.query(tableLogScan, orderBy: 'waktu DESC');
    return rows.map(_logScanFromMap).toList();
  }

  Future<void> insertLogScan(LogScanModel item) async {
    final db = await database;
    await db.insert(
      tableLogScan,
      _logScanToMap(item),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateLogScan(LogScanModel item) async {
    final db = await database;
    await db.update(
      tableLogScan,
      _logScanToMap(item),
      where: 'id_scan = ?',
      whereArgs: [item.idScan],
    );
  }

  Future<void> deleteLogScan(String idScan) async {
    final db = await database;
    await db.delete(
      tableLogScan,
      where: 'id_scan = ?',
      whereArgs: [idScan],
    );
  }

  Future<void> markAllLogsSynced() async {
    final db = await database;
    await db.update(
      tableLogScan,
      {'sudah_disinkronkan': 1},
      where: 'sudah_disinkronkan = 0',
    );
  }

  // -------------------- MAPPER --------------------

  Map<String, Object?> _adminToMap(AdminModel a) => {
        'id_admin': a.idAdmin,
        'email': a.email,
        'nama_lengkap': a.namaLengkap,
        'dibuat_pada': a.dibuatPada.millisecondsSinceEpoch,
      };

  Map<String, Object?> _penyakitToMap(PenyakitModel p) => {
        'id_penyakit': p.idPenyakit,
        'kode_kelas': p.kodeKelas,
        'nama_lokal': p.namaLokal,
        'nama_inggris': p.namaInggris,
        'patogen': p.patogen,
        'deskripsi': p.deskripsi,
        'gejala': p.gejala,
        'asset_image': p.assetImage,
        'id_admin': p.idAdmin,
        'diperbarui_pada': p.diperbaruiPada.millisecondsSinceEpoch,
      };

  PenyakitModel _penyakitFromMap(Map<String, Object?> m) => PenyakitModel(
        idPenyakit: m['id_penyakit'] as String,
        kodeKelas: m['kode_kelas'] as int,
        namaLokal: m['nama_lokal'] as String,
        namaInggris: m['nama_inggris'] as String,
        patogen: m['patogen'] as String,
        deskripsi: m['deskripsi'] as String,
        gejala: m['gejala'] as String,
        assetImage: (m['asset_image'] as String?) ?? '',
        idAdmin: m['id_admin'] as String,
        diperbaruiPada:
            DateTime.fromMillisecondsSinceEpoch(m['diperbarui_pada'] as int),
      );

  Map<String, Object?> _penangananToMap(PenangananModel p) => {
        'id_penanganan': p.idPenanganan,
        'id_penyakit': p.idPenyakit,
        'jenis': p.jenis.name,
        'urutan': p.urutan,
        'uraian': p.uraian,
        'sumber_validasi': p.sumberValidasi,
        'diperbarui_pada': p.diperbaruiPada.millisecondsSinceEpoch,
      };

  PenangananModel _penangananFromMap(Map<String, Object?> m) => PenangananModel(
        idPenanganan: m['id_penanganan'] as String,
        idPenyakit: m['id_penyakit'] as String,
        jenis: JenisPenanganan.values.firstWhere(
          (e) => e.name == m['jenis'],
          orElse: () => JenisPenanganan.budidaya,
        ),
        urutan: m['urutan'] as int,
        uraian: m['uraian'] as String,
        sumberValidasi: m['sumber_validasi'] as String,
        diperbaruiPada:
            DateTime.fromMillisecondsSinceEpoch(m['diperbarui_pada'] as int),
      );

  Map<String, Object?> _logScanToMap(LogScanModel l) => {
        'id_scan': l.idScan,
        'waktu': l.waktu.millisecondsSinceEpoch,
        'id_penyakit': l.idPenyakit,
        'kode_kelas_prediksi': l.kodeKelasPrediksi,
        'confidence': l.confidence,
        'status': l.status.dbValue,
        'versi_model': l.versiModel,
        'waktu_proses_ms': l.waktuProsesMs,
        'id_perangkat': l.idPerangkat,
        'url_foto': l.urlFoto,
        'sudah_disinkronkan': l.sudahDisinkronkan ? 1 : 0,
        'disetujui_kirim_foto': l.disetujuiKirimFoto ? 1 : 0,
        'asset_preview': l.assetPreview,
        'probabilitas_json': jsonEncode(
          l.probabilitas
              .map((e) => {
                    'kode': e.kodeKelas,
                    'nama': e.namaKelas,
                    'prob': e.probability,
                  })
              .toList(),
        ),
      };

  LogScanModel _logScanFromMap(Map<String, Object?> m) {
    final rawJson = (m['probabilitas_json'] as String?) ?? '[]';
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    final probs = decoded.map((item) {
      final map = item as Map<String, dynamic>;
      return ClassProbability(
        kodeKelas: map['kode'] as int,
        namaKelas: map['nama'] as String,
        probability: (map['prob'] as num).toDouble(),
      );
    }).toList();

    final statusStr = m['status'] as String;
    final status = statusStr == 'yakin'
        ? StatusDiagnosis.yakin
        : statusStr == 'ragu'
            ? StatusDiagnosis.ragu
            : StatusDiagnosis.tidakDikenali;

    return LogScanModel(
      idScan: m['id_scan'] as String,
      waktu: DateTime.fromMillisecondsSinceEpoch(m['waktu'] as int),
      idPenyakit: m['id_penyakit'] as String?,
      kodeKelasPrediksi: m['kode_kelas_prediksi'] as int,
      confidence: (m['confidence'] as num).toDouble(),
      status: status,
      versiModel: m['versi_model'] as String,
      waktuProsesMs: m['waktu_proses_ms'] as int,
      idPerangkat: m['id_perangkat'] as String,
      urlFoto: m['url_foto'] as String?,
      sudahDisinkronkan: (m['sudah_disinkronkan'] as int) == 1,
      disetujuiKirimFoto: (m['disetujui_kirim_foto'] as int) == 1,
      assetPreview: m['asset_preview'] as String?,
      probabilitas: probs,
    );
  }
}
