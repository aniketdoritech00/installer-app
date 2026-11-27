import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/panel_users/models/user_form_model.dart';

class AddUserWidget extends StatefulWidget {
  final int index;
  final UserFormModel user;
  final int panelId;

  const AddUserWidget({
    super.key,
    required this.index,
    required this.user,
    required this.panelId,
  });

  @override
  State<AddUserWidget> createState() => _AddUserWidgetState();
}

class _AddUserWidgetState extends State<AddUserWidget> {
  static const List<String> userRoles = [
    'DISABLE',
    'ADMIN',
    'ONLY_ARM',
    'ONLY_DISARM',
    'ARM_DISARM',
  ];

  static const List<int> numberOptions = [0, 1, 2, 3, 4, 5];

  int get userNumber => (widget.panelId * 5) + widget.index;

  bool get isPrimary => widget.panelId == 0 && widget.index == 0;

  Color _accentColor() {
    final scheme = Theme.of(context).colorScheme;

    final accents = [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      Colors.orange,
      Colors.teal,
    ];

    return accents[widget.index % accents.length];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = _accentColor();

    return CommonContainer(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: accent.withValues(alpha: 0.05),
          highlightColor: accent.withValues(alpha: 0.03),
        ),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          leading: _buildAvatar(accent),
          title: _buildTitle(scheme),
          subtitle: _buildSubtitle(scheme),
          trailing: _buildExpandIcon(accent),
          children: [
            _buildDivider(scheme),
            const SizedBox(height: 14),
            _buildNameField(accent),
            const SizedBox(height: 12),
            _buildPhoneField(accent),
            const SizedBox(height: 12),
            _buildRoleDropdown(accent),
            const SizedBox(height: 12),
            _buildGroupDropdown(accent),
          ],
        ),
      ),
    );
  }

  Widget _buildTitle(ColorScheme scheme) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'User $userNumber',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (isPrimary) ...[
          const SizedBox(width: 8),
          _buildPrimaryBadge(scheme),
        ],
      ],
    );
  }

  Widget _buildSubtitle(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.user.name,
        builder: (_, value, _) {
          final name = value.text.trim();

          return Text(
            name.isEmpty ? 'Add user details' : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.70),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpandIcon(Color accent) {
    return CommonContainer(
      height: 34,
      width: 34,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.keyboard_arrow_down_rounded, color: accent, size: 20),
    );
  }

  Widget _buildAvatar(Color accent) {
    return CommonContainer(
      height: 46,
      width: 46,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.16),
            accent.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Icon(_userIcon(), color: accent, size: 22),
    );
  }

  IconData _userIcon() {
    const icons = [
      Icons.person_outline_rounded,
      Icons.person_2_outlined,
      Icons.person_3_outlined,
      Icons.person_4_outlined,
      Icons.person_outline_rounded,
    ];

    return icons[widget.index % icons.length];
  }

  Widget _buildDivider(ColorScheme scheme) {
    return CommonContainer(
      height: 1,
      color: scheme.outlineVariant.withValues(alpha: 0.45),
    );
  }

  Widget _buildNameField(Color accent) {
    return TextField(
      controller: widget.user.name,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.next,
      decoration: _inputDecoration(
        label: 'Full Name',
        hint: 'Enter full name',
        icon: Icons.person_outline_rounded,
        accent: accent,
      ),
    );
  }

  Widget _buildPhoneField(Color accent) {
    return TextField(
      controller: widget.user.phone,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      maxLength: 10,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _inputDecoration(
        label: 'Phone Number',
        hint: '10 digit mobile number',
        icon: Icons.phone_android_rounded,
        accent: accent,
      ).copyWith(counterText: ''),
    );
  }

  Widget _buildRoleDropdown(Color accent) {
    final scheme = Theme.of(context).colorScheme;

    return DropdownButtonFormField<String>(
      initialValue: userRoles.contains(widget.user.userType)
          ? widget.user.userType
          : null,
      isExpanded: true,
      decoration: _inputDecoration(
        label: 'User Role',
        hint: 'Select user role',
        icon: Icons.admin_panel_settings_outlined,
        accent: accent,
      ),
      dropdownColor: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      icon: Icon(Icons.keyboard_arrow_down_rounded, color: accent),
      items: userRoles.map((role) {
        return DropdownMenuItem<String>(
          value: role,
          child: Row(
            children: [
              Icon(_roleIcon(role), size: 19, color: _roleColor(role)),
              const SizedBox(width: 10),
              Text(
                _roleLabel(role),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null) return;

        setState(() {
          widget.user.userType = value;
          widget.user.senderValue = userRoles.indexOf(value);
        });
      },
    );
  }

  Widget _buildGroupDropdown(Color accent) {
    return DropdownButtonFormField<int>(
      initialValue: numberOptions.contains(widget.user.receiverValue)
          ? widget.user.receiverValue
          : 0,
      isExpanded: true,
      decoration: _inputDecoration(
        label: 'Selection Level',
        hint: 'Select group',
        icon: Icons.layers_outlined,
        accent: accent,
      ),
      dropdownColor: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      icon: Icon(Icons.keyboard_arrow_down_rounded, color: accent),
      items: numberOptions.map((value) {
        return DropdownMenuItem<int>(
          value: value,
          child: Row(
            children: [
              Icon(Icons.layers_outlined, size: 18, color: accent),
              const SizedBox(width: 10),
              Text(
                'Group $value',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null) return;

        setState(() {
          widget.user.receiverValue = value;
        });
      },
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    required Color accent,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 4, right: 8),
        child: Icon(
          icon,
          size: 20,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
        ),
      ),
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.28),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      labelStyle: TextStyle(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: TextStyle(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.42),
        fontSize: 13,
      ),
    );
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'ADMIN':
        return Icons.admin_panel_settings_outlined;
      case 'ONLY_ARM':
        return Icons.lock_outline_rounded;
      case 'ONLY_DISARM':
        return Icons.lock_open_outlined;
      case 'ARM_DISARM':
        return Icons.security_rounded;
      default:
        return Icons.block_outlined;
    }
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
      default:
        return scheme.onSurfaceVariant;
    }
  }

  Widget _buildPrimaryBadge(ColorScheme scheme) {
    return CommonContainer(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
      ),
      child: Icon(Icons.verified_rounded, size: 16, color: scheme.primary),
    );
  }
}
