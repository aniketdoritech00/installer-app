import 'dart:ui' as ui;
import 'package:di_cqur/core/utils/app_exports.dart';

class AddDeviceLoadingOverlay extends StatelessWidget {
  final bool isSyncing;
  final bool isEdit;

  const AddDeviceLoadingOverlay({
    super.key,
    required this.isSyncing,
    required this.isEdit,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Positioned.fill(
      child: AbsorbPointer(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: CommonContainer(
            color: Colors.black.withValues(alpha: 0.35),
            alignment: Alignment.center,
            child: CommonContainer(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 44,
                    width: 44,
                    child: CircularProgressIndicator(
                      color: scheme.primary,
                      strokeWidth: 3.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    isSyncing
                        ? 'Syncing Protection Mode...'
                        : isEdit
                        ? 'Updating Device...'
                        : 'Saving Device...',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Please wait while we process changes.',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
