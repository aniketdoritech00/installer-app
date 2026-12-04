import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/entities/site_entity.dart';
import 'package:di_cqur/domain/repositories/site_repository.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';

class GlobalCommandOverlay extends StatefulWidget {
  const GlobalCommandOverlay({super.key});

  @override
  State<GlobalCommandOverlay> createState() => _GlobalCommandOverlayState();
}

class _GlobalCommandOverlayState extends State<GlobalCommandOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Timer? _timer;
  late final AnimationController _pulseController;
  late final ValueNotifier<int> _tickNotifier;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tickNotifier = ValueNotifier<int>(0);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final status = context.read<CommandCubit>().state.activeCommand?.status;
      _syncEffects(status);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pulseController.dispose();
    _tickNotifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final cubit = context.read<CommandCubit>();
      cubit.onAppResumed();
      _syncEffects(cubit.state.activeCommand?.status);
      _tickNotifier.value++;
    }
  }

  void _syncEffects(CommandStatus? status) {
    final isWaiting = status == CommandStatus.waiting;

    if (isWaiting) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
      if (_timer == null || !_timer!.isActive) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) _tickNotifier.value++;
        });
      }
    } else {
      if (_pulseController.isAnimating) {
        _pulseController.stop();
        _pulseController.value = 0;
      }
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CommandCubit, CommandState>(
      listener: (context, state) => _syncEffects(state.activeCommand?.status),
      builder: (context, state) {
        final activeCommand = state.activeCommand;

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 360),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[
                ...previousChildren,
                ?currentChild,
              ],
            );
          },
          transitionBuilder: (child, animation) {
            return SizeTransition(
              sizeFactor: animation,
              alignment: Alignment.topCenter,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.18),
                  end: Offset.zero,
                ).animate(animation),
                child: FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.96,
                      end: 1.0,
                    ).animate(animation),
                    child: child,
                  ),
                ),
              ),
            );
          },
          child: activeCommand == null
              ? const SizedBox.shrink(key: ValueKey('empty_overlay'))
              : _CommandCard(
                  key: ValueKey(
                    '${activeCommand.id}:${activeCommand.panelId}:${activeCommand.createdAt}',
                  ),
                  activeCommand: activeCommand,
                  pulseController: _pulseController,
                  tickListenable: _tickNotifier,
                ),
        );
      },
    );
  }
}

class _StatusVisuals {
  final Color color;
  final Color secondaryColor;
  final IconData badgeIcon;

  const _StatusVisuals({
    required this.color,
    required this.secondaryColor,
    required this.badgeIcon,
  });

  factory _StatusVisuals.fromStatus(CommandStatus status, ThemeData theme) {
    switch (status) {
      case CommandStatus.success:
      case CommandStatus.lateSuccess:
        return const _StatusVisuals(
          color: Color(0xFF10B981),
          secondaryColor: Color(0xFF34D399),
          badgeIcon: Icons.check_rounded,
        );
      case CommandStatus.failed:
        return const _StatusVisuals(
          color: Color(0xFFEF4444),
          secondaryColor: Color(0xFFF87171),
          badgeIcon: Icons.close_rounded,
        );
      case CommandStatus.cancelled:
        return _StatusVisuals(
          color: theme.colorScheme.outline,
          secondaryColor: theme.colorScheme.outlineVariant,
          badgeIcon: Icons.block_rounded,
        );
      case CommandStatus.queued:
        return const _StatusVisuals(
          color: Color(0xFF3B82F6),
          secondaryColor: Color(0xFF60A5FA),
          badgeIcon: Icons.schedule_rounded,
        );
      case CommandStatus.waiting:
        return const _StatusVisuals(
          color: Color(0xFF3B82F6),
          secondaryColor: Color(0xFF38BDF8),
          badgeIcon: Icons.cell_tower_rounded,
        );
    }
  }
}

class _CommandCard extends StatefulWidget {
  final PendingCommand activeCommand;
  final AnimationController pulseController;
  final ValueListenable<int> tickListenable;

  const _CommandCard({
    super.key,
    required this.activeCommand,
    required this.pulseController,
    required this.tickListenable,
  });

  @override
  State<_CommandCard> createState() => _CommandCardState();
}

class _CommandCardState extends State<_CommandCard> {
  SiteEntity? _site;
  bool _isAborting = false;

  CommandStatus get _status => widget.activeCommand.status;

  bool get _isQueued => _status == CommandStatus.queued;

  bool get _isWaiting => _status == CommandStatus.waiting;

  bool get _isFailed => _status == CommandStatus.failed;

  bool get _canDismissBySwipe => !_status.isActive;

  @override
  void initState() {
    super.initState();
    _fetchSite();
  }

  @override
  void didUpdateWidget(covariant _CommandCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeCommand.panelId != widget.activeCommand.panelId) {
      _site = null;
      _fetchSite();
    }
    if (!_status.isActive) {
      _isAborting = false;
    }
  }

  Future<void> _fetchSite() async {
    final panelId = widget.activeCommand.panelId;
    try {
      final site = await sl<ISiteRepository>().getSiteById(panelId);
      if (mounted && widget.activeCommand.panelId == panelId) {
        setState(() => _site = site);
      }
    } catch (e) {
      debugPrint('Error fetching site details: $e');
    }
  }

  IconData _getCommandIcon(CommandKey key) {
    switch (key) {
      case CommandKey.arm:
        return Icons.shield_rounded;
      case CommandKey.disarm:
        return Icons.gpp_good_outlined;
      case CommandKey.reset:
        return Icons.restart_alt_rounded;
      case CommandKey.panic:
        return Icons.warning_amber_rounded;
      case CommandKey.syncTime:
        return Icons.schedule_rounded;
      case CommandKey.changePasscode:
        return Icons.password_rounded;
      case CommandKey.alarmTime:
        return Icons.alarm_rounded;
      case CommandKey.autoSwitch:
        return Icons.autorenew_rounded;
      case CommandKey.delayTime:
        return Icons.timer_rounded;
      case CommandKey.dialCount:
        return Icons.phone_in_talk_rounded;
      case CommandKey.healthCheck:
        return Icons.monitor_heart_rounded;
      case CommandKey.zoneUpdate:
        return Icons.sensors_rounded;
      case CommandKey.changeProtectionMode:
        return Icons.security_rounded;
      case CommandKey.hooterZone:
        return Icons.campaign_rounded;
      case CommandKey.silentMode:
        return Icons.notifications_off_rounded;
      case CommandKey.testUsp:
        return Icons.bolt_rounded;
      case CommandKey.custom:
        return Icons.terminal_rounded;
    }
  }

  int _getAttemptDurationSeconds() {
    final command = widget.activeCommand;
    final durationMs = command.lastSentAt != null && command.deadlineAt != null
        ? command.deadlineAt! - command.lastSentAt!
        : AppConstants.responseTimeoutMs;
    if (durationMs <= 0) return AppConstants.responseTimeoutSeconds;
    return (durationMs / 1000).ceil();
  }

  int _getRemainingSeconds() {
    final deadline = widget.activeCommand.deadlineAt;
    if (!_isWaiting || deadline == null) return 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final diffMs = deadline - now;
    return ((diffMs + 999) ~/ 1000).clamp(0, _getAttemptDurationSeconds());
  }

  double _calculateProgress() {
    if (!_isWaiting || widget.activeCommand.deadlineAt == null) return 0;
    final total = _getAttemptDurationSeconds();
    if (total <= 0) return 0;
    return (1 - (_getRemainingSeconds() / total)).clamp(0.0, 1.0);
  }

  String _formatCountdown(int remainingSecs) {
    final minutes = remainingSecs ~/ 60;
    final seconds = remainingSecs % 60;
    return minutes > 0
        ? '$minutes:${seconds.toString().padLeft(2, '0')}'
        : '${seconds}s';
  }

  String _getStatusText(int remainingSecs) {
    switch (_status) {
      case CommandStatus.success:
        return 'Executed successfully';
      case CommandStatus.lateSuccess:
        return 'Response received';
      case CommandStatus.failed:
        return 'Failed after ${widget.activeCommand.maxAttempts} attempts';
      case CommandStatus.cancelled:
        return 'Command cancelled';
      case CommandStatus.queued:
        return 'Queued • Waiting to send';
      case CommandStatus.waiting:
        final attempt = widget.activeCommand.attempt.clamp(
          1,
          widget.activeCommand.maxAttempts,
        );
        if (remainingSecs <= 0) {
          return attempt < widget.activeCommand.maxAttempts
              ? 'Retrying attempt ${attempt + 1}/${widget.activeCommand.maxAttempts}…'
              : 'Awaiting final response…';
        }
        return 'Attempt $attempt of ${widget.activeCommand.maxAttempts}';
    }
  }

  Future<void> _confirmAndAbort(BuildContext context) async {
    final cmdId = widget.activeCommand.id;
    if (cmdId == null) return;

    final siteName = _site?.siteName ?? 'Panel ${widget.activeCommand.panelId}';
    final commandName = widget.activeCommand.command.trim().toUpperCase();

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Abort Command?',
      message: commandName.isNotEmpty
          ? 'Are you sure you want to abort "$commandName" for $siteName?'
          : 'Are you sure you want to abort the active command for $siteName?',
      cancelText: 'Cancel',
      okText: 'Abort',
      icon: Icons.warning_amber_rounded,
      primaryColor: const Color(0xFFEF4444),
    );

    if (confirmed != true || !mounted) return;
    if (!_status.isActive || widget.activeCommand.id != cmdId) return;

    setState(() => _isAborting = true);
    try {
      await context.read<CommandCubit>().abortCommand(cmdId);
    } finally {
      if (mounted) setState(() => _isAborting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final visuals = _StatusVisuals.fromStatus(_status, theme);
    final commandTag = widget.activeCommand.command.trim().toUpperCase();

    final baseSurface = isDark ? const Color(0xFF151821) : colors.surface;
    final cardContent = _buildCardShell(
      theme: theme,
      colors: colors,
      isDark: isDark,
      baseSurface: baseSurface,
      visuals: visuals,
      commandTag: commandTag,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
      child: _canDismissBySwipe
          ? Dismissible(
              key: ValueKey('dismiss_${widget.activeCommand.id}'),
              direction: DismissDirection.horizontal,
              onDismissed: (_) => context.read<CommandCubit>().dismissCommand(),
              child: cardContent,
            )
          : cardContent,
    );
  }

  Widget _buildCardShell({
    required ThemeData theme,
    required ColorScheme colors,
    required bool isDark,
    required Color baseSurface,
    required _StatusVisuals visuals,
    required String commandTag,
  }) {
    final tintStart = Color.alphaBlend(
      visuals.color.commonOpacity(isDark ? 0.14 : 0.06),
      baseSurface,
    );
    final tintEnd = Color.alphaBlend(
      visuals.color.commonOpacity(isDark ? 0.04 : 0.015),
      baseSurface,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tintStart, tintEnd],
        ),
        border: Border.all(
          color: visuals.color.commonOpacity(isDark ? 0.30 : 0.22),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.commonOpacity(isDark ? 0.36 : 0.07),
            blurRadius: 10,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: visuals.color.commonOpacity(isDark ? 0.14 : 0.08),
            blurRadius: 8,
            spreadRadius: -3,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildEmblem(visuals, baseSurface, isDark),
                  12.horizontalSpace,
                  _buildInfoSection(
                    colors: colors,
                    commandTag: commandTag,
                    visuals: visuals,
                    isDark: isDark,
                  ),
                  10.horizontalSpace,
                  _buildActionButton(context, visuals.color),
                ],
              ),
            ),
            _buildBottomProgressTrack(visuals, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildEmblem(_StatusVisuals visuals, Color surfaceColor, bool isDark) {
    final panelType = (_site?.panelType ?? '').toLowerCase();
    String? logoPath;
    if (panelType.contains('guard ng')) {
      logoPath = AppAssets.guardNgLogo;
    } else if (panelType.contains('fire')) {
      logoPath = AppAssets.fireNgLogo;
    }

    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (_isWaiting)
            AnimatedBuilder(
              animation: widget.pulseController,
              builder: (context, _) {
                final t = widget.pulseController.value;
                return Transform.scale(
                  scale: 1.0 + (t * 0.16),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: visuals.color.commonOpacity((1 - t) * 0.45),
                        width: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          CommonContainer(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  visuals.color.commonOpacity(isDark ? 0.22 : 0.13),
                  visuals.color.commonOpacity(isDark ? 0.08 : 0.04),
                ],
              ),
              border: Border.all(
                color: visuals.color.commonOpacity(isDark ? 0.34 : 0.22),
                width: 1,
              ),
            ),
            child: Center(
              child: logoPath != null
                  ? Padding(
                      padding: const EdgeInsets.all(7),
                      child: CustomImageLoadWidget(
                        imageUrl: logoPath,
                        height: 28,
                        width: 28,
                        fit: BoxFit.contain,
                        enableZoomOnTap: false,
                        placeHolderBackColor: Colors.transparent,
                        placeHolderBorderColor: Colors.transparent,
                      ),
                    )
                  : Icon(
                      _getCommandIcon(widget.activeCommand.commandKey),
                      size: 21,
                      color: visuals.color,
                    ),
            ),
          ),
          Positioned(
            right: -5,
            bottom: -5,
            child: CommonContainer(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: visuals.color,
                shape: BoxShape.circle,
                border: Border.all(color: surfaceColor, width: 2),
              ),
              child: Center(
                child: Icon(
                  _getCommandIcon(widget.activeCommand.commandKey),
                  size: 10,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection({
    required ColorScheme colors,
    required String commandTag,
    required _StatusVisuals visuals,
    required bool isDark,
  }) {
    final siteName = _site?.siteName ?? 'Panel ${widget.activeCommand.panelId}';

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Flexible(
                child: MarqueeTextView(
                  siteName,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    letterSpacing: -0.25,
                    color: colors.onSurface,
                  ),
                ),
              ),
              if (commandTag.isNotEmpty) ...[
                6.horizontalSpace,
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 108),
                  child: CommonContainer(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: visuals.color.commonOpacity(isDark ? 0.20 : 0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: visuals.color.commonOpacity(
                          isDark ? 0.35 : 0.24,
                        ),
                      ),
                    ),
                    child: Text(
                      commandTag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: visuals.color,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          5.verticalSpace,
          ValueListenableBuilder<int>(
            valueListenable: widget.tickListenable,
            builder: (context, _, _) {
              final remainingSecs = _getRemainingSeconds();
              final statusText = _getStatusText(remainingSecs);
              final showCountdown = _isWaiting && remainingSecs > 0;

              return Row(
                children: [
                  if (_isWaiting) ...[
                    _buildPulsingStatusDot(visuals.color),
                    6.horizontalSpace,
                  ],
                  Expanded(
                    child: MarqueeTextView(
                      statusText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: _isFailed
                            ? visuals.color
                            : colors.onSurfaceVariant.commonOpacity(
                                isDark ? 0.88 : 0.82,
                              ),
                      ),
                    ),
                  ),
                  if (_isWaiting && widget.activeCommand.maxAttempts > 1) ...[
                    6.horizontalSpace,
                    _buildAttemptDots(visuals.color, isDark),
                  ],
                  if (showCountdown) ...[
                    6.horizontalSpace,
                    _buildCountdownPill(remainingSecs, visuals.color, isDark),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAttemptDots(Color color, bool isDark) {
    final maxAttempts = widget.activeCommand.maxAttempts.clamp(1, 5);
    final current = widget.activeCommand.attempt.clamp(1, maxAttempts);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxAttempts, (index) {
        final isReached = index < current;
        return Container(
          width: isReached ? 6 : 5,
          height: isReached ? 6 : 5,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isReached
                ? color
                : color.commonOpacity(isDark ? 0.25 : 0.20),
          ),
        );
      }),
    );
  }

  Widget _buildCountdownPill(int remainingSecs, Color color, bool isDark) {
    return CommonContainer(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.commonOpacity(isDark ? 0.20 : 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 10.5, color: color),
          3.horizontalSpace,
          Text(
            _formatCountdown(remainingSecs),
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulsingStatusDot(Color color) {
    return AnimatedBuilder(
      animation: widget.pulseController,
      builder: (context, _) {
        final v = widget.pulseController.value;
        return CommonContainer(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.commonOpacity(0.55 * v),
                blurRadius: 6,
                spreadRadius: 1.5,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomProgressTrack(_StatusVisuals visuals, bool isDark) {
    if (_isQueued) {
      return AppLinearProgressIndicator(
        value: null,
        height: 3.5,
        color: visuals.color,
        gradientColors: [visuals.color, visuals.secondaryColor],
        backgroundColor: visuals.color.commonOpacity(isDark ? 0.16 : 0.10),
      );
    }

    if (_isWaiting && widget.activeCommand.deadlineAt != null) {
      return ValueListenableBuilder<int>(
        valueListenable: widget.tickListenable,
        builder: (context, _, _) {
          return AppLinearProgressIndicator(
            value: _calculateProgress(),
            height: 3.5,
            color: visuals.color,
            gradientColors: [visuals.color, visuals.secondaryColor],
            backgroundColor: visuals.color.commonOpacity(isDark ? 0.16 : 0.10),
            enableShimmer: true,
          );
        },
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildActionButton(BuildContext context, Color statusColor) {
    final canAbort = _isQueued || _isWaiting;
    final actionColor = canAbort ? const Color(0xFFEF4444) : statusColor;

    return CommandGlassButton(
      disableWhileCommandActive: false,
      label: _isAborting && canAbort
          ? 'Aborting'
          : canAbort
          ? 'Abort'
          : 'Dismiss',
      icon: canAbort ? Icons.stop_rounded : Icons.close_rounded,
      color: actionColor,
      size: GlassButtonSize.small,
      loading: _isAborting && canAbort,
      padding: const EdgeInsets.fromLTRB(9, 9, 12, 9),
      borderRadius: BorderRadius.circular(14),
      onPressed: _isAborting
          ? null
          : canAbort
          ? () => _confirmAndAbort(context)
          : () => context.read<CommandCubit>().dismissCommand(),
    );
  }
}
