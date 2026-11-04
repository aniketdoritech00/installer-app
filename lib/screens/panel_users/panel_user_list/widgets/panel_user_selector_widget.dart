import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';

class PanelUserSelectorWidget extends StatelessWidget {
  final int selectedUser;
  final ValueChanged<int> onUserChanged;
  final VoidCallback onFetch;

  const PanelUserSelectorWidget({
    super.key,
    required this.selectedUser,
    required this.onUserChanged,
    required this.onFetch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocBuilder<CommandCubit, CommandState>(
      builder: (context, commandState) {
        final activeCommand = commandState.activeCommand;
        final bool isCommandActive =
            commandState.isLoading ||
            (activeCommand != null &&
                (activeCommand.status == CommandStatus.waiting ||
                    activeCommand.status == CommandStatus.queued));

        final bool isFetchCommand =
            activeCommand != null &&
            (activeCommand.command.toUpperCase().startsWith('TEST USP') ||
                activeCommand.command.toUpperCase().startsWith('TESTUSP'));
        final bool isFetchLoading = isCommandActive && isFetchCommand;

        return CommonContainer(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colors.outlineVariant.commonOpacity(0.55),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.person_search_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
                  8.horizontalSpace,
                  Text(
                    "Select User",
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "User ${selectedUser.toString().padLeft(2, '0')}",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
              12.verticalSpace,
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: CommonContainer(
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest.commonOpacity(
                          isCommandActive ? 0.18 : 0.35,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colors.outline.commonOpacity(
                            isCommandActive ? 0.08 : 0.15,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: selectedUser,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          borderRadius: BorderRadius.circular(16),
                          items: List.generate(46, (index) {
                            final padded = index.toString().padLeft(2, '0');
                            return DropdownMenuItem(
                              value: index,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: colors.primaryContainer,
                                    child: Text(
                                      padded,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: colors.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                  10.horizontalSpace,
                                  Text(
                                    "Panel User $padded",
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          onChanged: isCommandActive
                              ? null
                              : (value) {
                                  if (value != null) {
                                    onUserChanged(value);
                                  }
                                },
                        ),
                      ),
                    ),
                  ),
                  10.horizontalSpace,
                  Expanded(
                    flex: 3,
                    child: CommandGlassButton(
                      label: 'Fetch',
                      icon: Icons.cloud_download_rounded,
                      size: GlassButtonSize.medium,
                      borderRadius: BorderRadius.circular(16),
                      padding: EdgeInsets.zero,
                      loading: isFetchLoading,
                      onPressed: isCommandActive ? null : onFetch,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
