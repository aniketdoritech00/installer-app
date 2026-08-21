import 'package:di_cqur/ui/screens/penal_users/penal_user_screen.dart';
import 'package:di_cqur/utils/app_exports.dart';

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
  int get userNumber => (widget.panelId * 5) + widget.index + 1;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = _iconAccentColor(widget.index);

    final name = widget.user.name.text.trim();
    final phone = widget.user.phone.text.trim();
    final role = widget.user.userType ?? 'DISABLE';
    final group = widget.user.receiverValue;

    final isPrimary = widget.panelId == 0 && widget.index == 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      margin: EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.40),
        ),
      ),
      child: Column(
        children: [
          _buildProfileHeader(
            name: name,
            phone: phone,
            accent: accent,
            isPrimary: isPrimary,
            scheme: scheme,
          ),

          const SizedBox(height: 16),

          _buildDetailsDivider(scheme),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _buildCompactDetail(
                  icon: Icons.admin_panel_settings_outlined,
                  label: 'Role',
                  value: _roleLabel(role),
                  accent: _roleColor(role),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildCompactDetail(
                  icon: Icons.layers_outlined,
                  label: 'Group',
                  value: 'Group $group',
                  accent: accent,
                ),
              ),
            ],
          ),

          if (isPrimary) ...[
            const SizedBox(height: 12),
            _buildPrimaryBadge(scheme),
          ],
        ],
      ),
    );
  }

  Widget _buildProfileHeader({
    required String name,
    required String phone,
    required Color accent,
    required bool isPrimary,
    required ColorScheme scheme,
  }) {
    final displayName = name.isEmpty ? '' : name;

    return Row(
      children: [
        Container(
          height: 45,
          width: 45,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.18),
                accent.withValues(alpha: 0.07),
              ],
            ),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: accent.withValues(alpha: 0.18)),
          ),
          child: Icon(Icons.person_rounded, color: accent, size: 27),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'User $userNumber',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  10.horizontalSpace,
                  if (displayName.isNotEmpty)
                    Text(
                      '( $displayName )',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                ],
              ),

              if (phone.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.phone_outlined,
                      size: 13,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      phone,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.70),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        if (isPrimary)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.star_rounded, size: 17, color: scheme.primary),
          ),
      ],
    );
  }

  Widget _buildCompactDetail({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: accent),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.60),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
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

  Widget _buildDetailsDivider(ColorScheme scheme) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(
            Icons.more_horiz_rounded,
            size: 16,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryBadge(ColorScheme scheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.065),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, size: 17, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Primary panel administrator',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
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
        return 'Disable';
    }
  }

  Color _roleColor(String role) {
    final scheme = Theme.of(context).colorScheme;

    switch (role) {
      case 'ADMIN':
        return scheme.primary;
      case 'ONLY_ARM':
        return Colors.orange;
      case 'ONLY_DISARM':
        return Colors.teal;
      case 'ARM_DISARM':
        return scheme.secondary;
      case 'DISABLE':
      default:
        return scheme.onSurfaceVariant;
    }
  }

  Color _iconAccentColor(int index) {
    final scheme = Theme.of(context).colorScheme;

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
