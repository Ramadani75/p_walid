/// Konfigurasi koleksi & konstanta Firebase untuk aplikasi PadiScan.
/// Proyek Firebase Android: `padi-app-98df3` (`android/app/google-services.json`).
class FirebaseConfig {
  FirebaseConfig._();

  static const String projectId = 'padi-app-98df3';
  static const String androidApplicationId = 'com.example.p_walid';

  // Nama koleksi Cloud Firestore (sesuai Kamus Data Bab 6.4 Blueprint)
  static const String colAdmin = 'admin';
  static const String colPetani = 'petani';
  static const String colPenyakit = 'penyakit';
  static const String colPenanganan = 'penanganan';
  static const String colLogScan = 'log_scan';

  // Folder Firebase Storage untuk foto low-confidence anonim
  static const String storageLowConfidenceDir = 'low_confidence_photos';
}
