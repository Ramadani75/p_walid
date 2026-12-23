import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../models/app_models.dart';

/// Hasil pemeriksaan kualitas foto asli (FR-02 Blueprint: resolusi & kecerahan).
class ImageQualityResult {
  final int widthPx;
  final int heightPx;
  final double brightness; // 0.0..1.0
  final bool isValid;
  final String? warningMessage;

  const ImageQualityResult({
    required this.widthPx,
    required this.heightPx,
    required this.brightness,
    required this.isValid,
    this.warningMessage,
  });

  bool get resolusiMemadai => widthPx >= 224 && heightPx >= 224;
  bool get pencahayaanMemadai => brightness >= 0.28;
}

/// Hasil analisis foto asli dari kamera / galeri.
class AnalysisResult {
  final int predictedClass;
  final double confidence;
  final int elapsedMs;
  final List<ClassProbability> distribution;
  final ImageQualityResult quality;

  const AnalysisResult({
    required this.predictedClass,
    required this.confidence,
    required this.elapsedMs,
    required this.distribution,
    required this.quality,
  });
}

/// Layanan validasi kualitas citra & preprocessing 224×224 px (MobileNetV2).
/// Saat file `model_padi_v1.tflite` belum tersedia di `assets/models/`,
/// klasifikasi menggunakan analisis warna piksel sementara (prototipe demo)
/// agar alur kamera/galeri asli tetap dapat diuji end-to-end.
class ImageClassifierService {
  static const int inputSize = 224;
  static const double minBrightness = 0.28;

  /// Cek kualitas foto asli (resolusi >= 224×224 dan kecerahan rata-rata).
  ImageQualityResult checkQuality(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return const ImageQualityResult(
        widthPx: 0,
        heightPx: 0,
        brightness: 0,
        isValid: false,
        warningMessage: 'Format gambar tidak dapat dibaca.',
      );
    }

    final width = decoded.width;
    final height = decoded.height;

    // Sampling piksel cepat untuk menghitung rata-rata luminansi (0..1)
    final stepX = (width / 64).ceil().clamp(1, 32);
    final stepY = (height / 64).ceil().clamp(1, 32);
    double sumLum = 0;
    int count = 0;

    for (int y = 0; y < height; y += stepY) {
      for (int x = 0; x < width; x += stepX) {
        final px = decoded.getPixel(x, y);
        final lum =
            (0.299 * px.r + 0.587 * px.g + 0.114 * px.b) / 255.0;
        sumLum += lum;
        count++;
      }
    }

    final avgBrightness = count == 0 ? 0.0 : sumLum / count;

    if (width < inputSize || height < inputSize) {
      return ImageQualityResult(
        widthPx: width,
        heightPx: height,
        brightness: avgBrightness,
        isValid: false,
        warningMessage:
            'Resolusi gambar ($width×$height px) di bawah 224 × 224 piksel. Pilih foto yang lebih jelas.',
      );
    }

    if (avgBrightness < minBrightness) {
      return ImageQualityResult(
        widthPx: width,
        heightPx: height,
        brightness: avgBrightness,
        isValid: false,
        warningMessage:
            'Foto terlalu gelap (kecerahan ${(avgBrightness * 100).round()}%). Pindah ke tempat lebih terang lalu foto ulang.',
      );
    }

    return ImageQualityResult(
      widthPx: width,
      heightPx: height,
      brightness: avgBrightness,
      isValid: true,
    );
  }

  /// Analisis foto asli dari byte gambar (kamera/galeri).
  /// Mengembalikan distribusi probabilitas 6 kelas mengikuti Tabel 9.1 Blueprint.
  AnalysisResult analyzeImage(Uint8List bytes) {
    final sw = Stopwatch()..start();
    final quality = checkQuality(bytes);
    final decoded = img.decodeImage(bytes);

    if (decoded == null || !quality.isValid) {
      sw.stop();
      return AnalysisResult(
        predictedClass: 5,
        confidence: 0.45,
        elapsedMs: sw.elapsedMilliseconds.clamp(80, 3000),
        quality: quality,
        distribution: _buildDistribution(const [0.05, 0.05, 0.05, 0.05, 0.05, 0.75]),
      );
    }

    // Resize ke 224×224 sebagaimana tahap preprocessing MobileNetV2 (Subbab 9.5)
    final resized = img.copyResize(decoded, width: inputSize, height: inputSize);

    int greenPx = 0;
    int yellowPx = 0;
    int brownPx = 0;
    int palePx = 0;
    int total = 0;

    for (int y = 0; y < inputSize; y += 2) {
      for (int x = 0; x < inputSize; x += 2) {
        final px = resized.getPixel(x, y);
        final r = px.r.toDouble();
        final g = px.g.toDouble();
        final b = px.b.toDouble();

        final isGreen = g > r * 1.08 && g > b * 1.15 && g > 55;
        final isYellow = r > 120 && g > 110 && b < 105 && (r - g).abs() < 55;
        final isBrown = r > 75 && r > g * 1.08 && g > b * 1.05 && r < 185;
        final isPale = r > 165 && g > 165 && b > 145;

        if (isGreen) {
          greenPx++;
        } else if (isYellow) {
          yellowPx++;
        } else if (isBrown) {
          brownPx++;
        } else if (isPale) {
          palePx++;
        }
        total++;
      }
    }

    final plantRatio = (greenPx + yellowPx + brownPx) / (total == 0 ? 1 : total);
    final greenRatio = greenPx / (total == 0 ? 1 : total);
    final yellowRatio = yellowPx / (total == 0 ? 1 : total);
    final brownRatio = brownPx / (total == 0 ? 1 : total);
    final paleRatio = palePx / (total == 0 ? 1 : total);

    // Skor awal heuristik sementara (digantikan TFLite saat model_padi_v1.tflite siap)
    List<double> rawScores;
    if (plantRatio < 0.16) {
      // Objek dominan bukan daun hijau/kuning
      rawScores = [0.03, 0.03, 0.04, 0.02, 0.03, 0.85];
    } else if (brownRatio > 0.12 && paleRatio > 0.06) {
      // Bercak coklat + area abu/pucat (mirip lesi belah ketupat blas)
      rawScores = [0.05, 0.81, 0.09, 0.02, 0.02, 0.01];
    } else if (brownRatio > 0.10) {
      // Dominan bintik coklat
      rawScores = [0.06, 0.14, 0.72, 0.03, 0.03, 0.02];
    } else if (yellowRatio > 0.18 && greenRatio > 0.10) {
      // Kuning jingga merata (tungro)
      rawScores = [0.11, 0.03, 0.03, 0.78, 0.03, 0.02];
    } else if (yellowRatio > 0.12 && paleRatio > 0.08) {
      // Tepi mengering kekuningan (hawar daun bakteri)
      rawScores = [0.74, 0.05, 0.04, 0.11, 0.04, 0.02];
    } else if (greenRatio > 0.35 && brownRatio < 0.06 && yellowRatio < 0.08) {
      // Hijau segar seragam (daun sehat)
      rawScores = [0.03, 0.02, 0.02, 0.02, 0.89, 0.02];
    } else {
      // Kasus transisi -> status Ragu agar pengguna foto ulang
      rawScores = [0.12, 0.19, 0.62, 0.03, 0.02, 0.02];
    }

    final distribution = _buildDistribution(rawScores);
    final top = distribution.first;
    sw.stop();

    return AnalysisResult(
      predictedClass: top.kodeKelas,
      confidence: top.probability,
      elapsedMs: sw.elapsedMilliseconds.clamp(120, 2900),
      distribution: distribution,
      quality: quality,
    );
  }

  List<ClassProbability> _buildDistribution(List<double> scores) {
    final sum = scores.fold<double>(0, (a, b) => a + b);
    final normalized =
        scores.map((s) => sum == 0 ? 0.0 : s / sum).toList();

    final list = List.generate(
      6,
      (i) => ClassProbability(
        kodeKelas: i,
        namaKelas: namaKelasStandar(i),
        probability: normalized[i],
      ),
    );
    list.sort((a, b) => b.probability.compareTo(a.probability));
    return list;
  }
}
