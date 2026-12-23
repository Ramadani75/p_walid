import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/image_classifier_service.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/leaf_visual.dart';
import '../widgets/processing_dialog.dart';
import 'camera_capture_screen.dart';
import 'hasil_diagnosis_screen.dart';

/// Halaman Pindai / Ambil Foto Daun (UC-01, FR-01, FR-02, Wireframe 8.1a).
/// Mendukung pengambilan foto ASLI dari Kamera & Galeri dengan validasi
/// resolusi & kecerahan nyata, plus skenario uji Blueprint untuk demo cepat.
class ScanScreen extends StatefulWidget {
  final AppStore store;

  const ScanScreen({super.key, required this.store});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  final _classifier = ImageClassifierService();

  String _sumber = 'Kamera';
  late ScanScenario _selected;

  // Foto asli dari kamera / galeri (bila dipilih)
  Uint8List? _pickedBytes;
  String? _pickedName;
  ImageQualityResult? _pickedQuality;

  @override
  void initState() {
    super.initState();
    _selected = widget.store.scanScenarios.first;
  }

  Future<void> _openLiveCamera() async {
    final captured = await Navigator.of(context).push<CapturedPhoto>(
      MaterialPageRoute<CapturedPhoto>(
        builder: (_) => const CameraCaptureScreen(),
      ),
    );
    if (captured == null || !mounted) return;

    final quality = _classifier.checkQuality(captured.bytes);
    setState(() {
      _sumber = 'Kamera';
      _pickedBytes = captured.bytes;
      _pickedName = captured.name;
      _pickedQuality = quality;
    });
  }

  Future<void> _pickRealPhoto(ImageSource source) async {
    if (source == ImageSource.camera) {
      await _openLiveCamera();
      return;
    }

    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final quality = _classifier.checkQuality(bytes);

      if (!mounted) return;
      setState(() {
        _sumber = 'Galeri';
        _pickedBytes = bytes;
        _pickedName = file.name;
        _pickedQuality = quality;
      });
    } on MissingPluginException {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(Icons.photo_library_rounded, color: AppTheme.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Perlu Restart Penuh',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: const Text(
            'Plugin galeri baru saja ditambahkan sehingga tidak bisa aktif lewat Hot Reload.\n\n'
            'Hentikan aplikasi (tekan Stop / huruf q di terminal), lalu jalankan ulang:\n'
            'flutter run',
            style: TextStyle(fontSize: 13.2, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka galeri: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _clearPickedPhoto() {
    setState(() {
      _pickedBytes = null;
      _pickedName = null;
      _pickedQuality = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scenarios = widget.store.scanScenarios;
    final usingRealPhoto = _pickedBytes != null && _pickedQuality != null;
    final widthPx =
        usingRealPhoto ? _pickedQuality!.widthPx : _selected.widthPx;
    final heightPx =
        usingRealPhoto ? _pickedQuality!.heightPx : _selected.heightPx;
    final brightness =
        usingRealPhoto ? _pickedQuality!.brightness : _selected.brightness;
    final resOk = usingRealPhoto
        ? _pickedQuality!.resolusiMemadai
        : _selected.resolusiMemadai;
    final lightOk = usingRealPhoto
        ? _pickedQuality!.pencahayaanMemadai
        : _selected.pencahayaanMemadai;
    final kualitasOk = resOk && lightOk;

    return Scaffold(
      backgroundColor: AppTheme.pageBg,
      body: Column(
        children: [
          // Header melengkung gradien hijau-teal
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            decoration: const BoxDecoration(
              gradient: AppTheme.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Pindai Daun Padi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          widget.store.isOnline ? 'Online' : 'Offline Ready',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ambil foto daun asli dari kamera/galeri, atau pilih sampel uji Blueprint.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Tombol ambil foto ASLI Kamera / Galeri (FR-01)
                  Row(
                    children: [
                      Expanded(
                        child: _PickerActionButton(
                          label: 'Buka Kamera',
                          icon: Icons.photo_camera_rounded,
                          onTap: () => _pickRealPhoto(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PickerActionButton(
                          label: 'Pilih Galeri',
                          icon: Icons.photo_library_rounded,
                          onTap: () => _pickRealPhoto(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Bingkai pratinjau daun + overlay indikator kualitas (FR-02)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: kualitasOk
                            ? AppTheme.cardBorder
                            : AppTheme.tidakDikenali.withValues(alpha: 0.5),
                        width: 1.5,
                      ),
                      boxShadow: AppTheme.softShadow(opacity: 0.06),
                    ),
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            if (usingRealPhoto)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: Image.memory(
                                  _pickedBytes!,
                                  width: 210,
                                  height: 210,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              LeafVisual(
                                assetPath: _selected.assetImage,
                                kodeKelas: _selected.predictedClass,
                                size: 210,
                                borderRadius: 22,
                                darkFilter: !_selected.pencahayaanMemadai,
                              ),
                            SizedBox(
                              width: 186,
                              height: 186,
                              child: CustomPaint(
                                painter: _CornerFramePainter(
                                  color: kualitasOk
                                      ? Colors.white
                                      : AppTheme.tidakDikenali,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$_sumber · $widthPx×${heightPx}px',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            if (usingRealPhoto)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Material(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  shape: const CircleBorder(),
                                  child: IconButton(
                                    onPressed: _clearPickedPhoto,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                    tooltip: 'Ganti ke sampel',
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    usingRealPhoto
                                        ? (_pickedName ?? 'Foto Asli')
                                        : _selected.judul,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  Text(
                                    usingRealPhoto
                                        ? 'Foto asli · Validasi kualitas otomatis'
                                        : _selected.subjudul,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: kualitasOk
                                    ? AppTheme.yakinBg
                                    : AppTheme.tidakDikenaliBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                kualitasOk ? 'Kualitas OK' : 'Cek Kualitas!',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: kualitasOk
                                      ? AppTheme.yakin
                                      : AppTheme.tidakDikenali,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Ringkasan pemeriksaan kualitas (FR-02)
                        Row(
                          children: [
                            Expanded(
                              child: _QualityChip(
                                icon: Icons.aspect_ratio_rounded,
                                label: 'Resolusi',
                                value: resOk ? 'Layak' : 'Terlalu kecil',
                                ok: resOk,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QualityChip(
                                icon: Icons.wb_sunny_rounded,
                                label: 'Kecerahan',
                                value: lightOk
                                    ? '${(brightness * 100).round()}%'
                                    : 'Terlalu gelap',
                                ok: lightOk,
                              ),
                            ),
                          ],
                        ),

                        if (!kualitasOk) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.tidakDikenaliBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppTheme.tidakDikenali,
                                  size: 19,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    usingRealPhoto
                                        ? (_pickedQuality!.warningMessage ??
                                            'Kualitas foto belum memenuhi syarat.')
                                        : (!_selected.pencahayaanMemadai
                                            ? 'Foto terlalu gelap. Pindah ke tempat lebih terang lalu foto ulang.'
                                            : 'Resolusi gambar di bawah 224 × 224 piksel. Pilih foto yang lebih jelas.'),
                                    style: const TextStyle(
                                      color: Color(0xFF991B1B),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tombol Analisis Foto Daun
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleAnalisis(context, usingRealPhoto),
                      icon: Icon(
                        kualitasOk
                            ? Icons.auto_awesome_rounded
                            : Icons.refresh_rounded,
                      ),
                      label: Text(
                        kualitasOk
                            ? 'Analisis Foto Daun'
                            : 'Ulangi / Pilih Foto Lain',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            kualitasOk ? AppTheme.primary : AppTheme.ragu,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Pemilih sampel interaktif
                  const Text(
                    'Atau Pilih Foto Sampel Uji (Blueprint)',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Termasuk kasus normal dan kasus uji validasi kualitas / ambang keyakinan.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 12),

                  GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: scenarios.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.48,
                    ),
                    itemBuilder: (context, idx) {
                      final item = scenarios[idx];
                      final isSelected =
                          !usingRealPhoto && item.id == _selected.id;

                      return GestureDetector(
                        onTap: () => setState(() {
                          _pickedBytes = null;
                          _pickedName = null;
                          _pickedQuality = null;
                          _selected = item;
                          _sumber = 'Sampel';
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.surfaceTint
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primary
                                  : AppTheme.cardBorder,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  LeafVisual(
                                    assetPath: item.assetImage,
                                    kodeKelas: item.predictedClass,
                                    size: 38,
                                    borderRadius: 11,
                                    darkFilter: !item.pencahayaanMemadai,
                                  ),
                                  const Spacer(),
                                  if (item.isEdgeCase)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: item.kualitasBaik
                                            ? AppTheme.raguBg
                                            : AppTheme.tidakDikenaliBg,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        item.kualitasBaik ? 'Uji' : 'Gagal',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: item.kualitasBaik
                                              ? const Color(0xFFB45309)
                                              : AppTheme.tidakDikenali,
                                        ),
                                      ),
                                    )
                                  else
                                    Text(
                                      formatPersen(item.confidence),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.judul,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  Text(
                                    item.subjudul,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAnalisis(BuildContext context, bool usingRealPhoto) async {
    if (usingRealPhoto) {
      final quality = _pickedQuality!;
      if (!quality.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              quality.warningMessage ?? 'Kualitas foto belum memenuhi syarat.',
            ),
            backgroundColor: AppTheme.tidakDikenali,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      await ProcessingDialog.show(
        context,
        judulSkenario: _pickedName ?? 'Foto Asli',
        durationMs: 1100,
      );
      if (!context.mounted) return;

      final result = _classifier.analyzeImage(_pickedBytes!);
      final hasilLog = widget.store.catatHasilAnalisisNyata(result);

      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HasilDiagnosisScreen(
            store: widget.store,
            logScan: hasilLog,
          ),
        ),
      );
      return;
    }

    if (!_selected.kualitasBaik) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !_selected.pencahayaanMemadai
                ? 'Kualitas foto ditolak: terlalu gelap. Pilih foto yang lebih terang.'
                : 'Kualitas foto ditolak: resolusi kurang dari 224 × 224 px.',
          ),
          backgroundColor: AppTheme.tidakDikenali,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await ProcessingDialog.show(
      context,
      judulSkenario: _selected.judul,
      durationMs: 1100,
    );

    if (!context.mounted) return;
    final hasilLog = widget.store.catatHasilScan(_selected);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HasilDiagnosisScreen(
          store: widget.store,
          logScan: hasilLog,
        ),
      ),
    );
  }
}

class _PickerActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _PickerActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: AppTheme.primary),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.heroDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QualityChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool ok;

  const _QualityChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.ok,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ok ? AppTheme.surfaceTint : AppTheme.tidakDikenaliBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: ok ? AppTheme.primary : AppTheme.tidakDikenali,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textMuted,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ok ? AppTheme.textDark : AppTheme.tidakDikenali,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerFramePainter extends CustomPainter {
  final Color color;

  _CornerFramePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 24.0;
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, len),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerFramePainter oldDelegate) =>
      oldDelegate.color != color;
}
