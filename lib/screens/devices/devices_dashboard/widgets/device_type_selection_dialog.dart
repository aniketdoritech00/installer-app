import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';

class DeviceTypeSelectionDialog extends StatefulWidget {
  const DeviceTypeSelectionDialog({super.key});

  static Future<String?> show(BuildContext context) {
    return CustomBottomSheet.show<String>(
      context: context,
      child: const DeviceTypeSelectionDialog(),
    );
  }

  @override
  State<DeviceTypeSelectionDialog> createState() =>
      _DeviceTypeSelectionDialogState();
}

class _DeviceTypeSelectionDialogState extends State<DeviceTypeSelectionDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  String? _selectedType;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
        );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleSelect(String type) async {
    HapticFeedback.mediumImpact();
    _selectedType = type;
    setState(() {});
    await Future.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;
    Navigator.pop(context, type);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CommonContainer(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.primary.commonOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.admin_panel_settings_rounded,
                    color: colors.primary,
                    size: 24,
                  ),
                ),
                14.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Panel Type',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: colors.onSurface,
                          letterSpacing: -0.3,
                        ),
                      ),
                      3.verticalSpace,
                      Text(
                        'Choose the type of panel you want to configure',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            22.verticalSpace,
            _buildOptionCard(
              title: 'Fire Guard',
              tag: 'Fire Panel',
              subtitle: 'Fire & emergency monitoring panel',
              image: AppAssets.fireNgLogo,
              gradientColors: [
                const Color(0xFFFF5252),
                const Color(0xFFFF7043),
              ],
              tagBgColor: Colors.deepOrange.commonOpacity(0.12),
              tagTextColor: Colors.deepOrange,
              isSelected: _selectedType == 'Fire Guard',
              onTap: () => _handleSelect('Fire Guard'),
            ),
            14.verticalSpace,
            _buildOptionCard(
              title: 'Guard NG',
              tag: 'Security Panel',
              subtitle: 'Security & intrusion control panel',
              image: AppAssets.guardNgLogo,
              gradientColors: [
                colors.primary,
                colors.primary.commonOpacity(0.8),
              ],
              tagBgColor: colors.primary.commonOpacity(0.12),
              tagTextColor: colors.primary,
              isSelected: _selectedType == 'Guard NG',
              onTap: () => _handleSelect('Guard NG'),
            ),
            12.verticalSpace,
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required String title,
    required String tag,
    required String subtitle,
    required String image,
    required List<Color> gradientColors,
    required Color tagBgColor,
    required Color tagTextColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: isSelected
            ? colors.primary.commonOpacity(0.1)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isSelected
              ? colors.primary
              : colors.outlineVariant.commonOpacity(0.35),
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: colors.primary.commonOpacity(0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: colors.shadow.commonOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          splashColor: colors.primary.commonOpacity(0.12),
          highlightColor: colors.primary.commonOpacity(0.06),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                CustomImageLoadWidget(width: 52, height: 52, imageUrl: image),
                16.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: colors.onSurface,
                              letterSpacing: -0.2,
                            ),
                          ),
                          8.horizontalSpace,
                          CommonContainer(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: tagBgColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: tagTextColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      4.verticalSpace,
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.onSurfaceVariant,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                10.horizontalSpace,
                CommonContainer(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.primary
                        : colors.surfaceContainerHighest.commonOpacity(0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSelected
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    color: isSelected
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
