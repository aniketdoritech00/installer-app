import 'dart:ui';

import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/ui_extensions.dart';
import 'package:di_cqur/data/models/settings_model/zone_status_check.dart';

Future<bool?> showAppConfirmationDialog({
  required BuildContext context,
  String title = 'Confirmation',
  String message = 'Are you sure you want to proceed?',
  String cancelText = 'Cancel',
  String okText = 'Confirm',
  IconData? icon = Icons.help_outline_rounded,
  Color? primaryColor,
  bool showCancelButton = true,
  bool barrierDismissible = true,
  TextAlign messageAlign = TextAlign.center,
}) {
  final scheme = Theme.of(context).colorScheme;
  final color = primaryColor ?? scheme.primary;

  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Confirmation Dialog',
    barrierColor: Colors.black.commonOpacity(0.4),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _ConfirmationDialog(
        title: title,
        message: message,
        okText: okText,
        cancelText: cancelText,
        icon: icon,
        color: color,
        showCancelButton: showCancelButton,
        barrierDismissible: barrierDismissible,
        messageAlign: messageAlign,
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );

      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(curve),
          child: child,
        ),
      );
    },
  );
}

class _ConfirmationDialog extends StatefulWidget {
  final String title;
  final String message;
  final String okText;
  final String cancelText;
  final IconData? icon;
  final Color color;
  final bool showCancelButton;
  final bool barrierDismissible;
  final TextAlign messageAlign;

  const _ConfirmationDialog({
    required this.title,
    required this.message,
    required this.okText,
    required this.cancelText,
    required this.icon,
    required this.color,
    required this.showCancelButton,
    required this.barrierDismissible,
    required this.messageAlign,
  });

  @override
  State<_ConfirmationDialog> createState() => _ConfirmationDialogState();
}

class _ConfirmationDialogState extends State<_ConfirmationDialog> {
  late bool _allowPop;

  @override
  void initState() {
    super.initState();
    _allowPop = widget.barrierDismissible;
  }

  void _handlePop(bool result) {
    if (!mounted) return;
    setState(() {
      _allowPop = true;
    });
    Navigator.of(context, rootNavigator: true).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // Block hardware Back button if barrierDismissible is false
      },
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                padding: const EdgeInsets.fromLTRB(24, 24, 20, 16),
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.surface.commonOpacity(0.88)
                      : Colors.white.commonOpacity(0.94),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.commonOpacity(0.1)
                        : scheme.outlineVariant.commonOpacity(0.3),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: widget.messageAlign == TextAlign.center
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      if (widget.icon != null) ...[
                        Align(
                          alignment: Alignment.center,
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: widget.color.commonOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              widget.icon,
                              size: 28,
                              color: widget.color,
                            ),
                          ),
                        ),
                        18.verticalSpace,
                      ],
                      Align(
                        alignment: Alignment.center,
                        child: Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      12.verticalSpace,
                      Text(
                        widget.message,
                        textAlign: widget.messageAlign,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                          fontSize: 14,
                        ),
                      ),
                      24.verticalSpace,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (widget.showCancelButton) ...[
                            _CompactButton(
                              text: widget.cancelText,
                              onPressed: () => _handlePop(false),
                              color: scheme.onSurfaceVariant,
                            ),
                            8.horizontalSpace,
                          ],
                          _CompactButton(
                            text: widget.okText,
                            onPressed: () => _handlePop(true),
                            color: widget.color,
                            isPrimary: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color color;
  final bool isPrimary;

  const _CompactButton({
    required this.text,
    required this.onPressed,
    required this.color,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isPrimary ? color.commonOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isPrimary ? color.commonOpacity(0.2) : Colors.transparent,
            width: 0.5,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

Future<List<ZoneSetting>?> showZoneSettingBottomSheet({
  required BuildContext context,
  required String phoneNo,
  required List<ZoneSetting> zones,
}) {
  final localZones = zones
      .map(
        (zone) => ZoneSetting(
          index: zone.index,
          name: zone.name,
          enabled: zone.enabled,
          simNumber: phoneNo,
        ),
      )
      .toList();

  return showModalBottomSheet<List<ZoneSetting>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;

      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: colors.outlineVariant.commonOpacity(0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Zone Settings',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: colors.onSurface,
                            ),
                          ),

                          3.verticalSpace,

                          Text(
                            'Configure your device zones',
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),

                12.verticalSpace,
                if (localZones.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.grid_view_rounded,
                          size: 42,
                          color: colors.onSurfaceVariant.commonOpacity(0.5),
                        ),

                        12.verticalSpace,

                        Text(
                          'No zones available',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),

                        4.verticalSpace,

                        Text(
                          'There are no zones configured for this device.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: localZones.length,
                      separatorBuilder: (_, __) =>
                          context.divider(indent: 56, opacity: 0.3),
                      itemBuilder: (context, index) {
                        final zone = localZones[index];

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 3,
                          ),
                          leading: Container(
                            width: 42,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.primary.commonOpacity(0.10),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              zone.index.toString(),
                              style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Text(
                            zone.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            zone.enabled ? 'Zone enabled' : 'Zone disabled',
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          trailing: Switch.adaptive(
                            value: zone.enabled,
                            activeThumbColor: colors.primary,
                            onChanged: (value) {
                              setModalState(() {
                                zone.enabled = value;
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                16.verticalSpace,
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    12.horizontalSpace,
                    Expanded(
                      child: AppButton(
                        text: 'Save Changes',
                        height: 48,
                        borderRadius: 13,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        onPressed: () {
                          Navigator.pop(context, localZones);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    },
  );
}
