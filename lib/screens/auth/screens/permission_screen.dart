import 'dart:ui';

import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/permission_manager.dart';
import 'package:di_cqur/screens/auth/cubits/permission_cubit.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late AnimationController _listController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PermissionCubit>().refreshPermissionStatuses().then((_) {
        if (mounted) {
          _listController.forward();
          _checkInitialState();
        }
      });
    });
  }

  void _checkInitialState() {
    final state = context.read<PermissionCubit>().state;
    if (state.status == PermissionFlowStatus.rationale) {
      _handleRationale(state);
    } else if (state.status == PermissionFlowStatus.permanentlyDenied) {
      _handlePermanentDenied(state);
    } else if (state.status == PermissionFlowStatus.restrictedSettings) {
      _handleRestrictedSettings();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _listController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<PermissionCubit>().refreshPermissionStatuses();
    }
  }

  bool _isDialogShowing = false;

  Future<void> _handleRationale(PermissionState state) async {
    if (_isDialogShowing || !mounted) return;
    _isDialogShowing = true;

    final details = _getDetails(state);
    if (details == null) {
      _isDialogShowing = false;
      return;
    }

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: '${details.title} Required',
      message: details.rationale,
      okText: details.actionText,
      icon: details.icon,
      primaryColor: details.color,
      showCancelButton: true,
      cancelText: 'Later',
    );

    _isDialogShowing = false;
    if (confirmed == true && mounted) {
      context.read<PermissionCubit>().requestCurrentPermission();
    } else if (mounted) {
      context.read<PermissionCubit>().clearFlowStatus();
    }
  }

  Future<void> _handlePermanentDenied(PermissionState state) async {
    if (_isDialogShowing || !mounted) return;
    _isDialogShowing = true;

    final details = _getDetails(state) ?? PermissionManager.getOverlayDetails();

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Permission Blocked',
      message: details.denied,
      okText: 'Open Settings',
      icon: Icons.settings_applications_rounded,
      primaryColor: Colors.red,
      showCancelButton: true,
      cancelText: 'Later',
    );

    _isDialogShowing = false;
    if (confirmed == true && mounted) {
      context.read<PermissionCubit>().openAppSettings();
    } else if (mounted) {
      context.read<PermissionCubit>().clearFlowStatus();
    }
  }

  Future<void> _handleRestrictedSettings() async {
    if (_isDialogShowing || !mounted) return;
    _isDialogShowing = true;

    final details = PermissionManager.getRestrictedDetails();

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Restricted Settings',
      message: details.rationale,
      okText: 'Fix Now',
      icon: details.icon,
      primaryColor: details.color,
      showCancelButton: true,
      cancelText: 'Cancel',
    );

    _isDialogShowing = false;
    if (confirmed == true && mounted) {
      context.read<PermissionCubit>().openRestrictedSettings();
    }
  }

  PermissionUIContent? _getDetails(PermissionState state) {
    if (state.step == PermissionStep.battery) {
      return PermissionManager.getDetails(
        Permission.ignoreBatteryOptimizations,
      );
    }
    if (state.step == PermissionStep.fullScreenIntent) {
      return PermissionManager.getFullScreenDetails();
    }
    if (state.currentPermission != null) {
      return PermissionManager.getDetails(state.currentPermission!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocConsumer<PermissionCubit, PermissionState>(
      listenWhen: (previous, current) {
        // Only react to status changes to prevent multiple dialogs
        // being triggered by progress updates or map refreshes.
        return previous.status != current.status ||
            previous.step != current.step;
      },
      listener: (context, state) {
        if (state.status == PermissionFlowStatus.allGranted) {
          Navigator.of(context).pop(true);
          return;
        }

        if (state.status == PermissionFlowStatus.rationale) {
          _handleRationale(state);
        } else if (state.status == PermissionFlowStatus.permanentlyDenied) {
          _handlePermanentDenied(state);
        } else if (state.status == PermissionFlowStatus.restrictedSettings) {
          _handleRestrictedSettings();
        }
      },
      builder: (context, state) {
        final requiredSteps = state.permissionStatuses.keys.toList();
        final grantedCount = state.permissionStatuses.values
            .where((s) => s.isGranted)
            .length;
        final totalCount = requiredSteps.length;
        final progress = totalCount > 0 ? grantedCount / totalCount : 0.0;
        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: CommonContainer(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.primary.withValues(alpha: 0.08),
                        colors.secondary.withValues(alpha: 0.05),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -100,
                right: -50,
                child: _BlurCircle(
                  color: colors.primary.withValues(alpha: 0.15),
                  size: 300,
                ),
              ),
              Positioned(
                bottom: -50,
                left: -100,
                child: _BlurCircle(
                  color: colors.secondary.withValues(alpha: 0.1),
                  size: 400,
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                28,
                                40,
                                28,
                                40,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Hero(
                                        tag: 'permission_shield',
                                        child: CommonContainer(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: colors.primary,
                                            borderRadius: BorderRadius.circular(
                                              24,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: colors.primary
                                                    .withValues(alpha: 0.3),
                                                blurRadius: 20,
                                                offset: const Offset(0, 8),
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.shield_rounded,
                                            size: 32,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      _StatusBadge(progress: progress),
                                    ],
                                  ),
                                  30.verticalSpace,
                                  Text(
                                    "Security Center",
                                    style: GoogleFonts.montserrat(
                                      textStyle: theme.textTheme.headlineLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -1.5,
                                            color: colors.onSurface,
                                          ),
                                    ),
                                  ),
                                  12.verticalSpace,
                                  Text(
                                    "Your privacy and safety are our priority. Enable these permissions for full protection.",
                                    style: GoogleFonts.nunito(
                                      textStyle: theme.textTheme.bodyLarge
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant
                                                .withValues(alpha: 0.8),
                                            height: 1.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  32.verticalSpace,
                                  _ModernProgressBar(progress: progress),
                                ],
                              ),
                            ),
                          ),

                          // The Restricted Settings logic is now managed as a dynamic item
                          // in the permission list below for a cleaner, unified UI.
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final step = requiredSteps[index];
                                final status =
                                    state.permissionStatuses[step] ??
                                    PermissionStatus.denied;

                                return AnimatedBuilder(
                                  animation: _listController,
                                  builder: (context, child) {
                                    final animation = CurvedAnimation(
                                      parent: _listController,
                                      curve: Interval(
                                        (index / totalCount) * 0.5,
                                        1.0,
                                        curve: Curves.easeOutQuart,
                                      ),
                                    );
                                    return FadeTransition(
                                      opacity: animation,
                                      child: Transform.translate(
                                        offset: Offset(
                                          0,
                                          40 * (1 - animation.value),
                                        ),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: _InteractivePermissionTile(
                                    step: step,
                                    status: status,
                                    onTap: () => context
                                        .read<PermissionCubit>()
                                        .requestStep(step),
                                  ),
                                );
                              }, childCount: requiredSteps.length),
                            ),
                          ),
                          SliverToBoxAdapter(child: 80.verticalSpace),
                        ],
                      ),
                    ),

                    // Floating Action Button Style Footer
                    _BottomActionBar(
                      progress: progress,
                      onPrimaryAction: () {
                        if (progress == 1.0) {
                          Navigator.pop(context, true);
                        } else {
                          final firstMissing = requiredSteps.firstWhere(
                            (s) => !state.permissionStatuses[s]!.isGranted,
                          );
                          context.read<PermissionCubit>().requestStep(
                            firstMissing,
                          );
                        }
                      },
                      onSettingsTap: () =>
                          context.read<PermissionCubit>().openAppSettings(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BlurCircle extends StatelessWidget {
  final Color color;
  final double size;

  const _BlurCircle({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return CommonContainer(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
        child: CommonContainer(color: Colors.transparent),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final double progress;

  const _StatusBadge({required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDone = progress == 1.0;

    return CommonContainer(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDone
            ? colors.primary.withValues(alpha: 0.1)
            : colors.surface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isDone
              ? colors.primary.withValues(alpha: 0.3)
              : colors.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
            size: 16,
            color: isDone ? colors.primary : colors.onSurfaceVariant,
          ),
          8.horizontalSpace,
          Text(
            isDone ? "SECURED" : "${(progress * 100).toInt()}% READY",
            style: GoogleFonts.montserrat(
              textStyle: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isDone ? colors.primary : colors.onSurfaceVariant,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernProgressBar extends StatelessWidget {
  final double progress;

  const _ModernProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        CommonContainer(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: progress,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.primary,
                    colors.primary.withValues(alpha: 0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InteractivePermissionTile extends StatefulWidget {
  final PermissionStep step;
  final PermissionStatus status;
  final VoidCallback onTap;

  const _InteractivePermissionTile({
    required this.step,
    required this.status,
    required this.onTap,
  });

  @override
  State<_InteractivePermissionTile> createState() =>
      _InteractivePermissionTileState();
}

class _InteractivePermissionTileState
    extends State<_InteractivePermissionTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final details = _getStepDetails(widget.step);
    final isGranted = widget.status.isGranted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: isGranted ? null : widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            decoration: BoxDecoration(
              color: isGranted
                  ? colors.primary.withValues(alpha: 0.06)
                  : colors.surface.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isGranted
                    ? colors.primary.withValues(alpha: 0.3)
                    : colors.outlineVariant.withValues(alpha: 0.2),
                width: 1.5,
              ),
              boxShadow: [
                if (!isGranted)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CommonContainer(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: (isGranted ? colors.primary : details.color)
                          .withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isGranted ? Icons.check_rounded : details.icon,
                      color: isGranted ? colors.primary : details.color,
                      size: 24,
                    ),
                  ),
                  20.horizontalSpace,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          details.title,
                          style: GoogleFonts.montserrat(
                            textStyle: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: isGranted
                                  ? colors.primary
                                  : colors.onSurface,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        4.verticalSpace,
                        Text(
                          isGranted
                              ? "Active & Protected"
                              : (widget.step == PermissionStep.sms &&
                                    context
                                        .read<PermissionCubit>()
                                        .state
                                        .isRestricted)
                              ? "Blocked: Side-loaded App"
                              : '${details.rationale.split('.').first}.',
                          style: GoogleFonts.nunito(
                            textStyle: theme.textTheme.bodySmall?.copyWith(
                              color:
                                  (widget.step == PermissionStep.sms &&
                                      context
                                          .read<PermissionCubit>()
                                          .state
                                          .isRestricted &&
                                      !isGranted)
                                  ? colors.error
                                  : colors.onSurfaceVariant.withValues(
                                      alpha: 0.7,
                                    ),
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isGranted)
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: colors.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PermissionUIContent _getStepDetails(PermissionStep step) {
    switch (step) {
      case PermissionStep.sms:
        return PermissionManager.getDetails(Permission.sms);
      case PermissionStep.phone:
        return PermissionManager.getDetails(Permission.phone);
      case PermissionStep.restrictedSettings:
        return PermissionManager.getRestrictedDetails();
      case PermissionStep.notification:
        return PermissionManager.getDetails(Permission.notification);
      case PermissionStep.storage:
        return PermissionManager.getDetails(Permission.storage);
      case PermissionStep.battery:
        return PermissionManager.getDetails(
          Permission.ignoreBatteryOptimizations,
        );
      case PermissionStep.fullScreenIntent:
        return PermissionManager.getFullScreenDetails();
      default:
        return const PermissionUIContent(
          title: "Permission",
          rationale: "Required for app functionality",
          denied: "Denied",
          icon: Icons.security,
          color: Colors.grey,
        );
    }
  }
}

class _BottomActionBar extends StatelessWidget {
  final double progress;
  final VoidCallback onPrimaryAction;
  final VoidCallback onSettingsTap;

  const _BottomActionBar({
    required this.progress,
    required this.onPrimaryAction,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDone = progress == 1.0;

    return CommonContainer(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.9),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, -12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CommandGlassButton(
            label: isDone ? "LAUNCH SYSTEM" : "ACTIVATE SECURITY",
            onPressed: onPrimaryAction,
            size: GlassButtonSize.large,
            expanded: true,
          ),
          16.verticalSpace,
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onSettingsTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.settings_suggest_rounded,
                      size: 16,
                      color: colors.primary.withValues(alpha: 0.7),
                    ),
                    10.horizontalSpace,
                    Text(
                      "ADVANCED SETTINGS",
                      style: GoogleFonts.montserrat(
                        textStyle: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    8.horizontalSpace,
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 14,
                      color: colors.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
