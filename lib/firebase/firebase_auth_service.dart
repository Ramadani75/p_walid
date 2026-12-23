import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_models.dart';
import 'auth_service.dart';
import 'firebase_config.dart';

/// Implementasi autentikasi asli menggunakan Firebase Authentication &
/// Cloud Firestore (koleksi `admin` & `petani` sesuai Kamus Data Blueprint).
class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  bool get isFirebaseBacked => true;

  @override
  Future<UserSession?> restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      // Cek terlebih dahulu apakah UID ada di koleksi `admin`
      final adminDoc = await _firestore
          .collection(FirebaseConfig.colAdmin)
          .doc(user.uid)
          .get();
      if (adminDoc.exists) {
        final data = adminDoc.data();
        return UserSession(
          id: user.uid,
          email: user.email ?? (data?['email'] as String? ?? ''),
          namaLengkap:
              (data?['nama_lengkap'] as String?) ?? user.displayName ?? 'Admin',
          role: UserRole.admin,
          loginPada: DateTime.now(),
        );
      }

      // Jika bukan admin, cek koleksi `petani`
      final petaniDoc = await _firestore
          .collection(FirebaseConfig.colPetani)
          .doc(user.uid)
          .get();
      final data = petaniDoc.data();
      final fallbackName = _namaDariEmail(user.email);
      return UserSession(
        id: user.uid,
        email: user.email ?? (data?['email'] as String? ?? ''),
        namaLengkap:
            (data?['nama_lengkap'] as String?) ?? user.displayName ?? fallbackName,
        role: UserRole.petani,
        loginPada: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || password.trim().isEmpty) {
      return const AuthResult.failure('Email dan password wajib diisi.');
    }

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: normalized,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        return const AuthResult.failure('Gagal masuk. Silakan coba lagi.');
      }

      // Cek terlebih dahulu apakah UID terdaftar di koleksi `admin`
      final adminDoc = await _firestore
          .collection(FirebaseConfig.colAdmin)
          .doc(user.uid)
          .get();

      if (adminDoc.exists) {
        final data = adminDoc.data();
        final namaLengkap = (data?['nama_lengkap'] as String?) ??
            user.displayName ??
            'Pakar Agronomi';
        return AuthResult.success(
          UserSession(
            id: user.uid,
            email: normalized,
            namaLengkap: namaLengkap,
            role: UserRole.admin,
            loginPada: DateTime.now(),
          ),
        );
      }

      // Jika bukan admin, masuk sebagai Petani
      final docRef =
          _firestore.collection(FirebaseConfig.colPetani).doc(user.uid);
      final doc = await docRef.get();

      String namaLengkap;
      if (doc.exists && (doc.data()?['nama_lengkap'] as String?) != null) {
        namaLengkap = doc.data()!['nama_lengkap'] as String;
      } else {
        namaLengkap = user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : _namaDariEmail(normalized);
        await docRef.set({
          'id_petani': user.uid,
          'email': normalized,
          'nama_lengkap': namaLengkap,
          'dibuat_pada': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      return AuthResult.success(
        UserSession(
          id: user.uid,
          email: normalized,
          namaLengkap: namaLengkap,
          role: UserRole.petani,
          loginPada: DateTime.now(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_pesanErrorAuth(e));
    } on FirebaseException catch (e) {
      return AuthResult.failure(
        'Gagal mengakses Firestore (${e.code}). Periksa aturan keamanan & internet.',
      );
    } catch (_) {
      return const AuthResult.failure(
        'Terjadi kesalahan saat masuk. Periksa koneksi internet Anda.',
      );
    }
  }

  @override
  Future<AuthResult> loginPetani({
    required String email,
    required String password,
  }) =>
      login(email: email, password: password);

  @override
  Future<AuthResult> daftarPetani({
    required String namaLengkap,
    required String email,
    required String password,
  }) async {
    final nama = namaLengkap.trim();
    final normalized = email.trim().toLowerCase();
    if (nama.isEmpty || normalized.isEmpty || password.trim().length < 6) {
      return const AuthResult.failure(
        'Lengkapi nama, email, dan password minimal 6 karakter.',
      );
    }

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: normalized,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        return const AuthResult.failure('Gagal mendaftarkan akun.');
      }

      await user.updateDisplayName(nama);

      await _firestore.collection(FirebaseConfig.colPetani).doc(user.uid).set({
        'id_petani': user.uid,
        'email': normalized,
        'nama_lengkap': nama,
        'dibuat_pada': FieldValue.serverTimestamp(),
      });

      return AuthResult.success(
        UserSession(
          id: user.uid,
          email: normalized,
          namaLengkap: nama,
          role: UserRole.petani,
          loginPada: DateTime.now(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_pesanErrorAuth(e));
    } on FirebaseException catch (e) {
      return AuthResult.failure(
        'Akun dibuat, namun gagal menyimpan profil Firestore (${e.code}).',
      );
    } catch (_) {
      return const AuthResult.failure(
        'Terjadi kesalahan saat mendaftar. Periksa koneksi internet Anda.',
      );
    }
  }

  @override
  Future<AuthResult> loginAdmin({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || password.trim().isEmpty) {
      return const AuthResult.failure('Email dan password wajib diisi.');
    }

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: normalized,
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        return const AuthResult.failure('Gagal masuk sebagai Admin.');
      }

      final adminDoc = await _firestore
          .collection(FirebaseConfig.colAdmin)
          .doc(user.uid)
          .get();

      if (!adminDoc.exists) {
        await _auth.signOut();
        return const AuthResult.failure(
          'Akun ini bukan Admin. Pastikan UID akun sudah ditambahkan ke koleksi Firestore `admin`.',
        );
      }

      final data = adminDoc.data();
      final namaLengkap = (data?['nama_lengkap'] as String?) ??
          user.displayName ??
          'Pakar Agronomi';

      return AuthResult.success(
        UserSession(
          id: user.uid,
          email: normalized,
          namaLengkap: namaLengkap,
          role: UserRole.admin,
          loginPada: DateTime.now(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_pesanErrorAuth(e));
    } on FirebaseException catch (e) {
      return AuthResult.failure(
        'Gagal memverifikasi role Admin di Firestore (${e.code}).',
      );
    } catch (_) {
      return const AuthResult.failure(
        'Terjadi kesalahan saat login Admin. Periksa koneksi internet Anda.',
      );
    }
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
  }

  String _namaDariEmail(String? email) {
    if (email == null || !email.contains('@')) return 'Petani';
    final prefix = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    if (prefix.isEmpty) return 'Petani';
    return prefix[0].toUpperCase() + prefix.substring(1);
  }

  String _pesanErrorAuth(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
        return 'Email atau password salah.';
      case 'user-not-found':
        return 'Akun dengan email tersebut belum terdaftar.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'email-already-in-use':
        return 'Email sudah digunakan akun lain. Silakan masuk.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'user-disabled':
        return 'Akun ini sedang dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Login Firebase memerlukan internet.';
      case 'operation-not-allowed':
        return 'Login Email/Password belum diaktifkan di Firebase Console.';
      default:
        return 'Gagal autentikasi (${e.code}).';
    }
  }
}
