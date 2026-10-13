import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/panel_users/screens/penal_user_screen.dart';

class ShowUserDetails extends StatefulWidget {
  final UserFormModel user;
  final int index;
  final int panelId;

  const ShowUserDetails({
    super.key,
    required this.index,
    required this.user,
    required this.panelId,
  });

  @override
  State<ShowUserDetails> createState() => _ShowUserDetailsState();
}

class _ShowUserDetailsState extends State<ShowUserDetails> {
  int get userNumber => (widget.panelId * 5) + widget.index;
  bool get isPrimary => widget.panelId == 0 && widget.index == 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = _iconAccentColor(scheme, widget.index);

    final name = widget.user.name.text.trim();
    final phone = widget.user.phone.text.trim();
    final role = widget.user.userType ?? 'DISABLE';
    final group = widget.user.receiverValue;
    final isDisabled = role == 'DISABLE';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPrimary
              ? scheme.primary.commonOpacity(0.32)
              : scheme.outlineVariant.commonOpacity(0.35),
          width: isPrimary ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isPrimary ? scheme.primary : scheme.shadow).commonOpacity(
              0.04,
            ),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfileHeader(
            name: name,
            phone: phone,
            role: role,
            accent: accent,
            isPrimary: isPrimary,
            scheme: scheme,
          ),
          14.verticalSpace,
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.commonOpacity(0.25),
          ),
          12.verticalSpace,
          Row(
            children: [
              Expanded(
                child: _buildBentoDetail(
                  icon: _roleIcon(role),
                  category: 'PERMISSION',
                  value: _roleLabel(role),
                  accent: _roleColor(role, scheme),
                  scheme: scheme,
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: _buildBentoDetail(
                  icon: Icons.layers_rounded,
                  category: 'SELECTION LEVEL',
                  value: 'Group $group',
                  accent: accent,
                  scheme: scheme,
                ),
              ),
            ],
          ),
          if (isPrimary) ...[
            12.verticalSpace,
            _buildPrimaryBadge(scheme),
          ] else if (isDisabled) ...[
            12.verticalSpace,
            _buildDisabledNotice(scheme),
          ],
        ],
      ),
    );
  }

  Widget _buildProfileHeader({
    required String name,
    required String phone,
    required String role,
    required Color accent,
    required bool isPrimary,
    required ColorScheme scheme,
  }) {
    final initials = _getInitials(name);
    final hasName = name.isNotEmpty;
    final isDisabled = role == 'DISABLE';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Modern Layered Avatar
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.commonOpacity(0.20),
                    accent.commonOpacity(0.06),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: accent.commonOpacity(0.25),
                  width: 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: initials.isNotEmpty
                  ? Text(
                      initials,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        letterSpacing: -0.5,
                      ),
                    )
                  : Icon(Icons.person_rounded, color: accent, size: 26),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDisabled
                      ? scheme.onSurfaceVariant.commonOpacity(0.5)
                      : (isPrimary ? Colors.amber.shade700 : Colors.teal),
                  border: Border.all(color: scheme.surface, width: 2),
                ),
              ),
            ),
          ],
        ),
        12.horizontalSpace,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      hasName ? name : 'User $userNumber',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              4.verticalSpace,
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accent.commonOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '#$userNumber',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                  8.horizontalSpace,
                  if (phone.isNotEmpty)
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: phone));
                          context.showSuccess('Copied: $phone');
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.phone_rounded,
                              size: 13,
                              color: scheme.onSurfaceVariant.commonOpacity(0.7),
                            ),
                            4.horizontalSpace,
                            Flexible(
                              child: Text(
                                phone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Text(
                      'No phone linked',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                        color: scheme.onSurfaceVariant.commonOpacity(0.55),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        8.horizontalSpace,

        // Status Pill Badge
        if (isPrimary)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
            decoration: BoxDecoration(
              color: scheme.primary.commonOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: scheme.primary.commonOpacity(0.24),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.stars_rounded, size: 14, color: scheme.primary),
                4.horizontalSpace,
                Text(
                  'PRIMARY',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: isDisabled
                  ? scheme.surfaceContainerHighest.commonOpacity(0.5)
                  : Colors.teal.commonOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDisabled
                    ? scheme.outlineVariant.commonOpacity(0.3)
                    : Colors.teal.commonOpacity(0.25),
                width: 1,
              ),
            ),
            child: Text(
              isDisabled
                  ? 'DISABLED'
                  : userNumber == 9
                  ? 'INSTALLER'
                  : 'ACTIVE',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: isDisabled
                    ? scheme.onSurfaceVariant.commonOpacity(0.7)
                    : Colors.teal.shade700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBentoDetail({
    required IconData icon,
    required String category,
    required String value,
    required Color accent,
    required ColorScheme scheme,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.commonOpacity(0.3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.commonOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: accent.commonOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          10.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: scheme.onSurfaceVariant.commonOpacity(0.65),
                  ),
                ),
                2.verticalSpace,
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryBadge(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.primary.commonOpacity(0.07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: scheme.primary.commonOpacity(0.14), width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_rounded, size: 16, color: scheme.primary),
          8.horizontalSpace,
          Expanded(
            child: Text(
              'Primary administrator with root panel privileges',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisabledNotice(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.commonOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.commonOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 15,
            color: scheme.onSurfaceVariant.commonOpacity(0.7),
          ),
          8.horizontalSpace,
          Expanded(
            child: Text(
              'This user account is currently inactive on the panel',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant.commonOpacity(0.75),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return '';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'ADMIN':
        return 'Admin';
      case 'ONLY_ARM':
        return 'Only Arm';
      case 'ONLY_DISARM':
        return 'Only Disarm';
      case 'ARM_DISARM':
        return 'Arm + Disarm';
      case 'DISABLE':
      default:
        return 'Disabled';
    }
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'ADMIN':
        return Icons.admin_panel_settings_rounded;
      case 'ONLY_ARM':
        return Icons.lock_outline_rounded;
      case 'ONLY_DISARM':
        return Icons.lock_open_rounded;
      case 'ARM_DISARM':
        return Icons.sync_lock_rounded;
      case 'DISABLE':
      default:
        return Icons.block_rounded;
    }
  }

  Color _roleColor(String role, ColorScheme scheme) {
    switch (role) {
      case 'ADMIN':
        return scheme.primary;
      case 'ONLY_ARM':
        return Colors.orange.shade700;
      case 'ONLY_DISARM':
        return Colors.teal;
      case 'ARM_DISARM':
        return scheme.secondary;
      case 'DISABLE':
      default:
        return scheme.onSurfaceVariant.commonOpacity(0.75);
    }
  }

  Color _iconAccentColor(ColorScheme scheme, int index) {
    final accents = [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      Colors.orange,
      Colors.teal,
    ];

    return accents[index % accents.length];
  }
}
