import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'database/database_helper.dart';
import 'firebase/auth_service.dart';
import 'firebase/firebase_auth_service.dart';
import 'firebase/firestore_service.dart';
import 'screens/home_shell.dart';
import 'state/app_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService authService = LocalDemoAuthService();
  DatabaseHelper? dbHelper;
  FirestoreService? firestoreService;

  // Aktifkan SQLite offline di Android & iOS
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    dbHelper = DatabaseHelper.instance;
  }

  // Inisialisasi Firebase otomatis di Android menggunakan android/app/google-services.json
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp();
      authService = FirebaseAuthService();
      firestoreService = FirestoreService();
    } catch (e) {
      debugPrint('Firebase gagal diinisialisasi, memakai mode demo lokal: $e');
    }
  }

  runApp(PadiScanApp(
    authService: authService,
    dbHelper: dbHelper,
    firestoreService: firestoreService,
  ));
}

class PadiScanApp extends StatefulWidget {
  final AuthService? authService;
  final DatabaseHelper? dbHelper;
  final FirestoreService? firestoreService;

  const PadiScanApp({
    super.key,
    this.authService,
    this.dbHelper,
    this.firestoreService,
  });

  @override
  State<PadiScanApp> createState() => _PadiScanAppState();
}

class _PadiScanAppState extends State<PadiScanApp> {
  late final AppStore _store;

  @override
  void initState() {
    super.initState();
    _store = AppStore(
      authService: widget.authService,
      dbHelper: widget.dbHelper,
      firestoreService: widget.firestoreService,
    );
    _store.initDatabase();
    _store.restoreSession();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PadiScan — Deteksi Daun Padi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: HomeShell(store: _store),
    );
  }
}
