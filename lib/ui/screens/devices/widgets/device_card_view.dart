import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/control_screen.dart';

class DeviceCardView extends StatefulWidget {
  final SiteMasterModel site;
  final VoidCallback onEdit;
  final VoidCallback onDisable;
  final VoidCallback onDelete;

  const DeviceCardView({
    super.key,
    required this.site,
    required this.onEdit,
    required this.onDisable,
    required this.onDelete,
  });

  @override
  State<DeviceCardView> createState() => _DeviceCardViewState();
}

class _DeviceCardViewState extends State<DeviceCardView> {
  bool _pressed = false;

  SiteMasterModel get site => widget.site;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final deviceName = _value(site.siteName, 'Unknown Device');

    final panelType = _value(site.panelType, 'Unknown');

    final userId = _value(site.panelUserID, 'N/A');

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: scheme.surface,
          border: Border.all(
            color: scheme.outlineVariant.withValues(
              alpha: isDark ? 0.35 : 0.55,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) => setState(() => _pressed = false),
            onTap: () => _openControlScreen(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  _buildDeviceIcon(scheme),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deviceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          "$panelType • ID: $userId",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _smallIconButton(
                        icon: Icons.edit_rounded,
                        color: scheme.primary,
                        onTap: widget.onEdit,
                      ),
                      if (!AppUtils.isUser) ...[
                        const SizedBox(width: 6),
                        _smallIconButton(
                          icon: Icons.block_rounded,
                          color: Colors.orange,
                          onTap: widget.onDisable,
                        ),
                      ],
                      const SizedBox(width: 6),
                      _smallIconButton(
                        icon: Icons.delete_outline_rounded,
                        color: scheme.error,
                        onTap: widget.onDelete,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.15)),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }

  Widget _buildDeviceIcon(ColorScheme scheme) {
    return Container(
      height: 44,
      width: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.8),
            scheme.primaryContainer.withValues(alpha: 0.4),
          ],
        ),
      ),
      child: Icon(
        Icons.router_rounded,
        size: 20,
        color: scheme.onPrimaryContainer,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CONTROL SCREEN
  // ---------------------------------------------------------------------------

  void _openControlScreen(BuildContext context) {
    HapticFeedback.selectionClick();

    Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: ControlScreen(
          site: site,
          phoneNo: site.simNumber,
          deviceName: site.siteName,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HELPER
  // ---------------------------------------------------------------------------

  String _value(dynamic value, String fallback) {
    if (value == null) {
      return fallback;
    }

    final text = value.toString().trim();

    return text.isEmpty ? fallback : text;
  }
}
