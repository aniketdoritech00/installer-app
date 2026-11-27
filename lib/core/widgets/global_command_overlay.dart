import 'dart:ui';

import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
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
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final activeCommand = context.read<CommandCubit>().state.activeCommand;
        _manageTimer(activeCommand?.status == CommandStatus.waiting);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<CommandCubit>().onAppResumed();
      _manageTimer(
        context.read<CommandCubit>().state.activeCommand?.status ==
            CommandStatus.waiting,
      );
      setState(() {});
    }
  }

  void _manageTimer(bool isAwaitingResponse) {
    if (isAwaitingResponse) {
      if (_timer == null || !_timer!.isActive) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted) return;
          setState(() {});
        });
      }
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CommandCubit, CommandState>(
      listener: (context, state) {
        final activeCommand = state.activeCommand;
        _manageTimer(activeCommand?.status == CommandStatus.waiting);
      },
      builder: (context, state) {
        final activeCommand = state.activeCommand;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInBack,
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[...previousChildren, ?currentChild],
            );
          },
          transitionBuilder: (child, animation) {
            return SizeTransition(
              sizeFactor: animation,
              alignment: Alignment.topCenter,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.3),
                  end: Offset.zero,
                ).animate(animation),
                child: FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.95,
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
                ),
        );
      },
    );
  }
}

class _CommandCard extends StatefulWidget {
  final PendingCommand activeCommand;
  final AnimationController pulseController;

  const _CommandCard({
    super.key,
    required this.activeCommand,
    required this.pulseController,
  });

  @override
  State<_CommandCard> createState() => _CommandCardState();
}

class _CommandCardState extends State<_CommandCard> {
  SiteEntity? _site;

  @override
  void initState() {
    super.initState();
    _fetchSite();
  }

  Future<void> _fetchSite() async {
    final panelId = widget.activeCommand.panelId;
    try {
      final siteRepo = sl<ISiteRepository>();
      final site = await siteRepo.getSiteById(panelId);
      if (mounted && widget.activeCommand.panelId == panelId) {
        setState(() {
          _site = site;
        });
      }
    } catch (e) {
      debugPrint("Error fetching site details: $e");
    }
  }

  @override
  void didUpdateWidget(covariant _CommandCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeCommand.panelId != widget.activeCommand.panelId) {
      _site = null;
      _fetchSite();
    }
  }

  bool get _isQueued => widget.activeCommand.status == CommandStatus.queued;

  bool get _isWaiting => widget.activeCommand.status == CommandStatus.waiting;

  bool get _isSuccess => widget.activeCommand.status == CommandStatus.success;

  bool get _isFailed => widget.activeCommand.status == CommandStatus.failed;

  bool get _isCancelled =>
      widget.activeCommand.status == CommandStatus.cancelled;

  bool get _isLateSuccess =>
      widget.activeCommand.status == CommandStatus.lateSuccess;

  Color _getStatusColor(ThemeData theme) {
    if (_isSuccess || _isLateSuccess) return const Color(0xFF10B981);
    if (_isFailed) return const Color(0xFFEF4444);
    if (_isCancelled) return theme.colorScheme.outline;
    return const Color(0xFF3B82F6);
  }

  String _getStatusText(int remainingSecs) {
    if (_isSuccess) return 'Executed successfully';
    if (_isLateSuccess) return 'Response received';
    if (_isFailed) {
      return 'Failed after ${widget.activeCommand.maxAttempts} attempts';
    }
    if (_isCancelled) return 'Command cancelled';
    if (_isQueued) return 'Queued • waiting to send';
    final attempt = widget.activeCommand.attempt > 0
        ? widget.activeCommand.attempt
        : 1;
    if (remainingSecs <= 0) {
      if (attempt < widget.activeCommand.maxAttempts) {
        return 'Attempt $attempt/${widget.activeCommand.maxAttempts} • retry starting';
      }
      return 'Attempt $attempt/${widget.activeCommand.maxAttempts} • awaiting final response';
    }
    final minutes = remainingSecs ~/ 60;
    final seconds = remainingSecs % 60;
    final countdown = minutes > 0
        ? '$minutes:${seconds.toString().padLeft(2, '0')}'
        : '${seconds}s';
    return 'Attempt $attempt/${widget.activeCommand.maxAttempts} • $countdown remaining';
  }

  int _getRemainingSeconds() {
    final deadline = widget.activeCommand.deadlineAt;
    if (!_isWaiting || deadline == null) return 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final diffMs = deadline - now;
    return ((diffMs + 999) ~/ 1000).clamp(0, _getAttemptDurationSeconds());
  }

  int _getAttemptDurationSeconds() {
    final command = widget.activeCommand;
    final durationMs = command.lastSentAt != null && command.deadlineAt != null
        ? command.deadlineAt! - command.lastSentAt!
        : AppConstants.responseTimeoutMs;
    if (durationMs <= 0) return AppConstants.responseTimeoutSeconds;
    return (durationMs / 1000).ceil();
  }

  double _calculateProgress() {
    if (!_isWaiting || widget.activeCommand.deadlineAt == null) return 0;
    return (1 - (_getRemainingSeconds() / _getAttemptDurationSeconds())).clamp(
      0.0,
      1.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statusColor = _getStatusColor(theme);
    final statusText = _getStatusText(_getRemainingSeconds());
    final titleText = widget.activeCommand.command.toString().toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: statusColor.commonOpacity(isDark ? 0.12 : 0.06),
              blurRadius: 12,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: CommonContainer(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.commonOpacity(0.55)
                    : Colors.white.commonOpacity(0.75),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: statusColor.commonOpacity(isDark ? 0.35 : 0.25),
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildAnimatedIconBadge(statusColor, isDark),
                      10.horizontalSpace,
                      _buildTextContent(
                        theme,
                        titleText,
                        statusText,
                        statusColor,
                        isDark,
                      ),
                      _buildDismissButton(context, statusColor, isDark),
                    ],
                  ),
                  if (_isQueued) ...[
                    10.verticalSpace,
                    const LinearProgressIndicator(),
                  ] else if (_isWaiting &&
                      widget.activeCommand.deadlineAt != null) ...[
                    10.verticalSpace,
                    AppLinearProgressIndicator(value: _calculateProgress()),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedIconBadge(Color color, bool isDark) {
    final panelType = _site?.panelType ?? '';
    String? logoPath;
    if (panelType.toLowerCase().contains('guard ng')) {
      logoPath = AppAssets.guardNgLogo;
    } else if (panelType.toLowerCase().contains('fire')) {
      logoPath = AppAssets.fireNgLogo;
    }

    return CustomImageLoadWidget(
      imageUrl: logoPath,
      height: 40,
      width: 40,
      fit: BoxFit.contain,
    );
  }

  Widget _buildTextContent(
    ThemeData theme,
    String title,
    String subtitle,
    Color statusColor,
    bool isDark,
  ) {
    final siteName = _site?.siteName ?? 'Panel ${widget.activeCommand.panelId}';

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: MarqueeTextView(
                        siteName,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          letterSpacing: -0.2,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                    6.horizontalSpace,
                    CommonContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.commonOpacity(isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: statusColor.commonOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        title,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isWaiting)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _buildPulsingStatusDot(statusColor),
                ),
            ],
          ),
          2.verticalSpace,
          SizedBox(
            width: double.infinity,
            child: MarqueeTextView(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulsingStatusDot(Color color) {
    return AnimatedBuilder(
      animation: widget.pulseController,
      builder: (context, child) {
        return CommonContainer(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.commonOpacity(0.6 * widget.pulseController.value),
                blurRadius: 6,
                spreadRadius: 2,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDismissButton(BuildContext context, Color color, bool isDark) {
    if (_isWaiting) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.read<CommandCubit>().dismissCommand(),
          child: CommonContainer(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.commonOpacity(isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.commonOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.close_rounded, size: 14, color: color),
                4.horizontalSpace,
                Text(
                  'Dismiss',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
