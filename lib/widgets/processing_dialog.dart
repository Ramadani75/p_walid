import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Dialog animasi pemrosesan model CNN MobileNetV2 (fitur Should Have Blueprint).
class ProcessingDialog extends StatefulWidget {
  final String judulSkenario;

  const ProcessingDialog({super.key, required this.judulSkenario});

  static Future<void> show(
    BuildContext context, {
    required String judulSkenario,
    required int durationMs,
  }) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppTheme.heroDeep.withValues(alpha: 0.55),
      builder: (_) => ProcessingDialog(judulSkenario: judulSkenario),
    );
    await Future<void>.delayed(Duration(milliseconds: durationMs));
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  State<ProcessingDialog> createState() => _ProcessingDialogState();
}

class _ProcessingDialogState extends State<ProcessingDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RotationTransition(
              turns: _controller,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const SweepGradient(
                    colors: [
                      AppTheme.heroTop,
                      AppTheme.primary,
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.biotech_rounded,
                      color: AppTheme.primary,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Menganalisis Daun Padi...',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Sampel: ${widget.judulSkenario}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PipelineRow(label: 'Normalisasi citra 224 × 224 px'),
                  SizedBox(height: 6),
                  _PipelineRow(label: 'Inferensi MobileNetV2 (offline)'),
                  SizedBox(height: 6),
                  _PipelineRow(label: 'Evaluasi ambang keyakinan'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PipelineRow extends StatelessWidget {
  final String label;

  const _PipelineRow({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 16,
          color: AppTheme.yakin,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
        ),
      ],
    );
  }
}
