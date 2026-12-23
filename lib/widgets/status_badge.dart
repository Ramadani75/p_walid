import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData? icon;
  final bool compact;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.bgColor,
    this.icon,
    this.compact = false,
  });

  factory StatusBadge.dariDiagnosis(StatusDiagnosis status,
      {bool compact = false}) {
    switch (status) {
      case StatusDiagnosis.yakin:
        return StatusBadge(
          label: 'Yakin',
          color: AppTheme.yakin,
          bgColor: AppTheme.yakinBg,
          icon: Icons.verified_rounded,
          compact: compact,
        );
      case StatusDiagnosis.ragu:
        return StatusBadge(
          label: 'Ragu',
          color: const Color(0xFFB45309),
          bgColor: AppTheme.raguBg,
          icon: Icons.help_outline_rounded,
          compact: compact,
        );
      case StatusDiagnosis.tidakDikenali:
        return StatusBadge(
          label: 'Tidak Dikenali',
          color: AppTheme.tidakDikenali,
          bgColor: AppTheme.tidakDikenaliBg,
          icon: Icons.error_outline_rounded,
          compact: compact,
        );
    }
  }

  factory StatusBadge.dariJenisPenanganan(JenisPenanganan jenis) {
    switch (jenis) {
      case JenisPenanganan.budidaya:
        return const StatusBadge(
          label: '1 · Budidaya',
          color: Color(0xFF047857),
          bgColor: Color(0xFFD1FAE5),
          icon: Icons.grass_rounded,
          compact: true,
        );
      case JenisPenanganan.hayati:
        return const StatusBadge(
          label: '2 · Hayati',
          color: Color(0xFF0F766E),
          bgColor: Color(0xFFCCFBF1),
          icon: Icons.biotech_rounded,
          compact: true,
        );
      case JenisPenanganan.kimiawi:
        return const StatusBadge(
          label: '3 · Kimiawi',
          color: Color(0xFFB45309),
          bgColor: Color(0xFFFEF3C7),
          icon: Icons.science_rounded,
          compact: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 13 : 15, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
