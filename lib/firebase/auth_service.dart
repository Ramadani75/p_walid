import '../models/app_models.dart';

/// Hasil operasi autentikasi (login / daftar).
class AuthResult {
  final UserSession? session;
  final String? errorMessage;

  const AuthResult.success(this.session) : errorMessage = null;
  const AuthResult.failure(this.errorMessage) : session = null;

  bool get isSuccess => session != null;
}

/// Kontrak layanan autentikasi untuk Petani dan Admin.
abstract class AuthService {
  /// True bila terhubung ke Firebase Auth & Firestore asli.
  bool get isFirebaseBacked;

  /// Mengembalikan sesi pengguna yang masih aktif (jika ada).
  Future<UserSession?> restoreSession();

  /// Login terpadu: otomatis mendeteksi peran Admin vs Petani dari akun.
  Future<AuthResult> login({
    required String email,
    required String password,
  });

  Future<AuthResult> loginPetani({
    required String email,
    required String password,
  });

  Future<AuthResult> daftarPetani({
    required String namaLengkap,
    required String email,
    required String password,
  });

  Future<AuthResult> loginAdmin({
    required String email,
    required String password,
  });

  Future<void> logout();
}

/// Implementasi lokal (fallback untuk Web/Desktop/pengujian widget bila
/// Firebase platform belum dikonfigurasi).
class LocalDemoAuthService implements AuthService {
  final Map<String, ({String password, String nama, String id})>
      _petaniAccounts = {
    'petani@padi.id': (
      password: 'petani123',
      nama: 'Budi Santoso',
      id: 'PTN-001',
    ),
  };

  @override
  bool get isFirebaseBacked => false;

  @override
  Future<UserSession?> restoreSession() async => null;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || password.trim().isEmpty) {
      return const AuthResult.failure('Email dan password wajib diisi.');
    }

    // Jika email admin terdaftar, otomatis masuk sebagai Admin
    if (normalized == 'admin@padi.id') {
      if (password == 'admin123') {
        return AuthResult.success(
          UserSession(
            id: 'ADM-001',
            email: normalized,
            namaLengkap: 'Dr. Ir. Hendra Pratama',
            role: UserRole.admin,
            loginPada: DateTime.now(),
          ),
        );
      }
      return const AuthResult.failure('Email atau password salah.');
    }

    final acc = _petaniAccounts[normalized];
    if (acc != null && acc.password == password) {
      return AuthResult.success(
        UserSession(
          id: acc.id,
          email: normalized,
          namaLengkap: acc.nama,
          role: UserRole.petani,
          loginPada: DateTime.now(),
        ),
      );
    }
    return const AuthResult.failure('Email atau password salah.');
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
    if (_petaniAccounts.containsKey(normalized)) {
      return const AuthResult.failure('Email sudah terdaftar. Silakan masuk.');
    }
    final id = 'PTN-${(_petaniAccounts.length + 1).toString().padLeft(3, '0')}';
    _petaniAccounts[normalized] = (password: password, nama: nama, id: id);

    return AuthResult.success(
      UserSession(
        id: id,
        email: normalized,
        namaLengkap: nama,
        role: UserRole.petani,
        loginPada: DateTime.now(),
      ),
    );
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
    if (normalized == 'admin@padi.id' && password == 'admin123') {
      return AuthResult.success(
        UserSession(
          id: 'ADM-001',
          email: normalized,
          namaLengkap: 'Dr. Ir. Hendra Pratama',
          role: UserRole.admin,
          loginPada: DateTime.now(),
        ),
      );
    }
    return const AuthResult.failure(
      'Email atau password admin salah. Demo: admin@padi.id / admin123',
    );
  }

  @override
  Future<void> logout() async {}
}
