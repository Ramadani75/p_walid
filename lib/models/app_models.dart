// Model data mengikuti Kamus Data Bab 6.4 & Kelas Keluaran Tabel 9.1 Blueprint.

enum StatusDiagnosis { yakin, ragu, tidakDikenali }

enum JenisPenanganan { budidaya, hayati, kimiawi }

enum UserRole { petani, admin }

class UserSession {
  final String id;
  final String email;
  final String namaLengkap;
  final UserRole role;
  final DateTime loginPada;

  const UserSession({
    required this.id,
    required this.email,
    required this.namaLengkap,
    required this.role,
    required this.loginPada,
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isPetani => role == UserRole.petani;
}

extension StatusDiagnosisExt on StatusDiagnosis {
  String get label {
    switch (this) {
      case StatusDiagnosis.yakin:
        return 'Yakin';
      case StatusDiagnosis.ragu:
        return 'Ragu';
      case StatusDiagnosis.tidakDikenali:
        return 'Tidak Dikenali';
    }
  }

  String get dbValue {
    switch (this) {
      case StatusDiagnosis.yakin:
        return 'yakin';
      case StatusDiagnosis.ragu:
        return 'ragu';
      case StatusDiagnosis.tidakDikenali:
        return 'tidak_dikenali';
    }
  }
}

extension JenisPenangananExt on JenisPenanganan {
  String get label {
    switch (this) {
      case JenisPenanganan.budidaya:
        return 'Budidaya';
      case JenisPenanganan.hayati:
        return 'Hayati';
      case JenisPenanganan.kimiawi:
        return 'Kimiawi';
    }
  }

  String get ringkasanSingkat {
    switch (this) {
      case JenisPenanganan.budidaya:
        return 'Pencegahan & kultur teknis';
      case JenisPenanganan.hayati:
        return 'Agen hayati & alami';
      case JenisPenanganan.kimiawi:
        return 'Bahan aktif (tanpa dosis)';
    }
  }

  int get urutanPrioritas {
    switch (this) {
      case JenisPenanganan.budidaya:
        return 1;
      case JenisPenanganan.hayati:
        return 2;
      case JenisPenanganan.kimiawi:
        return 3;
    }
  }
}

/// Tabel 6.1 Kamus Data Admin
class AdminModel {
  final String idAdmin;
  final String email;
  final String namaLengkap;
  final DateTime dibuatPada;

  const AdminModel({
    required this.idAdmin,
    required this.email,
    required this.namaLengkap,
    required this.dibuatPada,
  });
}

/// Tabel 6.2 Kamus Data Penyakit
class PenyakitModel {
  final String idPenyakit;
  final int kodeKelas; // 0..4 (Tabel 9.1)
  final String namaLokal;
  final String namaInggris;
  final String patogen;
  final String deskripsi;
  final String gejala;
  final String assetImage;
  final String idAdmin;
  final DateTime diperbaruiPada;

  const PenyakitModel({
    required this.idPenyakit,
    required this.kodeKelas,
    required this.namaLokal,
    required this.namaInggris,
    required this.patogen,
    required this.deskripsi,
    required this.gejala,
    required this.assetImage,
    required this.idAdmin,
    required this.diperbaruiPada,
  });

  PenyakitModel copyWith({
    int? kodeKelas,
    String? namaLokal,
    String? namaInggris,
    String? patogen,
    String? deskripsi,
    String? gejala,
    String? assetImage,
    String? idAdmin,
    DateTime? diperbaruiPada,
  }) {
    return PenyakitModel(
      idPenyakit: idPenyakit,
      kodeKelas: kodeKelas ?? this.kodeKelas,
      namaLokal: namaLokal ?? this.namaLokal,
      namaInggris: namaInggris ?? this.namaInggris,
      patogen: patogen ?? this.patogen,
      deskripsi: deskripsi ?? this.deskripsi,
      gejala: gejala ?? this.gejala,
      assetImage: assetImage ?? this.assetImage,
      idAdmin: idAdmin ?? this.idAdmin,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
    );
  }
}

/// Tabel 6.3 Kamus Data Penanganan (prinsip PHT: Budidaya -> Hayati -> Kimiawi)
class PenangananModel {
  final String idPenanganan;
  final String idPenyakit;
  final JenisPenanganan jenis;
  final int urutan;
  final String uraian;
  final String sumberValidasi;
  final DateTime diperbaruiPada;

  const PenangananModel({
    required this.idPenanganan,
    required this.idPenyakit,
    required this.jenis,
    required this.urutan,
    required this.uraian,
    required this.sumberValidasi,
    required this.diperbaruiPada,
  });

  PenangananModel copyWith({
    String? idPenyakit,
    JenisPenanganan? jenis,
    int? urutan,
    String? uraian,
    String? sumberValidasi,
    DateTime? diperbaruiPada,
  }) {
    return PenangananModel(
      idPenanganan: idPenanganan,
      idPenyakit: idPenyakit ?? this.idPenyakit,
      jenis: jenis ?? this.jenis,
      urutan: urutan ?? this.urutan,
      uraian: uraian ?? this.uraian,
      sumberValidasi: sumberValidasi ?? this.sumberValidasi,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
    );
  }
}

/// Skor per kelas dari output Softmax 6 kelas MobileNetV2
class ClassProbability {
  final int kodeKelas;
  final String namaKelas;
  final double probability; // 0.0..1.0

  const ClassProbability({
    required this.kodeKelas,
    required this.namaKelas,
    required this.probability,
  });
}

/// Tabel 6.4 Kamus Data Log Scan (+ flag sinkronisasi lokal & top-3 untuk UI)
class LogScanModel {
  final String idScan;
  final DateTime waktu;
  final String? idPenyakit; // null jika kelas Bukan Daun
  final int kodeKelasPrediksi; // 0..5
  final double confidence; // 0..1
  final StatusDiagnosis status;
  final String versiModel;
  final int waktuProsesMs;
  final String idPerangkat;
  final String? urlFoto;
  final bool sudahDisinkronkan;
  final bool disetujuiKirimFoto;
  final String? assetPreview;
  final List<ClassProbability> probabilitas;

  const LogScanModel({
    required this.idScan,
    required this.waktu,
    required this.idPenyakit,
    required this.kodeKelasPrediksi,
    required this.confidence,
    required this.status,
    required this.versiModel,
    required this.waktuProsesMs,
    required this.idPerangkat,
    this.urlFoto,
    this.sudahDisinkronkan = true,
    this.disetujuiKirimFoto = false,
    this.assetPreview,
    this.probabilitas = const [],
  });

  LogScanModel copyWith({
    bool? sudahDisinkronkan,
    bool? disetujuiKirimFoto,
    String? urlFoto,
  }) {
    return LogScanModel(
      idScan: idScan,
      waktu: waktu,
      idPenyakit: idPenyakit,
      kodeKelasPrediksi: kodeKelasPrediksi,
      confidence: confidence,
      status: status,
      versiModel: versiModel,
      waktuProsesMs: waktuProsesMs,
      idPerangkat: idPerangkat,
      urlFoto: urlFoto ?? this.urlFoto,
      sudahDisinkronkan: sudahDisinkronkan ?? this.sudahDisinkronkan,
      disetujuiKirimFoto: disetujuiKirimFoto ?? this.disetujuiKirimFoto,
      assetPreview: assetPreview,
      probabilitas: probabilitas,
    );
  }
}

/// Skenario foto sampel untuk simulasi Kamera/Galeri & Uji Kualitas (FR-01, FR-02, Bab 10.1)
class ScanScenario {
  final String id;
  final String judul;
  final String subjudul;
  final String assetImage;
  final int widthPx;
  final int heightPx;
  final double brightness; // 0..1 (peringatan jika < 0.28)
  final int predictedClass; // 0..5
  final double confidence;
  final int estimatedMs;
  final List<ClassProbability> distribution;
  final bool isEdgeCase;

  const ScanScenario({
    required this.id,
    required this.judul,
    required this.subjudul,
    required this.assetImage,
    required this.widthPx,
    required this.heightPx,
    required this.brightness,
    required this.predictedClass,
    required this.confidence,
    required this.estimatedMs,
    required this.distribution,
    this.isEdgeCase = false,
  });

  bool get resolusiMemadai => widthPx >= 224 && heightPx >= 224;
  bool get pencahayaanMemadai => brightness >= 0.28;
  bool get kualitasBaik => resolusiMemadai && pencahayaanMemadai;
}

/// Helper format tanggal Indonesia sederhana tanpa dependensi intl
String formatTanggalId(DateTime dt) {
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${dt.day} ${bulan[dt.month - 1]} ${dt.year}';
}

String formatJam(DateTime dt) {
  final j = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$j:$m WIB';
}

String formatPersen(double value) => '${(value * 100).round()}%';

/// Evaluasi kebijakan ambang keyakinan (Tabel 9.2 Blueprint)
StatusDiagnosis evaluasiAmbang(int kodeKelas, double confidence) {
  if (kodeKelas == 5 || confidence < 0.60) {
    return StatusDiagnosis.tidakDikenali;
  }
  if (confidence < 0.80) {
    return StatusDiagnosis.ragu;
  }
  return StatusDiagnosis.yakin;
}

String namaKelasStandar(int kodeKelas) {
  switch (kodeKelas) {
    case 0:
      return 'Hawar Daun Bakteri';
    case 1:
      return 'Blas';
    case 2:
      return 'Bercak Coklat';
    case 3:
      return 'Tungro';
    case 4:
      return 'Daun Sehat';
    case 5:
    default:
      return 'Bukan Daun Padi';
  }
}
