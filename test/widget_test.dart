import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p_walid/main.dart';

void main() {
  testWidgets('Unified login routes Petani and Admin automatically by email',
      (tester) async {
    await tester.pumpWidget(const PadiScanApp());
    await tester.pumpAndSettle();

    // Halaman login tanpa tab pilihan Petani / Admin
    expect(find.text('PadiScan'), findsOneWidget);
    expect(find.text('Login'), findsWidgets);
    expect(find.text('Masuk sebagai Petani'), findsNothing);
    expect(find.text('Masuk sebagai Admin'), findsNothing);

    // Login dengan email Petani -> masuk Beranda Petani
    await tester.enterText(find.byType(TextField).at(0), 'petani@padi.id');
    await tester.enterText(find.byType(TextField).at(1), 'petani123');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Budi Santoso'), findsOneWidget);
    expect(find.text('Ambil Foto & Deteksi Daun'), findsOneWidget);

    // Navigasi Pindai -> Riwayat -> Hasil Diagnosis
    await tester.tap(find.byIcon(Icons.document_scanner_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Pindai Daun Padi'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.layers_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat & Katalog'), findsOneWidget);

    await tester.tap(find.text('Blas').first);
    await tester.pumpAndSettle();
    expect(find.text('Kemungkinan Teratas'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    // Keluar dari Profil Petani -> kembali ke Login
    await tester.tap(find.byIcon(Icons.person_rounded));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Keluar / Ganti Akun'));
    await tester.tap(find.text('Keluar / Ganti Akun'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);

    // Login dengan email Admin -> otomatis masuk Dashboard Admin
    await tester.enterText(find.byType(TextField).at(0), 'admin@padi.id');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Admin'), findsOneWidget);
    expect(find.text('Indikator Monitoring'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.coronavirus_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('Kelola Data Penyakit'), findsOneWidget);
  });

  testWidgets('Phone viewport (390x844) renders unified login cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PadiScanApp());
    await tester.pumpAndSettle();

    expect(find.text('Masuk sebagai Petani'), findsNothing);
    expect(find.text('Masuk sebagai Admin'), findsNothing);

    await tester.enterText(find.byType(TextField).at(0), 'admin@padi.id');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    expect(find.text('Indikator Monitoring'), findsOneWidget);
  });
}
