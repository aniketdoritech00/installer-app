import 'dart:ui';
import 'package:di_cqur/core/utils/app_exports.dart';

class PenalUserBottomActionWidget extends StatelessWidget {
  final int userCount;
  final int maxUsers;
  final VoidCallback onSave;
  final bool isSaving;

  const PenalUserBottomActionWidget({
    super.key,
    required this.userCount,
    required this.maxUsers,
    required this.onSave,
    this.isSaving = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      left: 12,
      right: 12,
      bottom: 12,
      child: SafeArea(
        top: false,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: CommonContainer(
              height: 74,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: isDark ? 0.72 : 0.78),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: scheme.onSurface.withValues(
                    alpha: isDark ? 0.10 : 0.08,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withValues(
                      alpha: isDark ? 0.22 : 0.10,
                    ),
                    blurRadius: 24,
                    spreadRadius: -4,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CommonContainer(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CommonContainer(
                          height: 34,
                          width: 34,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.people_alt_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                        ),
                        8.horizontalSpace,
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$userCount/$maxUsers',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                              ),
                            ),
                            Text(
                              'Users',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: 0.65,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  12.horizontalSpace,
                  Expanded(
                    child: CommandGlassButton(
                      label: 'Save Users',
                      icon: Icons.check_rounded,
                      onPressed: onSave,
                      loading: isSaving,
                      expanded: true,
                      size: GlassButtonSize.medium,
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
