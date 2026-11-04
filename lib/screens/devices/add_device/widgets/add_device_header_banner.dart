import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';

class AddDeviceHeaderBanner extends StatelessWidget {
  final bool isEdit;
  final String panelTypeLabel;

  const AddDeviceHeaderBanner({
    super.key,
    required this.isEdit,
    required this.panelTypeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    safePrint('device type => $panelTypeLabel');

    return CommonContainer(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.surfaceContainerHigh,
            scheme.primaryContainer.withValues(alpha: 0.25),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CustomImageLoadWidget(
            imageUrl: AppUtils.deviceLogo(panelTypeLabel),
            height: 40,
            fit: BoxFit.cover,
          ),
          10.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isEdit ? 'Update Configuration' : 'Register New Device',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    CommonContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isEdit
                            ? Colors.amber.shade700.withValues(alpha: 0.15)
                            : scheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isEdit ? 'EDIT' : 'NEW',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isEdit
                              ? Colors.amber.shade900
                              : scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                3.verticalSpace,
                Text(
                  isEdit
                      ? 'Modify settings and submit changes to your device.'
                      : 'Fill in parameters to sync panel with cloud.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.25,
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
