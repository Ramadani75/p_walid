import 'package:material_ui/material_ui.dart';
import '../database/database_helper.dart';
import '../firebase/auth_service.dart';
import '../firebase/firestore_service.dart';
import '../models/app_models.dart';
import '../services/image_classifier_service.dart';

/// State utama aplikasi.
/// - Autentikasi: [AuthService] (Firebase Auth + Firestore di Android, atau
///   [LocalDemoAuthService] sebagai fallback lokal/uji).
/// - Penyimpanan lokal offline: SQLite (`padiscan.db`) via [DatabaseHelper]
///   saat berjalan di Android/iOS, dengan fallback in-memory di Web/Desktop/Test.
class AppStore extends ChangeNotifier {
  static const String modelVersion = 'model_padi_v1.tflite (v1.0)';
  static const String deviceId = 'DEV-9F4A2C';

  final AuthService _authService;
  final DatabaseHelper? dbHelper;
  final FirestoreService? firestoreService;
  bool _isSqliteActive = false;

  // Simulasi konektivitas & sesi pengguna (Petani / Admin)
  bool _isOnline = false;
  bool _isAuthLoading = false;
  UserSession? _currentUser;
  int _selectedNavIndex = 0;

  // Data master & log
  final List<PenyakitModel> _penyakitList = [];
  final List<PenangananModel> _penangananList = [];
  final List<LogScanModel> _logScanList = [];
  final List<ScanScenario> _scanScenarios = [];

  int _seqPenyakit = 10;
  int _seqPenanganan = 100;
  int _seqScan = 200;

  AppStore({AuthService? authService, this.dbHelper, this.firestoreService})
      : _authService = authService ?? LocalDemoAuthService() {
    _seedData();
  }

  // Getters
  bool get isOnline => _isOnline;
  bool get isAuthLoading => _isAuthLoading;
  bool get isFirebaseAuthActive => _authService.isFirebaseBacked;
  bool get isSqliteActive => _isSqliteActive;
  bool get isFirestoreActive => firestoreService != null;
  UserSession? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdminLoggedIn => _currentUser?.isAdmin ?? false;
  bool get isPetaniLoggedIn => _currentUser?.isPetani ?? false;
  AdminModel? get currentAdmin => isAdminLoggedIn
      ? AdminModel(
          idAdmin: _currentUser!.id,
          email: _currentUser!.email,
          namaLengkap: _currentUser!.namaLengkap,
          dibuatPada: DateTime(2026, 8, 12),
        )
      : null;
  int get selectedNavIndex => _selectedNavIndex;

  List<PenyakitModel> get penyakitList => List.unmodifiable(
        [..._penyakitList]..sort((a, b) => a.kodeKelas.compareTo(b.kodeKelas)),
      );

  List<PenangananModel> get penangananList => List.unmodifiable(_penangananList);

  List<LogScanModel> get logScanList => List.unmodifiable(
        [..._logScanList]..sort((a, b) => b.waktu.compareTo(a.waktu)),
      );

  List<ScanScenario> get scanScenarios => List.unmodifiable(_scanScenarios);

  int get pendingSyncCount =>
      _logScanList.where((log) => !log.sudahDisinkronkan).length;

  int get scanHariIni {
    final now = DateTime.now();
    return _logScanList
        .where((l) =>
            l.waktu.year == now.year &&
            l.waktu.month == now.month &&
            l.waktu.day == now.day)
        .length;
  }

  List<LogScanModel> get logTujuhHari {
    final batas = DateTime.now().subtract(const Duration(days: 7));
    return _logScanList.where((l) => l.waktu.isAfter(batas)).toList();
  }

  /// Indikator Monitoring 11.3 #1: Proporsi ragu & tidak dikenali (7 hari)
  double get proporsiRaguAtauGagal {
    final recent = logTujuhHari;
    if (recent.isEmpty) return 0;
    final count = recent
        .where((l) =>
            l.status == StatusDiagnosis.ragu ||
            l.status == StatusDiagnosis.tidakDikenali)
        .length;
    return count / recent.length;
  }

  /// Indikator Monitoring 11.3 #2: Proporsi kelas Bukan Daun
  double get proporsiBukanDaun {
    if (_logScanList.isEmpty) return 0;
    final count =
        _logScanList.where((l) => l.kodeKelasPrediksi == 5).length;
    return count / _logScanList.length;
  }

  /// Indikator Monitoring 11.3 #3: Rata-rata waktu klasifikasi (ms)
  int get rataRataWaktuProsesMs {
    if (_logScanList.isEmpty) return 0;
    final total =
        _logScanList.fold<int>(0, (sum, item) => sum + item.waktuProsesMs);
    return (total / _logScanList.length).round();
  }

  List<LogScanModel> get lowConfidenceLogs => _logScanList
      .where((l) => l.status != StatusDiagnosis.yakin)
      .toList()
    ..sort((a, b) => b.waktu.compareTo(a.waktu));

  Map<int, int> get distribusiKelas {
    final map = <int, int>{0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    for (final log in _logScanList) {
      map[log.kodeKelasPrediksi] = (map[log.kodeKelasPrediksi] ?? 0) + 1;
    }
    return map;
  }

  PenyakitModel? getPenyakitById(String? id) {
    if (id == null) return null;
    for (final p in _penyakitList) {
      if (p.idPenyakit == id) return p;
    }
    return null;
  }

  PenyakitModel? getPenyakitByKodeKelas(int kodeKelas) {
    for (final p in _penyakitList) {
      if (p.kodeKelas == kodeKelas) return p;
    }
    return null;
  }

  /// Ambil anjuran penanganan terurut sesuai prinsip PHT (Budidaya -> Hayati -> Kimiawi)
  List<PenangananModel> getPenangananUntukPenyakit(String idPenyakit) {
    final list = _penangananList
        .where((item) => item.idPenyakit == idPenyakit)
        .toList();
    list.sort((a, b) {
      final jenisCmp =
          a.jenis.urutanPrioritas.compareTo(b.jenis.urutanPrioritas);
      if (jenisCmp != 0) return jenisCmp;
      return a.urutan.compareTo(b.urutan);
    });
    return list;
  }

  // Navigasi
  void setNavIndex(int index) {
    if (_selectedNavIndex == index) return;
    _selectedNavIndex = index;
    notifyListeners();
  }

  // Simulasi Online/Offline & Sinkronisasi (FR-08)
  void toggleOnline() {
    _isOnline = !_isOnline;
    notifyListeners();
  }

  /// Menginisialisasi SQLite (`padiscan.db`), mengisi data awal Blueprint bila
  /// kosong, lalu memuat data tersimpan ke state aplikasi.
  Future<void> initDatabase() async {
    final db = dbHelper;
    if (db == null) return;
    try {
      await db.seedIfEmpty(
        admin: AdminModel(
          idAdmin: 'ADM-001',
          email: 'admin@padi.id',
          namaLengkap: 'Dr. Ir. Hendra Pratama',
          dibuatPada: DateTime(2026, 8, 12),
        ),
        penyakitList: _penyakitList,
        penangananList: _penangananList,
        logScanList: _logScanList,
      );

      final dbPenyakit = await db.getAllPenyakit();
      final dbPenanganan = await db.getAllPenanganan();
      final dbLogs = await db.getAllLogScan();

      _penyakitList
        ..clear()
        ..addAll(dbPenyakit);
      _penangananList
        ..clear()
        ..addAll(dbPenanganan);
      _logScanList
        ..clear()
        ..addAll(dbLogs);

      _syncSequences();
      _isSqliteActive = true;
      notifyListeners();
    } catch (e) {
      debugPrint('SQLite gagal diinisialisasi, memakai memori sementara: $e');
    }
  }

  void _syncSequences() {
    for (final p in _penyakitList) {
      final n = int.tryParse(p.idPenyakit.replaceAll(RegExp(r'\D'), '')) ?? 0;
      if (n > _seqPenyakit) _seqPenyakit = n;
    }
    for (final p in _penangananList) {
      final n = int.tryParse(p.idPenanganan.replaceAll(RegExp(r'\D'), '')) ?? 0;
      if (n > _seqPenanganan) _seqPenanganan = n;
    }
    for (final l in _logScanList) {
      final n = int.tryParse(l.idScan.replaceAll(RegExp(r'\D'), '')) ?? 0;
      if (n > _seqScan) _seqScan = n;
    }
  }

  int sinkronkanAntrean() {
    final pending = _logScanList.where((l) => !l.sudahDisinkronkan).toList();
    final synced = pending.length;
    for (int i = 0; i < _logScanList.length; i++) {
      if (!_logScanList[i].sudahDisinkronkan) {
        _logScanList[i] = _logScanList[i].copyWith(sudahDisinkronkan: true);
      }
    }
    if (synced > 0) {
      if (_isSqliteActive) {
        dbHelper?.markAllLogsSynced();
      }
      final fs = firestoreService;
      if (fs != null) {
        fs.pushLogsBatch(pending).catchError((Object e) {
          debugPrint('Sinkronisasi log Firestore gagal: $e');
          return 0;
        });
      }
    }
    notifyListeners();
    return synced;
  }

  /// Sinkronisasi dua arah dengan Cloud Firestore (FR-08):
  /// mengirim antrean `log_scan` dan menarik pembaruan `penyakit`/`penanganan` ke SQLite.
  Future<({int uploadedLogs, int pulledPenyakit})> syncWithCloud() async {
    final uploaded = sinkronkanAntrean();
    int pulled = 0;
    final fs = firestoreService;
    if (fs != null) {
      try {
        final remotePenyakit = await fs.fetchAllPenyakit();
        final remotePenanganan = await fs.fetchAllPenanganan();
        if (remotePenyakit.isNotEmpty) {
          _penyakitList
            ..clear()
            ..addAll(remotePenyakit);
          pulled = remotePenyakit.length;
          if (_isSqliteActive) {
            for (final item in remotePenyakit) {
              await dbHelper?.insertPenyakit(item);
            }
          }
        }
        if (remotePenanganan.isNotEmpty) {
          _penangananList
            ..clear()
            ..addAll(remotePenanganan);
          if (_isSqliteActive) {
            for (final item in remotePenanganan) {
              await dbHelper?.insertPenanganan(item);
            }
          }
        }
        _syncSequences();
        notifyListeners();
      } catch (e) {
        debugPrint('Gagal menarik data Firestore: $e');
      }
    }
    return (uploadedLogs: uploaded, pulledPenyakit: pulled);
  }

  /// Mencatat hasil analisis dari foto asli kamera / galeri (FR-01, FR-02, FR-12).
  LogScanModel catatHasilAnalisisNyata(AnalysisResult result) {
    _seqScan++;
    final status = evaluasiAmbang(result.predictedClass, result.confidence);
    final penyakit = result.predictedClass == 5
        ? null
        : getPenyakitByKodeKelas(result.predictedClass);

    final log = LogScanModel(
      idScan: 'SCN-${_seqScan.toString().padLeft(4, '0')}',
      waktu: DateTime.now(),
      idPenyakit: penyakit?.idPenyakit,
      kodeKelasPrediksi: result.predictedClass,
      confidence: result.confidence,
      status: status,
      versiModel: modelVersion,
      waktuProsesMs: result.elapsedMs,
      idPerangkat: deviceId,
      sudahDisinkronkan: _isOnline,
      disetujuiKirimFoto: false,
      probabilitas: result.distribution,
    );

    _logScanList.insert(0, log);
    if (_isSqliteActive) {
      dbHelper?.insertLogScan(log);
    }
    if (_isOnline && firestoreService != null) {
      firestoreService!.pushLogScan(log).catchError((Object e) {
        debugPrint('Gagal kirim log ke Firestore: $e');
      });
    }
    notifyListeners();
    return log;
  }

  // Pencatatan hasil diagnosis baru (FR-03, FR-05, FR-07, FR-12)
  LogScanModel catatHasilScan(ScanScenario scenario) {
    _seqScan++;
    final status = evaluasiAmbang(scenario.predictedClass, scenario.confidence);
    final penyakit = scenario.predictedClass == 5
        ? null
        : getPenyakitByKodeKelas(scenario.predictedClass);

    final log = LogScanModel(
      idScan: 'SCN-${_seqScan.toString().padLeft(4, '0')}',
      waktu: DateTime.now(),
      idPenyakit: penyakit?.idPenyakit,
      kodeKelasPrediksi: scenario.predictedClass,
      confidence: scenario.confidence,
      status: status,
      versiModel: modelVersion,
      waktuProsesMs: scenario.estimatedMs,
      idPerangkat: deviceId,
      sudahDisinkronkan: _isOnline,
      disetujuiKirimFoto: false,
      assetPreview: scenario.assetImage,
      probabilitas: [...scenario.distribution]
        ..sort((a, b) => b.probability.compareTo(a.probability)),
    );

    _logScanList.insert(0, log);
    if (_isSqliteActive) {
      dbHelper?.insertLogScan(log);
    }
    notifyListeners();
    return log;
  }

  void setPersetujuanKirimFoto(String idScan, bool disetujui) {
    final idx = _logScanList.indexWhere((e) => e.idScan == idScan);
    if (idx == -1) return;
    final updated = _logScanList[idx].copyWith(
      disetujuiKirimFoto: disetujui,
      urlFoto: disetujui ? 'storage://low_conf/$idScan.jpg' : null,
    );
    _logScanList[idx] = updated;
    if (_isSqliteActive) {
      dbHelper?.updateLogScan(updated);
    }
    notifyListeners();
  }

  void hapusLogScan(String idScan) {
    _logScanList.removeWhere((e) => e.idScan == idScan);
    if (_isSqliteActive) {
      dbHelper?.deleteLogScan(idScan);
    }
    notifyListeners();
  }

  // Pulihkan sesi aktif Firebase (jika sudah pernah login sebelumnya)
  Future<void> restoreSession() async {
    if (!_authService.isFirebaseBacked) return;
    _isAuthLoading = true;
    notifyListeners();
    try {
      final restored = await _authService.restoreSession();
      if (restored != null) {
        _currentUser = restored;
        _selectedNavIndex = 0;
      }
    } finally {
      _isAuthLoading = false;
      notifyListeners();
    }
  }

  // Login terpadu: otomatis mendeteksi peran Admin vs Petani
  Future<String?> login(String email, String password) async {
    _isAuthLoading = true;
    notifyListeners();
    try {
      final result = await _authService.login(
        email: email,
        password: password,
      );
      if (result.isSuccess) {
        _currentUser = result.session;
        _selectedNavIndex = 0;
        return null;
      }
      return result.errorMessage;
    } finally {
      _isAuthLoading = false;
      notifyListeners();
    }
  }

  // Autentikasi Petani (Firebase Auth / fallback lokal)
  Future<String?> loginPetani(String email, String password) async {
    _isAuthLoading = true;
    notifyListeners();
    try {
      final result = await _authService.loginPetani(
        email: email,
        password: password,
      );
      if (result.isSuccess) {
        _currentUser = result.session;
        _selectedNavIndex = 0;
        return null;
      }
      return result.errorMessage;
    } finally {
      _isAuthLoading = false;
      notifyListeners();
    }
  }

  Future<String?> daftarPetani({
    required String namaLengkap,
    required String email,
    required String password,
  }) async {
    _isAuthLoading = true;
    notifyListeners();
    try {
      final result = await _authService.daftarPetani(
        namaLengkap: namaLengkap,
        email: email,
        password: password,
      );
      if (result.isSuccess) {
        _currentUser = result.session;
        _selectedNavIndex = 0;
        return null;
      }
      return result.errorMessage;
    } finally {
      _isAuthLoading = false;
      notifyListeners();
    }
  }

  // Autentikasi Admin (FR-09 — Firebase Auth + verifikasi koleksi Firestore `admin`)
  Future<String?> loginAdmin(String email, String password) async {
    _isAuthLoading = true;
    notifyListeners();
    try {
      final result = await _authService.loginAdmin(
        email: email,
        password: password,
      );
      if (result.isSuccess) {
        _currentUser = result.session;
        _selectedNavIndex = 0;
        return null;
      }
      return result.errorMessage;
    } finally {
      _isAuthLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _selectedNavIndex = 0;
    notifyListeners();
  }

  void logoutAdmin() {
    logout();
  }

  // CRUD Data Penyakit (FR-10)
  void tambahPenyakit({
    required int kodeKelas,
    required String namaLokal,
    required String namaInggris,
    required String patogen,
    required String deskripsi,
    required String gejala,
    String assetImage = 'assets/images/leaf_sehat.jpg',
  }) {
    _seqPenyakit++;
    final item = PenyakitModel(
      idPenyakit: 'PNY-${_seqPenyakit.toString().padLeft(3, '0')}',
      kodeKelas: kodeKelas,
      namaLokal: namaLokal.trim(),
      namaInggris: namaInggris.trim(),
      patogen: patogen.trim(),
      deskripsi: deskripsi.trim(),
      gejala: gejala.trim(),
      assetImage: assetImage,
      idAdmin: currentAdmin?.idAdmin ?? 'ADM-001',
      diperbaruiPada: DateTime.now(),
    );
    _penyakitList.add(item);
    if (_isSqliteActive) {
      dbHelper?.insertPenyakit(item);
    }
    firestoreService?.upsertPenyakit(item).catchError((Object e) {
      debugPrint('Gagal simpan penyakit ke Firestore: $e');
    });
    notifyListeners();
  }

  void ubahPenyakit(PenyakitModel updated) {
    final idx =
        _penyakitList.indexWhere((e) => e.idPenyakit == updated.idPenyakit);
    if (idx == -1) return;
    final item = updated.copyWith(
      idAdmin: currentAdmin?.idAdmin ?? updated.idAdmin,
      diperbaruiPada: DateTime.now(),
    );
    _penyakitList[idx] = item;
    if (_isSqliteActive) {
      dbHelper?.updatePenyakit(item);
    }
    firestoreService?.upsertPenyakit(item).catchError((Object e) {
      debugPrint('Gagal ubah penyakit di Firestore: $e');
    });
    notifyListeners();
  }

  void hapusPenyakit(String idPenyakit) {
    _penyakitList.removeWhere((e) => e.idPenyakit == idPenyakit);
    _penangananList.removeWhere((e) => e.idPenyakit == idPenyakit);
    if (_isSqliteActive) {
      dbHelper?.deletePenyakit(idPenyakit);
    }
    firestoreService?.deletePenyakit(idPenyakit).catchError((Object e) {
      debugPrint('Gagal hapus penyakit di Firestore: $e');
    });
    notifyListeners();
  }

  // CRUD Data Penanganan (FR-11)
  void tambahPenanganan({
    required String idPenyakit,
    required JenisPenanganan jenis,
    required int urutan,
    required String uraian,
    required String sumberValidasi,
  }) {
    _seqPenanganan++;
    final item = PenangananModel(
      idPenanganan: 'PNG-${_seqPenanganan.toString().padLeft(3, '0')}',
      idPenyakit: idPenyakit,
      jenis: jenis,
      urutan: urutan,
      uraian: uraian.trim(),
      sumberValidasi: sumberValidasi.trim(),
      diperbaruiPada: DateTime.now(),
    );
    _penangananList.add(item);
    if (_isSqliteActive) {
      dbHelper?.insertPenanganan(item);
    }
    firestoreService?.upsertPenanganan(item).catchError((Object e) {
      debugPrint('Gagal simpan penanganan ke Firestore: $e');
    });
    notifyListeners();
  }

  void ubahPenanganan(PenangananModel updated) {
    final idx =
        _penangananList.indexWhere((e) => e.idPenanganan == updated.idPenanganan);
    if (idx == -1) return;
    final item = updated.copyWith(diperbaruiPada: DateTime.now());
    _penangananList[idx] = item;
    if (_isSqliteActive) {
      dbHelper?.updatePenanganan(item);
    }
    firestoreService?.upsertPenanganan(item).catchError((Object e) {
      debugPrint('Gagal ubah penanganan di Firestore: $e');
    });
    notifyListeners();
  }

  void hapusPenanganan(String idPenanganan) {
    _penangananList.removeWhere((e) => e.idPenanganan == idPenanganan);
    if (_isSqliteActive) {
      dbHelper?.deletePenanganan(idPenanganan);
    }
    firestoreService?.deletePenanganan(idPenanganan).catchError((Object e) {
      debugPrint('Gagal hapus penanganan di Firestore: $e');
    });
    notifyListeners();
  }

  void _seedData() {
    final now = DateTime.now();

    // 5 kelas tanaman (Tabel 9.1 Blueprint)
    _penyakitList.addAll([
      PenyakitModel(
        idPenyakit: 'PNY-000',
        kodeKelas: 0,
        namaLokal: 'Hawar Daun Bakteri',
        namaInggris: 'Bacterial Blight',
        patogen: 'Xanthomonas oryzae pv. oryzae',
        deskripsi:
            'Penyakit bakteri penting pada padi yang menyerang tepi hingga ujung daun. Umumnya cepat menyebar saat kelembapan tinggi, hujan lebat, atau pemupukan nitrogen berlebih.',
        gejala:
            'Muncul garis basah berwarna kuning kehijauan di tepi daun yang melebar dan bergelombang. Bagian terserang berubah menjadi kuning kecoklatan lalu mengering keputihan.',
        assetImage: '',
        idAdmin: 'ADM-001',
        diperbaruiPada: DateTime(2026, 12, 10),
      ),
      PenyakitModel(
        idPenyakit: 'PNY-001',
        kodeKelas: 1,
        namaLokal: 'Blas',
        namaInggris: 'Rice Blast',
        patogen: 'Pyricularia oryzae',
        deskripsi:
            'Penyakit jamur yang dapat menyerang seluruh fase pertumbuhan padi, terutama pada daerah berembun pagi tebal dan jarak tanam terlalu rapat.',
        gejala:
            'Bercak khas berbentuk belah ketupat (spindle) dengan bagian tengah abu-abu keputihan dan tepi coklat tua. Pada serangan berat bercak menyatu sehingga daun mengering.',
        assetImage: 'assets/images/leaf_blas.jpg',
        idAdmin: 'ADM-001',
        diperbaruiPada: DateTime(2026, 12, 14),
      ),
      PenyakitModel(
        idPenyakit: 'PNY-002',
        kodeKelas: 2,
        namaLokal: 'Bercak Coklat',
        namaInggris: 'Brown Spot',
        patogen: 'Bipolaris oryzae',
        deskripsi:
            'Penyakit jamur yang sering muncul pada lahan dengan kesuburan tanah rendah, kekurangan kalium atau unsur mikro, serta pengelolaan air yang kurang optimal.',
        gejala:
            'Terdapat banyak bercak oval berwarna coklat tua menyerupai biji wijen yang tersebar pada helaian daun, sering dikelilingi lingkaran halo kekuningan.',
        assetImage: '',
        idAdmin: 'ADM-001',
        diperbaruiPada: DateTime(2026, 12, 8),
      ),
      PenyakitModel(
        idPenyakit: 'PNY-003',
        kodeKelas: 3,
        namaLokal: 'Tungro',
        namaInggris: 'Rice Tungro Virus',
        patogen: 'Virus tungro (vektor wereng hijau)',
        deskripsi:
            'Penyakit virus kompleks yang ditularkan oleh wereng hijau (Nephotettix virescens). Gejala sering disalahartikan sebagai kekurangan unsur hara nitrogen.',
        gejala:
            'Perubahan warna daun menjadi kuning hingga jingga mulai dari ujung daun ke bawah. Pertumbuhan tanaman kerdil dan jumlah anakan berkurang drastis.',
        assetImage: '',
        idAdmin: 'ADM-001',
        diperbaruiPada: DateTime(2026, 12, 15),
      ),
      PenyakitModel(
        idPenyakit: 'PNY-004',
        kodeKelas: 4,
        namaLokal: 'Daun Sehat',
        namaInggris: 'Healthy Leaf',
        patogen: 'Tidak ada patogen terdeteksi',
        deskripsi:
            'Kondisi helaian daun padi tampak normal, seragam, dan belum menunjukkan gejala visual penyakit jamur, bakteri, maupun virus.',
        gejala:
            'Warna daun hijau segar merata, tidak ditemukan bercak belah ketupat, garis tepi mengering, bintik coklat, maupun penguningan jingga dari ujung.',
        assetImage: 'assets/images/leaf_sehat.jpg',
        idAdmin: 'ADM-001',
        diperbaruiPada: DateTime(2026, 12, 12),
      ),
    ]);

    // Anjuran penanganan berurutan PHT (tanpa dosis pestisida!)
    _penangananList.addAll([
      // Hawar Daun Bakteri
      PenangananModel(
        idPenanganan: 'PNG-001',
        idPenyakit: 'PNY-000',
        jenis: JenisPenanganan.budidaya,
        urutan: 1,
        uraian:
            'Gunakan varietas tahan seperti Inpari 32 atau Ciherang, atur jarak tanam sistem legowo untuk mengurangi kelembapan, dan hindari pemupukan nitrogen berlebih.',
        sumberValidasi: 'BBPadi Sukamandi',
        diperbaruiPada: DateTime(2026, 12, 10),
      ),
      PenangananModel(
        idPenanganan: 'PNG-002',
        idPenyakit: 'PNY-000',
        jenis: JenisPenanganan.budidaya,
        urutan: 2,
        uraian:
            'Lakukan sanitasi gulma inang di pematang serta atur pengairan berselang (intermittent) agar genangan tidak terus-menerus memicu penyebaran bakteri.',
        sumberValidasi: 'BPTP Jawa Barat',
        diperbaruiPada: DateTime(2026, 12, 10),
      ),
      PenangananModel(
        idPenanganan: 'PNG-003',
        idPenyakit: 'PNY-000',
        jenis: JenisPenanganan.hayati,
        urutan: 1,
        uraian:
            'Manfaatkan agensia hayati seperti Pseudomonas fluorescens atau Bacillus subtilis yang membantu menekan kolonisasi bakteri patogen pada permukaan daun.',
        sumberValidasi: 'Dr. Ir. Hendra Pratama',
        diperbaruiPada: DateTime(2026, 12, 10),
      ),
      PenangananModel(
        idPenanganan: 'PNG-004',
        idPenyakit: 'PNY-000',
        jenis: JenisPenanganan.kimiawi,
        urutan: 1,
        uraian:
            'Jika serangan meluas melewati ambang kendali, pertimbangkan bakterisida berbahan aktif tembaga hidroksida atau streptomisin sulfat. Dosis wajib mengikuti label produk atau arahan penyuluh.',
        sumberValidasi: 'Ditlin TP Kementan',
        diperbaruiPada: DateTime(2026, 12, 10),
      ),

      // Blas
      PenangananModel(
        idPenanganan: 'PNG-005',
        idPenyakit: 'PNY-001',
        jenis: JenisPenanganan.budidaya,
        urutan: 1,
        uraian:
            'Terapkan pemupukan berimbang (kurangi urea berlebih dan cukupi kalium/silika), jaga sirkulasi udara antar rumpun, dan hindari menanam benih dari lahan yang terserang blas.',
        sumberValidasi: 'BBPadi Sukamandi',
        diperbaruiPada: DateTime(2026, 12, 14),
      ),
      PenangananModel(
        idPenanganan: 'PNG-006',
        idPenyakit: 'PNY-001',
        jenis: JenisPenanganan.hayati,
        urutan: 1,
        uraian:
            'Gunakan perlakuan benih atau aplikasi agens hayati berbasis Trichoderma harzianum dan ekstrak daun sirih/serai wangi untuk menekan spora jamur.',
        sumberValidasi: 'Dr. Ir. Hendra Pratama',
        diperbaruiPada: DateTime(2026, 12, 14),
      ),
      PenangananModel(
        idPenanganan: 'PNG-007',
        idPenyakit: 'PNY-001',
        jenis: JenisPenanganan.kimiawi,
        urutan: 1,
        uraian:
            'Pilihan bahan aktif fungisida sesuai rekomendasi PHT antara lain trisiklazol, azoksistrobin, atau difenokonazol. Rujuk label produk resmi atau penyuluh setempat untuk takaran pemakaian.',
        sumberValidasi: 'Ditlin TP Kementan',
        diperbaruiPada: DateTime(2026, 12, 14),
      ),

      // Bercak Coklat
      PenangananModel(
        idPenanganan: 'PNG-008',
        idPenyakit: 'PNY-002',
        jenis: JenisPenanganan.budidaya,
        urutan: 1,
        uraian:
            'Perbaiki kesuburan tanah dengan bahan organik matang, penuhi kebutuhan kalium (K), serta hindari kekeringan berkepanjangan pada fase vegetatif hingga generatif.',
        sumberValidasi: 'BBPadi Sukamandi',
        diperbaruiPada: DateTime(2026, 12, 8),
      ),
      PenangananModel(
        idPenanganan: 'PNG-009',
        idPenyakit: 'PNY-002',
        jenis: JenisPenanganan.hayati,
        urutan: 1,
        uraian:
            'Aplikasikan kompos yang diperkaya Trichoderma spp. pada lahan dan perendaman benih dengan agen hayati guna memperkuat ketahanan akar dan daun.',
        sumberValidasi: 'BPTP Jawa Tengah',
        diperbaruiPada: DateTime(2026, 12, 8),
      ),
      PenangananModel(
        idPenanganan: 'PNG-010',
        idPenyakit: 'PNY-002',
        jenis: JenisPenanganan.kimiawi,
        urutan: 1,
        uraian:
            'Pada gejala berat, konsultasikan penggunaan fungisida berbahan aktif mankozeb, propineb, atau heksakonazol dengan penyuluh. Ikuti petunjuk dosis pada kemasan resmi.',
        sumberValidasi: 'Ditlin TP Kementan',
        diperbaruiPada: DateTime(2026, 12, 8),
      ),

      // Tungro
      PenangananModel(
        idPenanganan: 'PNG-011',
        idPenyakit: 'PNY-003',
        jenis: JenisPenanganan.budidaya,
        urutan: 1,
        uraian:
            'Lakukan tanam serempak dalam satu hamparan, cabut dan benamkan rumpun bergejala berat sedini mungkin (eradikasi selektif), serta pilih varietas tahan vektor wereng hijau.',
        sumberValidasi: 'BBPadi Sukamandi',
        diperbaruiPada: DateTime(2026, 12, 15),
      ),
      PenangananModel(
        idPenanganan: 'PNG-012',
        idPenyakit: 'PNY-003',
        jenis: JenisPenanganan.hayati,
        urutan: 1,
        uraian:
            'Lestarikan musuh alami wereng hijau seperti laba-laba pemburu, kepik mirid, dan parasitoid telur dengan mengurangi penyemprotan insektisida spektrum luas.',
        sumberValidasi: 'Dr. Ir. Hendra Pratama',
        diperbaruiPada: DateTime(2026, 12, 15),
      ),
      PenangananModel(
        idPenanganan: 'PNG-013',
        idPenyakit: 'PNY-003',
        jenis: JenisPenanganan.kimiawi,
        urutan: 1,
        uraian:
            'Virus tidak dapat disembuhkan bahan kimia; pengendalian ditujukan pada vektor wereng hijau menggunakan bahan aktif seperti imidakloprid atau buprofezin hanya sesuai rekomendasi penyuluh dan label produk.',
        sumberValidasi: 'Ditlin TP Kementan',
        diperbaruiPada: DateTime(2026, 12, 15),
      ),

      // Daun Sehat
      PenangananModel(
        idPenanganan: 'PNG-014',
        idPenyakit: 'PNY-004',
        jenis: JenisPenanganan.budidaya,
        urutan: 1,
        uraian:
            'Pertahankan jadwal pengamatan mingguan di petak sawah, jaga kebersihan pematang dari gulma, dan lakukan pemupukan berimbang sesuai fase pertumbuhan tanaman.',
        sumberValidasi: 'BBPadi Sukamandi',
        diperbaruiPada: DateTime(2026, 12, 12),
      ),
      PenangananModel(
        idPenanganan: 'PNG-015',
        idPenyakit: 'PNY-004',
        jenis: JenisPenanganan.hayati,
        urutan: 1,
        uraian:
            'Pertahankan keanekaragaman musuh alami di ekosistem sawah dan gunakan bahan organik matang secara berkala untuk menjaga ketahanan alami tanaman.',
        sumberValidasi: 'Dr. Ir. Hendra Pratama',
        diperbaruiPada: DateTime(2026, 12, 12),
      ),
    ]);

    // Skenario uji interaktif kamera/galeri (Tabel 10.1 Blueprint)
    _scanScenarios.addAll([
      const ScanScenario(
        id: 'SC-BLAS',
        judul: 'Daun Blas (Jelas)',
        subjudul: 'Uji #1 • Bercak belah ketupat',
        assetImage: 'assets/images/leaf_blas.jpg',
        widthPx: 1080,
        heightPx: 1080,
        brightness: 0.78,
        predictedClass: 1,
        confidence: 0.92,
        estimatedMs: 412,
        distribution: [
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.92),
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.04),
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.02),
          ClassProbability(kodeKelas: 3, namaKelas: 'Tungro', probability: 0.01),
          ClassProbability(kodeKelas: 4, namaKelas: 'Daun Sehat', probability: 0.01),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.00),
        ],
      ),
      const ScanScenario(
        id: 'SC-HAWAR',
        judul: 'Hawar Daun Bakteri',
        subjudul: 'Tepi daun mengering bergelombang',
        assetImage: '',
        widthPx: 1200,
        heightPx: 1200,
        brightness: 0.74,
        predictedClass: 0,
        confidence: 0.89,
        estimatedMs: 438,
        distribution: [
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.89),
          ClassProbability(kodeKelas: 3, namaKelas: 'Tungro', probability: 0.05),
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.03),
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.02),
          ClassProbability(kodeKelas: 4, namaKelas: 'Daun Sehat', probability: 0.01),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.00),
        ],
      ),
      const ScanScenario(
        id: 'SC-BERCAK',
        judul: 'Bercak Coklat',
        subjudul: 'Bintik oval coklat menyebar',
        assetImage: '',
        widthPx: 1024,
        heightPx: 1024,
        brightness: 0.71,
        predictedClass: 2,
        confidence: 0.86,
        estimatedMs: 396,
        distribution: [
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.86),
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.08),
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.03),
          ClassProbability(kodeKelas: 4, namaKelas: 'Daun Sehat', probability: 0.02),
          ClassProbability(kodeKelas: 3, namaKelas: 'Tungro', probability: 0.01),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.00),
        ],
      ),
      const ScanScenario(
        id: 'SC-TUNGRO',
        judul: 'Tungro',
        subjudul: 'Ujung daun menguning jingga',
        assetImage: '',
        widthPx: 960,
        heightPx: 960,
        brightness: 0.80,
        predictedClass: 3,
        confidence: 0.91,
        estimatedMs: 425,
        distribution: [
          ClassProbability(kodeKelas: 3, namaKelas: 'Tungro', probability: 0.91),
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.04),
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.02),
          ClassProbability(kodeKelas: 4, namaKelas: 'Daun Sehat', probability: 0.02),
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.01),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.00),
        ],
      ),
      const ScanScenario(
        id: 'SC-SEHAT',
        judul: 'Daun Sehat',
        subjudul: 'Hijau segar tanpa gejala',
        assetImage: 'assets/images/leaf_sehat.jpg',
        widthPx: 1080,
        heightPx: 1080,
        brightness: 0.82,
        predictedClass: 4,
        confidence: 0.95,
        estimatedMs: 380,
        distribution: [
          ClassProbability(kodeKelas: 4, namaKelas: 'Daun Sehat', probability: 0.95),
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.02),
          ClassProbability(kodeKelas: 3, namaKelas: 'Tungro', probability: 0.01),
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.01),
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.01),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.00),
        ],
      ),
      const ScanScenario(
        id: 'SC-RAGU',
        judul: 'Foto Buram (Hasil Ragu)',
        subjudul: 'Uji #5 • Confidence 68%',
        assetImage: '',
        widthPx: 640,
        heightPx: 640,
        brightness: 0.56,
        predictedClass: 2,
        confidence: 0.68,
        estimatedMs: 492,
        isEdgeCase: true,
        distribution: [
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.68),
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.21),
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.07),
          ClassProbability(kodeKelas: 3, namaKelas: 'Tungro', probability: 0.02),
          ClassProbability(kodeKelas: 4, namaKelas: 'Daun Sehat', probability: 0.01),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.01),
        ],
      ),
      const ScanScenario(
        id: 'SC-BUKAN-DAUN',
        judul: 'Objek Bukan Daun',
        subjudul: 'Uji #4 • Kelas penolakan',
        assetImage: '',
        widthPx: 800,
        heightPx: 800,
        brightness: 0.64,
        predictedClass: 5,
        confidence: 0.87,
        estimatedMs: 365,
        isEdgeCase: true,
        distribution: [
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.87),
          ClassProbability(kodeKelas: 4, namaKelas: 'Daun Sehat', probability: 0.05),
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.04),
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.02),
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.01),
          ClassProbability(kodeKelas: 3, namaKelas: 'Tungro', probability: 0.01),
        ],
      ),
      const ScanScenario(
        id: 'SC-GELAP',
        judul: 'Foto Terlalu Gelap',
        subjudul: 'Uji #2 • Gagal validasi cahaya',
        assetImage: 'assets/images/leaf_blas.jpg',
        widthPx: 1080,
        heightPx: 1080,
        brightness: 0.14,
        predictedClass: 1,
        confidence: 0.44,
        estimatedMs: 410,
        isEdgeCase: true,
        distribution: [
          ClassProbability(kodeKelas: 1, namaKelas: 'Blas', probability: 0.44),
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.30),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.26),
        ],
      ),
      const ScanScenario(
        id: 'SC-KECIL',
        judul: 'Resolusi < 224 px',
        subjudul: 'Uji #3 • Gagal validasi ukuran',
        assetImage: '',
        widthPx: 160,
        heightPx: 120,
        brightness: 0.70,
        predictedClass: 0,
        confidence: 0.51,
        estimatedMs: 390,
        isEdgeCase: true,
        distribution: [
          ClassProbability(kodeKelas: 0, namaKelas: 'Hawar Daun Bakteri', probability: 0.51),
          ClassProbability(kodeKelas: 2, namaKelas: 'Bercak Coklat', probability: 0.27),
          ClassProbability(kodeKelas: 5, namaKelas: 'Bukan Daun Padi', probability: 0.22),
        ],
      ),
    ]);

    // Riwayat pemindaian awal agar UI & Dashboard langsung hidup
    _logScanList.addAll([
      LogScanModel(
        idScan: 'SCN-0199',
        waktu: now.subtract(const Duration(minutes: 28)),
        idPenyakit: 'PNY-001',
        kodeKelasPrediksi: 1,
        confidence: 0.92,
        status: StatusDiagnosis.yakin,
        versiModel: modelVersion,
        waktuProsesMs: 412,
        idPerangkat: deviceId,
        sudahDisinkronkan: false,
        assetPreview: 'assets/images/leaf_blas.jpg',
        probabilitas: _scanScenarios[0].distribution,
      ),
      LogScanModel(
        idScan: 'SCN-0198',
        waktu: now.subtract(const Duration(hours: 2, minutes: 10)),
        idPenyakit: 'PNY-002',
        kodeKelasPrediksi: 2,
        confidence: 0.68,
        status: StatusDiagnosis.ragu,
        versiModel: modelVersion,
        waktuProsesMs: 492,
        idPerangkat: deviceId,
        sudahDisinkronkan: false,
        disetujuiKirimFoto: true,
        urlFoto: 'storage://low_conf/SCN-0198.jpg',
        assetPreview: null,
        probabilitas: _scanScenarios[5].distribution,
      ),
      LogScanModel(
        idScan: 'SCN-0197',
        waktu: now.subtract(const Duration(hours: 4, minutes: 45)),
        idPenyakit: 'PNY-004',
        kodeKelasPrediksi: 4,
        confidence: 0.95,
        status: StatusDiagnosis.yakin,
        versiModel: modelVersion,
        waktuProsesMs: 380,
        idPerangkat: deviceId,
        sudahDisinkronkan: true,
        assetPreview: 'assets/images/leaf_sehat.jpg',
        probabilitas: _scanScenarios[4].distribution,
      ),
      LogScanModel(
        idScan: 'SCN-0196',
        waktu: now.subtract(const Duration(days: 1, hours: 3)),
        idPenyakit: 'PNY-003',
        kodeKelasPrediksi: 3,
        confidence: 0.91,
        status: StatusDiagnosis.yakin,
        versiModel: modelVersion,
        waktuProsesMs: 425,
        idPerangkat: deviceId,
        sudahDisinkronkan: true,
        assetPreview: null,
        probabilitas: _scanScenarios[3].distribution,
      ),
      LogScanModel(
        idScan: 'SCN-0195',
        waktu: now.subtract(const Duration(days: 1, hours: 6)),
        idPenyakit: 'PNY-000',
        kodeKelasPrediksi: 0,
        confidence: 0.89,
        status: StatusDiagnosis.yakin,
        versiModel: modelVersion,
        waktuProsesMs: 438,
        idPerangkat: deviceId,
        sudahDisinkronkan: true,
        assetPreview: null,
        probabilitas: _scanScenarios[1].distribution,
      ),
      LogScanModel(
        idScan: 'SCN-0194',
        waktu: now.subtract(const Duration(days: 2, hours: 1)),
        idPenyakit: null,
        kodeKelasPrediksi: 5,
        confidence: 0.87,
        status: StatusDiagnosis.tidakDikenali,
        versiModel: modelVersion,
        waktuProsesMs: 365,
        idPerangkat: deviceId,
        sudahDisinkronkan: true,
        probabilitas: _scanScenarios[6].distribution,
      ),
      LogScanModel(
        idScan: 'SCN-0193',
        waktu: now.subtract(const Duration(days: 3, hours: 4)),
        idPenyakit: 'PNY-001',
        kodeKelasPrediksi: 1,
        confidence: 0.84,
        status: StatusDiagnosis.yakin,
        versiModel: modelVersion,
        waktuProsesMs: 455,
        idPerangkat: deviceId,
        sudahDisinkronkan: true,
        assetPreview: 'assets/images/leaf_blas.jpg',
        probabilitas: _scanScenarios[0].distribution,
      ),
    ]);
  }
}
