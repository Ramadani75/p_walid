import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Menampilkan aset foto daun / ilustrasi 3D dengan fallback visual bersih
/// jika file gambar belum tersedia atau untuk kelas penolakan ("Bukan Daun").
class LeafVisual extends StatelessWidget {
  final String? assetPath;
  final int? kodeKelas;
  final double size;
  final double borderRadius;
  final bool darkFilter;

  const LeafVisual({
    super.key,
    this.assetPath,
    this.kodeKelas,
    this.size = 64,
    this.borderRadius = 18,
    this.darkFilter = false,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = _buildFallback();

    if (assetPath == null || assetPath!.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(width: size, height: size, child: fallback),
      );
    }

    Widget img = Image.asset(
      assetPath!,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );

    if (darkFilter) {
      img = ColorFiltered(
        colorFilter: ColorFilter.mode(
          Colors.black.withValues(alpha: 0.65),
          BlendMode.darken,
        ),
        child: img,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(width: size, height: size, child: img),
    );
  }

  Widget _buildFallback() {
    Color c1 = AppTheme.heroTop;
    Color c2 = AppTheme.heroBottom;
    IconData icon = Icons.eco_rounded;

    switch (kodeKelas) {
      case 0:
        c1 = const Color(0xFFFBBF24);
        c2 = const Color(0xFF0F766E);
        icon = Icons.water_drop_rounded;
        break;
      case 1:
        c1 = const Color(0xFFFB923C);
        c2 = const Color(0xFFB45309);
        icon = Icons.grain_rounded;
        break;
      case 2:
        c1 = const Color(0xFFD97706);
        c2 = const Color(0xFF78350F);
        icon = Icons.blur_circular_rounded;
        break;
      case 3:
        c1 = const Color(0xFFFACC15);
        c2 = const Color(0xFFCA8A04);
        icon = Icons.wb_sunny_rounded;
        break;
      case 4:
        c1 = const Color(0xFF34D399);
        c2 = const Color(0xFF047857);
        icon = Icons.eco_rounded;
        break;
      case 5:
        c1 = const Color(0xFF94A3B8);
        c2 = const Color(0xFF475569);
        icon = Icons.no_photography_rounded;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          color: Colors.white,
          size: size * 0.48,
        ),
      ),
    );
  }
}
