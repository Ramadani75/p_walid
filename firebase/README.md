# Integrasi Firebase — PadiScan (`padi-app-98df3`)

Status saat ini:
- File `google-services.json` sudah dipindahkan ke `android/app/google-services.json` (`package_name: com.example.p_walid`).
- Plugin Gradle `com.google.gms.google-services` (`4.4.4`) & `minSdk >= 23` sudah diaktifkan di `android/settings.gradle.kts` dan `android/app/build.gradle.kts`.
- Paket Flutter `firebase_core`, `firebase_auth`, dan `cloud_firestore` sudah dipasang.
- Layanan autentikasi asli tersedia di `lib/firebase/firebase_auth_service.dart` (dengan fallback `LocalDemoAuthService` untuk pengujian/non-Android bila Firebase belum diinisialisasi).

## Checklist Wajib di Firebase Console (`padi-app-98df3`)
1. **Authentication → Sign-in method** → aktifkan **Email/Password** → **Save**.
2. **Authentication → Users → Add user**: buat akun Admin (mis. `admin@padi.id`), lalu salin **User UID**-nya.
3. **Firestore Database → Create database** (pilih `asia-southeast2 (Jakarta)` atau `asia-southeast1 (Singapore)`).
4. Di Firestore, buat koleksi **`admin`**:
   - Document ID = **User UID** akun Admin di atas.
   - Field:
     - `id_admin` (string): *(sama dengan UID)*
     - `email` (string): `admin@padi.id`
     - `nama_lengkap` (string): `Dr. Ir. Hendra Pratama`
     - `dibuat_pada` (timestamp): waktu sekarang
5. Di tab **Firestore → Rules**, tempel isi file `firebase/firestore.rules` lalu klik **Publish**.

> Untuk **Petani**, akun bisa langsung dibuat melalui tombol **Belum punya akun petani? Daftar** di layar Login aplikasi (otomatis menyimpan profil ke koleksi `petani/{uid}`).
