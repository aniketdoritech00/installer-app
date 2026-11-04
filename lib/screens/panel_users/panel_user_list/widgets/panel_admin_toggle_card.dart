import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';

class PanelAdminToggleCard extends StatelessWidget {
  final PanelUserModel? adminUser;
  final bool isAdminActive;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onEdit;

  const PanelAdminToggleCard({
    super.key,
    required this.adminUser,
    required this.isAdminActive,
    required this.onToggle,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<CommandCubit, CommandState>(
      builder: (context, commandState) {
        final activeCommand = commandState.activeCommand;
        final bool isCommandActive =
            commandState.isLoading ||
            (activeCommand != null &&
                (activeCommand.status == CommandStatus.waiting ||
                    activeCommand.status == CommandStatus.queued));

        return CommonContainer(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isAdminActive
                  ? const Color(0xFF10B981).commonOpacity(0.4)
                  : colors.outlineVariant.commonOpacity(0.55),
              width: isAdminActive ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isAdminActive
                    ? const Color(0xFF10B981).commonOpacity(0.08)
                    : Colors.black.commonOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              CommonContainer(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isAdminActive
                      ? const Color(0xFF10B981).commonOpacity(0.14)
                      : colors.surfaceContainerHighest.commonOpacity(0.5),
                ),
                child: Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 22,
                  color: isAdminActive
                      ? const Color(0xFF10B981)
                      : colors.onSurfaceVariant,
                ),
              ),
              12.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Installer User",
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1,
                          ),
                        ),
                        if (isAdminActive) ...[
                          6.horizontalSpace,
                          CommonContainer(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF10B981,
                              ).commonOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              "ACTIVE",
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF10B981),
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    2.verticalSpace,
                    Text(
                      isAdminActive
                          ? "${adminUser?.name ?? 'Installer'} • ${adminUser?.phoneNo ?? ''}"
                          : "Slot 09 • Disabled",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isAdminActive
                            ? (isDark ? Colors.white70 : Colors.black87)
                            : colors.onSurfaceVariant,
                        fontWeight: isAdminActive
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isAdminActive && onEdit != null) ...[
                IconButton(
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: colors.primary,
                  ),
                  tooltip: "Edit Installer",
                  onPressed: isCommandActive ? null : onEdit,
                ),
              ],
              AppToggleSwitch(
                value: isAdminActive,
                activeColor: const Color(0xFF10B981),
                isDisabled: isCommandActive,
                onChanged: onToggle,
              ),
            ],
          ),
        );
      },
    );
  }
}
