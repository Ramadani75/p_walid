import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../firebase/firebase_config.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';

/// Halaman Login terpadu sebelum masuk ke aplikasi.
/// Tidak ada pilihan peran di UI: akun Admin yang terdaftar otomatis diarahkan
/// ke Dashboard Admin, sedangkan akun lainnya masuk ke Beranda Petani.
class LoginScreen extends StatefulWidget {
  final AppStore store;

  const LoginScreen({super.key, required this.store});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isRegisterMode = false;
  bool _obscure = true;
  String? _errorMsg;

  final _namaCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _namaCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.store.isAuthLoading) return;
    setState(() => _errorMsg = null);

    String? err;
    if (_isRegisterMode) {
      err = await widget.store.daftarPetani(
        namaLengkap: _namaCtrl.text,
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
    } else {
      err = await widget.store.login(_emailCtrl.text, _passCtrl.text);
    }
    if (mounted) {
      setState(() => _errorMsg = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFirebase = widget.store.isFirebaseAuthActive;
    final isLoading = widget.store.isAuthLoading;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Hero animasi 3D padi bergoyang (rasio 1:1 96x96)
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.heroDeep.withValues(alpha: 0.28),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Positioned(
                              left: -32.5,
                              top: -14.5,
                              width: 144.5,
                              height: 121.7,
                              child: Image.asset(
                                'assets/images/padi_bergoyang.gif',
                                fit: BoxFit.fill,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) => Container(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  child: const Icon(
                                    Icons.eco_rounded,
                                    size: 48,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'PadiScan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Deteksi Penyakit Daun Padi · MobileNetV2',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isFirebase
                                ? Icons.cloud_done_rounded
                                : Icons.offline_bolt_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isFirebase
                                ? 'Firebase Auth · ${FirebaseConfig.projectId}'
                                : 'Mode Demo Lokal',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Kartu form login putih (tanpa tab pilihan peran)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: AppTheme.softShadow(opacity: 0.18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Text(
                              _isRegisterMode ? 'Daftar Akun' : 'Login',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.heroDeep,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Center(
                            child: Text(
                              _isRegisterMode
                                  ? 'Buat akun baru untuk menyimpan riwayat scan Anda.'
                                  : 'Silakan login menggunakan email dan password Anda.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (_isRegisterMode) ...[
                            const Text(
                              'Nama Lengkap',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _namaCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                hintText: 'Contoh: Siti Rahmawati',
                                prefixIcon: Icon(
                                  Icons.person_outline_rounded,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          const Text(
                            'Email',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              hintText: 'contoh@gmail.com',
                              prefixIcon: Icon(
                                Icons.email_outlined,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          const Text(
                            'Password',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _passCtrl,
                            obscureText: _obscure,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: _isRegisterMode
                                  ? 'Minimal 6 karakter'
                                  : 'Masukkan password',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                color: AppTheme.primary,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ),
                          ),

                          if (_errorMsg != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: AppTheme.tidakDikenaliBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 18,
                                    color: AppTheme.tidakDikenali,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMsg!,
                                      style: const TextStyle(
                                        color: Color(0xFF991B1B),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: isLoading ? null : _submit,
                              icon: isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      _isRegisterMode
                                          ? Icons.person_add_alt_1_rounded
                                          : Icons.login_rounded,
                                    ),
                              label: Text(
                                isLoading
                                    ? 'Memproses...'
                                    : (_isRegisterMode
                                        ? 'Daftar & Login'
                                        : 'Login'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),
                          Center(
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _isRegisterMode = !_isRegisterMode;
                                  _errorMsg = null;
                                  _emailCtrl.clear();
                                  _passCtrl.clear();
                                });
                              },
                              child: Text(
                                _isRegisterMode
                                    ? 'Sudah punya akun? Login'
                                    : 'Belum punya akun? Daftar',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),

                          if (!isFirebase) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceTint,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppTheme.cardBorder),
                              ),
                              child: const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Akun Demo Lokal:',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.heroDeep,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'petani@padi.id · petani123',
                                    style: TextStyle(
                                      fontSize: 11.2,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  Text(
                                    'admin@padi.id · admin123',
                                    style: TextStyle(
                                      fontSize: 11.2,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
