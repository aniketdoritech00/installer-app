import 'dart:ui';

import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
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
        final bool isWaiting =
            activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued);
        _manageTimer(isWaiting);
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
      setState(() {});
    }
  }

  void _manageTimer(bool isWaiting) {
    if (isWaiting) {
      if (_timer == null || !_timer!.isActive) {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted) return;
          final currentCmd = context.read<CommandCubit>().state.activeCommand;
          if (currentCmd != null &&
              (currentCmd.status == CommandStatus.waiting ||
                  currentCmd.status == CommandStatus.queued)) {
            final deadline = currentCmd.deadlineAt;
            if (deadline != null) {
              final now = DateTime.now().millisecondsSinceEpoch;
              if (now >= deadline + 2000) {
                try {
                  sl<CommandDispatcher>().pumpGlobal();
                } catch (_) {}
              }
            }
          }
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
        final bool isWaiting =
            activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued);
        _manageTimer(isWaiting);
      },
      builder: (context, state) {
        final activeCommand = state.activeCommand;
        final bool isWaiting =
            activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued);
        _manageTimer(isWaiting);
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
                  key: ValueKey(activeCommand.commandKey),
                  activeCommand: activeCommand,
                  pulseController: _pulseController,
                ),
        );
      },
    );
  }
}

class _CommandCard extends StatefulWidget {
  final dynamic activeCommand;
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
    try {
      final siteRepo = sl<ISiteRepository>();
      final site = await siteRepo.getSiteById(widget.activeCommand.panelId);
      if (mounted) {
        setState(() {
          _site = site;
        });
      }
    } catch (e) {
      debugPrint("Error fetching site details: $e");
    }
  }

  bool get _isWaiting =>
      widget.activeCommand.status == CommandStatus.waiting ||
      widget.activeCommand.status == CommandStatus.queued;

  bool get _isSuccess => widget.activeCommand.status == CommandStatus.success;

  bool get _isFailed => widget.activeCommand.status == CommandStatus.failed;

  Color _getStatusColor(ThemeData theme) {
    if (_isSuccess) return const Color(0xFF10B981); // Emerald
    if (_isFailed) return const Color(0xFFEF4444); // Coral Red
    return const Color(0xFF3B82F6); // Modern Blue
  }

  String _getStatusText(int remainingSecs) {
    if (_isSuccess) return 'Executed successfully';
    if (_isFailed) {
      return 'Failed after ${widget.activeCommand.maxAttempts} attempts';
    }
    final attempt = widget.activeCommand.attempt > 0
        ? widget.activeCommand.attempt
        : 1;
    if (remainingSecs <= 0) {
      return 'Attempt $attempt/${widget.activeCommand.maxAttempts} • Timed out';
    }
    return 'Attempt $attempt/${widget.activeCommand.maxAttempts} • ${remainingSecs}s remaining';
  }

  int _getRemainingSeconds() {
    if (widget.activeCommand.deadlineAt == null) {
      return AppConstants.responseTimeoutSeconds;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final diffMs = widget.activeCommand.deadlineAt! - now;
    return (diffMs / 1000).ceil().clamp(0, AppConstants.responseTimeoutSeconds);
  }

  double _calculateProgress() {
    return _getRemainingSeconds() / AppConstants.responseTimeoutSeconds;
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
            child: Container(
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
                  if (_isWaiting) ...[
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
    final siteName = _site?.siteName ?? 'Loading Site...';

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
                    Container(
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
        return Container(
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
          child: Container(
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
