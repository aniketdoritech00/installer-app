import 'package:di_cqur/core/constants/dropdowns_list.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/panel_users/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/panel_users/screens/penal_user_screen.dart';
import 'package:di_cqur/screens/panel_users/widgets/panel_admin_toggle_card.dart';
import 'package:di_cqur/screens/panel_users/widgets/panel_group_view.dart';
import 'package:di_cqur/screens/panel_users/widgets/panel_user_selector_widget.dart';
import 'package:di_cqur/screens/panel_users/widgets/set_admin_bottom_sheet.dart';

export 'package:di_cqur/screens/panel_users/services/panel_user_update_service.dart';

class ShowPanelUserList extends StatefulWidget {
  final ScreenArgs args;

  ShowPanelUserList({
    super.key,
    ScreenArgs? args,
    String? simNumber,
    String? siteName,
  }) : args = args ?? ScreenArgs(simNumber: simNumber, siteName: siteName);

  String get simNumber => args.effectiveSimNumber;
  String get siteName => args.effectiveSiteName;

  @override
  State<ShowPanelUserList> createState() => _ShowPanelUserListState();
}

class _ShowPanelUserListState extends State<ShowPanelUserList>
    with WidgetsBindingObserver {
  int _selectedUser = 0;

  PanelUserCubit get cubit => context.read<PanelUserCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    cubit.loadUsers(widget.simNumber);
    cubit.loadUpdatedGroups(widget.simNumber);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint(
        "🚀 [ShowPanelUserList] Resumed - Refreshing updates from Cubit",
      );
      cubit.loadUsers(widget.simNumber);
      cubit.loadUpdatedGroups(widget.simNumber);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _showFetchDialog({
    required bool fetchAll,
    int panelId = 0,
  }) async {
    final commandCubit = context.read<CommandCubit>();
    final activeCommand = commandCubit.state.activeCommand;
    final isCommandActive =
        commandCubit.state.isLoading ||
        (activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued));

    if (isCommandActive) {
      context.showError('A command is already in progress');
      return;
    }

    final panelType = (widget.args.site?.panelType ?? '').toLowerCase();
    final isGsm = panelType.contains('gsm') ||
        (panelType.contains('guard') &&
            !panelType.contains('ip') &&
            !panelType.contains('fire'));
    final displayId =
        isGsm ? panelId.toString() : panelId.toString().padLeft(2, '0');
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: fetchAll ? "Fetch All Users" : "Fetch User $displayId",
      message: fetchAll
          ? "This will retrieve all users from the panel. This will send multiple SMS messages."
          : "Retrieve Panel User $displayId from the panel? This will send an SMS to the device.",
      okText: fetchAll ? "Fetch All" : "Fetch Now",
      icon: Icons.cloud_download_rounded,
    );

    if (confirmed != true || !mounted) return;

    final targetSiteId = widget.args.siteId ?? widget.args.site?.id;

    if (fetchAll) {
      cubit.sendTestUSPForAllCodes(
        simNumber: widget.simNumber,
        panelId: targetSiteId,
      );
    } else {
      cubit.sendTestUSPForCode(
        simNumber: widget.simNumber,
        code: panelId.toString(),
        panelId: targetSiteId,
      );
    }
  }

  void _openUsers(int groupIndex) {
    cubit.markGroupOpened(simNumber: widget.simNumber, groupIndex: groupIndex);

    context.pushScreen(
      PenalUserScreen(panelId: groupIndex, simNumber: widget.simNumber),
    );
  }

  PanelUserModel? _getAdminUser(PanelUserState state) {
    if (state is PanelUserLoaded) {
      for (final u in state.users) {
        if (u.panelCode == 9) return u;
      }
    }
    return null;
  }

  bool _isAdminActive(PanelUserModel? user) {
    if (user == null) return false;
    final role = (user.userType ?? '').toUpperCase();
    return (role == 'ADMIN' || user.userTypeIndex == 1) &&
        user.phoneNo.trim().isNotEmpty;
  }

  void _openSetAdminBottomSheet(PanelUserModel? existingAdmin) {
    final commandCubit = context.read<CommandCubit>();
    final activeCommand = commandCubit.state.activeCommand;
    final isCommandActive =
        commandCubit.state.isLoading ||
        (activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued));

    if (isCommandActive) {
      context.showError('A command is already in progress');
      return;
    }

    SetAdminBottomSheet.show(
      context: context,
      existingAdmin: existingAdmin,
      onSubmit: (name, phone) {
        cubit.setAdminUser(
          simNumber: widget.simNumber,
          name: name,
          phone: phone,
          panelId: widget.args.siteId,
        );
      },
    );
  }

  Future<void> _confirmDisableAdmin(PanelUserModel? currentAdmin) async {
    final commandCubit = context.read<CommandCubit>();
    final activeCommand = commandCubit.state.activeCommand;
    final isCommandActive =
        commandCubit.state.isLoading ||
        (activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued));

    if (isCommandActive) {
      context.showError('A command is already in progress');
      return;
    }

    final adminName = currentAdmin?.name?.trim().isNotEmpty == true
        ? currentAdmin!.name!
        : 'Installer User';

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: "Disable Installer User",
      message:
          "Are you sure you want to disable installer permissions for $adminName? This will send an SMS to the device.",
      okText: "Disable Now",
      icon: Icons.no_accounts_rounded,
      primaryColor: Colors.redAccent,
    );

    if (confirmed != true || !mounted) return;

    final targetSiteId = widget.args.siteId ?? widget.args.site?.id;
    cubit.disableAdminUser(
      simNumber: widget.simNumber,
      name: currentAdmin?.name,
      phone: currentAdmin?.phoneNo,
      panelId: targetSiteId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      title: 'Panel Users',
      subtitle: widget.siteName,
      body: BlocBuilder<PanelUserCubit, PanelUserState>(
        builder: (context, state) {
          final updatedGroups = state.updatedGroups;
          final updatedCount = updatedGroups.length;
          final adminUser = _getAdminUser(state);
          final isAdminActive = _isAdminActive(adminUser);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverAppBar(
                automaticallyImplyLeading: false,
                backgroundColor: Theme.of(context).colorScheme.surface,
                elevation: 0,
                scrolledUnderElevation: 0,
                floating: true,
                snap: true,
                pinned: false,
                toolbarHeight: 206,
                titleSpacing: 0,
                title: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    builder: (context, value, child) {
                      return Opacity(
                        opacity: value.clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, -12 * (1 - value)),
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PanelUserSelectorWidget(
                          selectedUser: _selectedUser,
                          onUserChanged: (value) {
                            setState(() => _selectedUser = value);
                          },
                          onFetch: () {
                            _showFetchDialog(
                              fetchAll: false,
                              panelId: _selectedUser,
                            );
                          },
                        ),
                        8.verticalSpace,
                        PanelAdminToggleCard(
                          adminUser: adminUser,
                          isAdminActive: isAdminActive,
                          onToggle: (val) {
                            if (val) {
                              _openSetAdminBottomSheet(adminUser);
                            } else {
                              _confirmDisableAdmin(adminUser);
                            }
                          },
                          onEdit: () => _openSetAdminBottomSheet(adminUser),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _PinnedHeaderDelegate(
                  height: 44.0,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Text(
                          "User Groups (${DropdownsList.panelUserCodes.length})",
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                        const Spacer(),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack,
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: updatedCount > 0
                              ? Container(
                                  key: ValueKey<int>(updatedCount),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF10B981,
                                    ).commonOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF10B981,
                                      ).commonOpacity(0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFF10B981),
                                        ),
                                      ),
                                      6.horizontalSpace,
                                      Text(
                                        "$updatedCount Updated",
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF10B981),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : const SizedBox.shrink(key: ValueKey<int>(0)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 24, top: 4),
                sliver: SliverList.separated(
                  itemCount: DropdownsList.panelUserCodes.length,
                  separatorBuilder: (context, index) => 10.verticalSpace,
                  itemBuilder: (_, index) {
                    final rawCode = DropdownsList.panelUserCodes[index];
                    final isLiveUpdated = updatedGroups.containsKey(rawCode);
                    final updateInfo = updatedGroups[rawCode];

                    return TweenAnimationBuilder<double>(
                      duration: Duration(milliseconds: 260 + (index * 40)),
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      curve: Curves.easeOutCubic,
                      builder: (_, value, child) {
                        return Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, 20 * (1 - value)),
                            child: Transform.scale(
                              scale: 0.94 + (0.06 * value),
                              alignment: Alignment.center,
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: PanelGroupView(
                        groupNo: rawCode,
                        isHighlighted: isLiveUpdated,
                        updatedTime: updateInfo?['time'],
                        updatedUserIndex: updateInfo?['lastUserIndex'],
                        onTap: () => _openUsers(rawCode),
                        onFetch: () =>
                            _showFetchDialog(fetchAll: false, panelId: rawCode),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;
  final Color backgroundColor;

  _PinnedHeaderDelegate({
    required this.child,
    this.height = 44.0,
    required this.backgroundColor,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: height,
      color: backgroundColor,
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedHeaderDelegate oldDelegate) {
    return oldDelegate.child != child ||
        oldDelegate.height != height ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
