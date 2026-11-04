import 'package:di_cqur/core/utils/app_exports.dart';

class DialSettingCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final int currentValue;
  final List<int> presetValues;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<int> onSelectPreset;
  final bool isEditEnabled;
  final String unitText;

  const DialSettingCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.currentValue,
    required this.presetValues,
    required this.onDecrement,
    required this.onIncrement,
    required this.onSelectPreset,
    this.isEditEnabled = true,
    this.unitText = "attempts",
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CommonContainer(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CommonContainer(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.commonOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              12.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: colors.onSurface,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          20.verticalSpace,

          // Stepper Controls
          CommonContainer(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.commonOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.outlineVariant.commonOpacity(0.2),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isEditEnabled)
                  _buildStepperButton(
                  icon: Icons.remove_rounded,
                  color: accentColor,
                  enabled: currentValue > 0,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onDecrement();
                  },
                ),
                Column(
                  children: [
                    Text(
                      "$currentValue",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: colors.onSurface,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      currentValue == 1 ? (unitText == "attempts" ? "attempt" : unitText) : unitText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (isEditEnabled)
                  _buildStepperButton(
                  icon: Icons.add_rounded,
                  color: accentColor,
                  enabled: currentValue < 9,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onIncrement();
                  },
                ),
              ],
            ),
          ),

          if (isEditEnabled) ...[
            16.verticalSpace,

            // Quick Selection Chips
            Row(
            children: [
              Text(
                "Quick Select:",
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurfaceVariant,
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: presetValues.map((val) {
                    final isSelected = currentValue == val;
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelectPreset(val);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? accentColor
                              : colors.surfaceContainerHighest.commonOpacity(0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? accentColor
                                : colors.outlineVariant.commonOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          "$val",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : colors.onSurface,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          ]
        ],
      ),
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required Color color,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled
          ? color.commonOpacity(0.12)
          : Colors.grey.commonOpacity(0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(
            icon,
            color: enabled ? color : Colors.grey.shade400,
            size: 24,
          ),
        ),
      ),
    );
  }
}
