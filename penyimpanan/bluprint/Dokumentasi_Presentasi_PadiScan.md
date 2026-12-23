# DOKUMEN PRESENTASI APLIKASI MOBILE **PadiScan**

**Judul Proyek:** Rancang Bangun Aplikasi Mobile Klasifikasi Penyakit Daun Padi Menggunakan Convolutional Neural Network (MobileNetV2)  
**Tim Penyusun:** Moh Hasan (`2023020100066`) · Ramadanai (`2023020100057`) · Ferdiansyah (`2023020100018`)  
**Sumber Rancangan:** `Blueprint (1).docx`  
**Platform & Teknologi:** Flutter (Dart), Firebase Authentication, Cloud Firestore, SQLite (`sqflite`), Camera & Image Picker, Image Processing (`image`)  
**Nama Paket Android:** `com.example.p_walid`  
**Proyek Firebase:** `padi-app-98df3`  

---

## 1. Gambaran Umum Aplikasi

**PadiScan** adalah aplikasi mobile yang membantu **petani** dan **penyuluh pertanian** mengenali penyakit daun padi (*Oryza sativa*) secara cepat melalui foto daun, lengkap dengan tingkat keyakinan (*confidence*), ciri gejala, dan anjuran penanganan berdasarkan prinsip **Pengendalian Hama Terpadu (PHT)**.

Aplikasi ini dirancang **offline-first**:
- Data penyakit, anjuran penanganan, dan riwayat pemindaian disimpan secara lokal di HP menggunakan **SQLite (`padiscan.db`)**.
- Ketika perangkat terhubung ke internet, data dapat disinkronkan ke **Cloud Firestore (Firebase)** dan akun pengguna diautentikasi melalui **Firebase Authentication**.
- Antarmuka menggunakan gaya modern bertema hijau–teal (*emerald-teal*) dengan navigasi kapsul mengambang (*floating bottom navigation*), header gradien melengkung, kartu metrik 2 kolom, serta ilustrasi 3D daun padi (`padi_bergoyang.gif`).

---

## 2. Daftar Peran Pengguna & Hak Akses

Aplikasi menerapkan **satu halaman login terpadu** tanpa tombol pemilihan peran secara manual:

| Peran | Cara Masuk | Hak Akses Utama |
|---|---|---|
| **Petani / Penyuluh** | Login / Daftar menggunakan email & password (akun yang tidak terdaftar di koleksi Firestore `admin`) | Beranda, Pindai Daun (Kamera/Galeri/Sampel), Lihat Hasil Diagnosis & Anjuran PHT, Riwayat & Katalog Penyakit, Profil & Sinkronisasi |
| **Admin (Pakar Agronomi)** | Login menggunakan email Admin yang **UID-nya terdaftar di koleksi Firestore `admin/{uid}`** (atau `admin@padi.id` pada mode demo lokal) | Dashboard Monitoring, CRUD Data Penyakit, CRUD Data Penanganan (PHT), Pantau Log Pemindaian & Filter *Low-Confidence*, Sinkronisasi Cloud |

> **Keamanan & Privasi:** Hanya akun Admin yang dapat menambah, mengubah, atau menghapus data penyakit dan penanganan (ditegakkan melalui aturan keamanan `firebase/firestore.rules`). Log pemindaian tidak menyimpan identitas pribadi dan foto pengguna **tidak** dikirim ke server kecuali pengguna mengaktifkan persetujuan kirim foto anonim pada hasil *low-confidence*.

---

## 3. Penjelasan Lengkap Semua Fitur & Halaman

### 3.1 Halaman Login Terpadu (`lib/screens/login_screen.dart`)
- **Fungsi utama:** Gerbang wajib sebelum pengguna masuk ke aplikasi (tidak bisa membuka Beranda/Dashboard sebelum login).
- **Fitur:**
  - Font modern **Plus Jakarta Sans** dengan judul `Login` rata tengah dan placeholder `contoh@gmail.com`.
  - Toggle tampil/sembunyikan password.
  - Formulir **Daftar Akun Baru** untuk petani (nama lengkap, email, password minimal 6 karakter).
  - Deteksi peran otomatis:
    - Jika UID pengguna ada di koleksi Firestore `admin`, otomatis diarahkan ke **Dashboard Admin**.
    - Jika bukan admin, otomatis diarahkan ke **Beranda Petani** (dan membuat dokumen profil di koleksi `petani/{uid}`).
  - Pemulihan sesi otomatis (*auto-login*) ketika aplikasi dibuka kembali.
  - Indikator status koneksi autentikasi (`Firebase Auth · padi-app-98df3` di Android, atau `Mode Demo Lokal` di Web/Desktop/Test).

---

### 3.2 Ruang Pengguna — Petani / Penyuluh

#### A. Beranda (`lib/screens/beranda_screen.dart`)
- Sapaan personal (`Halo, <Nama>`) dan tanggal hari ini.
- Saklar simulasi **Online / Offline** untuk mendemonstrasikan kondisi lapangan (di sawah tanpa sinyal vs saat terhubung internet).
- Banner **Antrean Sinkronisasi** bila terdapat log pemindaian yang belum dikirim ke cloud.
- **Hero Ringkasan:** menampilkan persentase keyakinan pemindaian terakhir, ilustrasi 3D daun padi bergerak (`padi_bergoyang.gif`), serta statistik cepat (*Total Scan*, *Jumlah Yakin*, *Rata-rata Kecepatan ms*).
- Tombol **Panduan Foto Terbaik** (pop-up berisi tips pencahayaan, 1 daun memenuhi bingkai, fokus bercak, dan resolusi minimal `224 × 224 px`).
- Tombol utama **Ambil Foto & Deteksi Daun** (ramah satu tangan).
- Daftar kartu kaca horizontal **Riwayat Terakhir** yang bisa langsung diketuk untuk membuka detail diagnosis.

#### B. Pindai Daun & Validasi Kualitas (`lib/screens/scan_screen.dart` & `lib/screens/camera_capture_screen.dart`)
- **Kamera Langsung (`CameraCaptureScreen`):**
  - Menggunakan paket `camera` & `camera_windows` sehingga tombol **Buka Kamera** langsung membuka pratinjau kamera *live* baik di **HP (Android/iOS)** maupun **laptop (Windows & Chrome/Web)**.
  - Bingkai pemindaian daun padi di tengah layar, tombol **ganti kamera** (jika perangkat memiliki lebih dari 1 kamera), dan tombol *shutter* melingkar.
- **Pilih Galeri:** membuka pemilih file gambar asli menggunakan `image_picker`.
- **Pemeriksaan Kualitas Foto Otomatis (FR-02 — `lib/services/image_classifier_service.dart`):**
  - Membaca piksel asli menggunakan paket `image`.
  - Memeriksa **resolusi minimal `224 × 224 px`** dan **kecerahan rata-rata minimal `28%`**.
  - Jika foto terlalu gelap atau resolusi terlalu kecil, sistem menampilkan **peringatan merah** dan meminta pengguna memotret ulang.
- **Animasi Pemrosesan (`ProcessingDialog`):** menampilkan tahapan pipeline inferensi (*Normalisasi citra 224×224 px → Inferensi MobileNetV2 → Evaluasi ambang keyakinan*).
- **9 Skenario Sampel Uji Blueprint (Tabel 10.1):** disediakan di bawah bingkai pratinjau agar dosen penguji dapat langsung mencoba seluruh kasus uji (*Blas, Hawar Daun Bakteri, Bercak Coklat, Tungro, Daun Sehat, Foto Buram/Ragu 68%, Objek Bukan Daun, Foto Terlalu Gelap, dan Resolusi < 224 px*).

#### C. Hasil Diagnosis & Anjuran Penanganan (`lib/screens/hasil_diagnosis_screen.dart`)
- **Kebijakan Ambang Keyakinan (Tabel 9.2 Blueprint):**
  1. **Yakin (`≥ 80%` & bukan kelas *Bukan Daun*):** header gradien hijau–teal, menampilkan nama penyakit, patogen, tingkat keyakinan, ciri gejala, deskripsi, dan anjuran penanganan lengkap.
  2. **Ragu (`60% – 79%`):** header gradien kuning–oranye, menampilkan **3 kemungkinan teratas** (*Top-3*), saran foto ulang di tempat terang / konsultasi penyuluh, serta saklar persetujuan kirim foto anonim.
  3. **Tidak Dikenali (`< 60%` atau kelas *Bukan Daun Padi*):** header gradien merah, menampilkan pesan penolakan gambar dan saran foto ulang.
- **Bottom Sheet 3 Tab:**
  - **Gejala:** grid metrik 2 kolom (*Patogen, Kode Kelas, Waktu Proses, Status Sync*), ciri visual gejala, dan deskripsi penyakit.
  - **Penanganan (Prinsip PHT):** ditampilkan berurutan **`1 · Budidaya` → `2 · Hayati` → `3 · Kimiawi`** (khusus kimiawi **hanya bahan aktif tanpa dosis**), lengkap dengan sumber validasi pakar/instansi dan tanggal pembaruan.
  - **Info Model:** arsitektur *MobileNetV2*, ukuran input `224 × 224 px`, ID perangkat anonim, versi model, dan **grafik batang distribusi probabilitas 6 kelas Softmax**.
- **Catatan Wajib Blueprint:** selalu menampilkan peringatan bahwa aplikasi adalah alat bantu (bukan pengganti penyuluh) dan dosis pestisida wajib mengikuti label produk atau penyuluh setempat.

#### D. Riwayat Scan & Katalog Penyakit (`lib/screens/riwayat_katalog_screen.dart`)
- **Tab Riwayat Scan:** menampilkan seluruh log pemindaian yang tersimpan permanen di SQLite, lengkap dengan pencarian, filter status (*Semua, Yakin, Ragu, Tidak Dikenali*), status sinkronisasi (`Sync / Antre`), tombol hapus riwayat, dan tombol **Sync** cepat.
- **Tab Katalog Penyakit:** basis pengetahuan lokal untuk **5 kelas tanaman** (*Hawar Daun Bakteri, Blas, Bercak Coklat, Tungro, Daun Sehat*) yang tetap dapat dibaca tanpa internet.

#### E. Profil & Sinkronisasi (`lib/screens/profil_screen.dart`)
- Menampilkan nama, email, peran pengguna, jumlah total scan, dan jumlah antrean sinkronisasi.
- Saklar **Mode Koneksi Online / Offline**.
- Tombol **Sinkronkan Antrean Log** (mengirim antrean `log_scan` ke Cloud Firestore dan menarik pembaruan data `penyakit`/`penanganan` ke SQLite saat online).
- Indikator status **Database Lokal** (`SQLite padiscan.db`) dan **Versi Model AI** (`model_padi_v1.tflite v1.0`).
- Tombol **Keluar / Ganti Akun**.

---

### 3.3 Ruang Admin — Pakar Agronomi

#### A. Dashboard Admin (`lib/screens/admin/admin_dashboard_screen.dart`)
- Menampilkan badge status aktif (`Model v1.0`, `Firebase Auth`, `SQLite Aktif`).
- **4 Indikator Monitoring (Subbab 11.3 Blueprint):**
  1. **Scan Hari Ini** & total log.
  2. **Ragu / Gagal (7 hari)** — memberi peringatan otomatis bila `> 20%`.
  3. **Proporsi Bukan Daun** — memberi peringatan otomatis bila `> 15%`.
  4. **Rata-rata Waktu Proses (ms)** — memberi peringatan otomatis bila `> 3000 ms`.
- Pintasan navigasi pengelolaan data (*Penyakit, Penanganan PHT, Log Pemindaian*).
- Daftar **Low-Confidence Terbaru** (beserta penanda bila pengguna menyetujui foto anonim untuk evaluasi).
- Grafik batang **Distribusi Kelas Pemindaian** untuk memantau perubahan pola serangan / *data drift*.

#### B. Kelola Data Penyakit — CRUD (`lib/screens/admin/admin_penyakit_screen.dart`)
- Tambah, ubah, dan hapus data penyakit (`kode_kelas`, `nama_lokal`, `nama_inggris`, `patogen`, `gejala`, `deskripsi`).
- Setiap perubahan langsung disimpan ke **SQLite** dan disinkronkan ke **Cloud Firestore** (`penyakit/{id_penyakit}`).
- Menghapus penyakit otomatis menghapus anjuran penanganan terkait (`ON DELETE CASCADE`).

#### C. Kelola Data Penanganan PHT — CRUD (`lib/screens/admin/admin_penanganan_screen.dart`)
- Tambah, ubah, dan hapus anjuran penanganan per penyakit dengan filter tab penyakit horizontal.
- Mendukung pilihan jenis (`Budidaya`, `Hayati`, `Kimiawi`), urutan tampil, uraian, dan sumber validasi pakar/instansi.
- Menampilkan **pengingat aturan PHT** saat jenis `Kimiawi` dipilih (hanya bahan aktif, tanpa takaran dosis).

#### D. Pantau Log Pemindaian (`lib/screens/admin/admin_log_screen.dart`)
- Filter **Semua Log** dan **Low-Confidence**.
- Menampilkan ID scan, nama kelas, confidence, status diagnosis, status sinkronisasi, status persetujuan foto, waktu proses (ms), dan ID perangkat anonim.
- Tombol **Sync** untuk mengirim antrean log tertunda ke Firestore.

---

## 4. Arsitektur Penyimpanan Data (Offline-First)

| Lapisan | Teknologi | File Utama | Data yang Disimpan |
|---|---|---|---|
| **Autentikasi** | Firebase Authentication | `lib/firebase/firebase_auth_service.dart` | Email/Password Petani & Admin (dengan verifikasi role di koleksi `admin`) |
| **Database Lokal (Offline)** | SQLite (`sqflite`) — `padiscan.db` | `lib/database/database_helper.dart` | 4 tabel Kamus Data Blueprint: `admin`, `penyakit`, `penanganan`, `log_scan` |
| **Database Cloud (Online)** | Cloud Firestore (`padi-app-98df3`) | `lib/firebase/firestore_service.dart` | Koleksi `admin`, `petani`, `penyakit`, `penanganan`, `log_scan` |
| **Aturan Keamanan** | Firestore Security Rules | `firebase/firestore.rules` | Membatasi hak tulis `penyakit` & `penanganan` hanya untuk Admin |

### 6 Kelas Keluaran Model (Tabel 9.1 Blueprint)
| Kode Kelas | Nama Kelas | Penyebab / Patogen |
|---|---|---|
| `0` | Hawar Daun Bakteri (*Bacterial Blight*) | *Xanthomonas oryzae pv. oryzae* |
| `1` | Blas (*Rice Blast*) | *Pyricularia oryzae* |
| `2` | Bercak Coklat (*Brown Spot*) | *Bipolaris oryzae* |
| `3` | Tungro | Virus tungro (vektor wereng hijau) |
| `4` | Daun Sehat (*Healthy Leaf*) | — |
| `5` | Bukan Daun Padi | Kelas penolakan |

---

## 5. Status Implementasi & Keterbatasan Prototipe (Transparan untuk Presentasi)

| Komponen | Status Saat Ini | Keterangan |
|---|---|---|
| UI/UX & Navigasi (Login, Petani, Admin) | **Selesai 100%** | Mengadaptasi gaya visual modern hijau–teal, tanpa *overflow* di layar ponsel (`390×844`) |
| Firebase Auth & Verifikasi Role | **Selesai (Android)** | Terhubung ke proyek `padi-app-98df3`; fallback *Mode Demo Lokal* di Web/Desktop/Test |
| Database Lokal SQLite (`padiscan.db`) | **Selesai (Android/iOS)** | 4 tabel lengkap sesuai Kamus Data Blueprint + *seed* data awal |
| Sinkronisasi & CRUD Cloud Firestore | **Siap & Terhubung** | Menulis/menarik data `penyakit`, `penanganan`, dan batch `log_scan` |
| Kamera Langsung & Galeri | **Selesai (Lintas Platform)** | Mendukung kamera *live* di HP (Android/iOS) dan laptop (Windows & Chrome/Web) |
| Validasi Kualitas Citra (`224×224`, kecerahan) | **Selesai 100%** | Menghitung dimensi & luminansi piksel asli menggunakan paket `image` |
| Inferensi Model CNN `model_padi_v1.tflite` | **Tahap Prototipe** | Preprocessing `224×224` & alur Softmax 6 kelas sudah siap; saat ini memakai klasifikasi warna piksel sementara sambil menunggu file `.tflite` hasil pelatihan MobileNetV2 pada dataset Mendeley |
| Upload Foto *Low-Confidence* ke Firebase Storage | **Tahap Lanjutan** | Persetujuan pengguna (`disetujui_kirim_foto`) sudah dicatat di SQLite & Firestore; unggah file gambar ke bucket Storage dijadwalkan tahap berikutnya |

---

## 6. Skenario Urutan Demo Singkat ke Dosen (±5 Menit)

1. **Halaman Login (30 detik):** tunjukkan 1 form login terpadu tanpa tombol pilih peran (otomatis mendeteksi Petani vs Admin berdasarkan email/UID Firebase).
2. **Beranda Petani (30 detik):** tunjukkan status Offline/Online, hero animasi padi 3D, statistik cepat, panduan foto terbaik, dan riwayat terakhir.
3. **Pindai Daun & Validasi Kualitas (1,5 menit):**
   - Demo **Buka Kamera** (kamera *live*) atau **Pilih Galeri**.
   - Demo sampel **Foto Terlalu Gelap / Resolusi < 224 px** (ditolak oleh sistem).
   - Demo sampel **Daun Blas (92% — Yakin)** → tunjukkan tab *Gejala*, *Penanganan PHT*, dan *Info Model*.
   - Demo sampel **Foto Buram (68% — Ragu)** → tunjukkan *Top-3* & toggle izin kirim foto anonim.
   - Demo sampel **Objek Bukan Daun** → tunjukkan pesan penolakan.
4. **Riwayat, Katalog & Offline Queue (45 detik):** tunjukkan riwayat yang tersimpan di SQLite, filter status, katalog penyakit, serta tombol **Sync** saat mode Online diaktifkan.
5. **Login Admin & Dashboard Monitoring (1,5 menit):** keluar lalu login dengan email Admin → tunjukkan 4 indikator monitoring, daftar *Low-Confidence*, grafik *data drift*, dan demo **CRUD Penyakit / Penanganan PHT** (tambah/ubah anjuran dengan pengingat larangan dosis pestisida).

---

## 7. Hasil Verifikasi Teknis

- **Static Analysis (`flutter analyze`):** `No issues found!`
- **Automated Widget Tests (`flutter test`):** `All tests passed!` (2/2 — alur login terpadu Petani & Admin, navigasi seluruh tab, dan uji tata letak layar ponsel `390×844` tanpa *overflow*).
- **Kesesuaian Blueprint:** Mengikuti struktur Aktor, Use Case (`UC-01` s.d. `UC-07`), Kebutuhan Fungsional (`FR-01` s.d. `FR-13`), Kamus Data Bab 6.4, Tabel Kelas 9.1, Kebijakan Ambang Keyakinan Tabel 9.2, Prinsip PHT, dan Indikator Monitoring Subbab 11.3.
