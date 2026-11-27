import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/bottom_nav_action_container.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

class SetDelayPage extends StatefulWidget {
  final ScreenArgs args;

  SetDelayPage({super.key, ScreenArgs? args, String? simNumber})
    : args = args ?? ScreenArgs(simNumber: simNumber);

  String get simNumber => args.effectiveSimNumber;

  @override
  State<SetDelayPage> createState() => _SetDelayPageState();
}

class _SetDelayPageState extends State<SetDelayPage>
    with WidgetsBindingObserver {
  static const int _maxDelay = 225;
  static const int _defaultDelay = 90;

  final _entryController = TextEditingController();
  final _exitController = TextEditingController();

  bool _isLoading = true;
  final bool _isSaving = false;

  int _entryDelay = _defaultDelay;
  int _exitDelay = _defaultDelay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadDelay();
    _refreshSyncStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [SetDelayPage] Resumed - Refreshing status");
      _loadDelay();
      _refreshSyncStatus();
    }
  }

  void _refreshSyncStatus() {
    context.read<SyncTimeCubit>().checkStatus(
      widget.simNumber,
      ConfigType.delay,
    );
  }

  Future<void> _loadDelay() async {
    try {
      await AppPreferences.reload();

      final entry = await AppPreferences.get(
        '${PreferenceKeys.entryDelay}${widget.simNumber}',
        _defaultDelay,
      );

      final exit = await AppPreferences.get(
        '${PreferenceKeys.entryExit}${widget.simNumber}',
        _defaultDelay,
      );

      if (!mounted) return;

      _entryDelay = _parseDelay(entry);
      _exitDelay = _parseDelay(exit);
      _entryController.text = _entryDelay.toString();
      _exitController.text = _exitDelay.toString();
      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Load delay error: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      context.showError('Unable to load delay settings.');
    }
  }

  int _parseDelay(dynamic value) {
    final parsed = int.tryParse(value.toString()) ?? _defaultDelay;
    return parsed.clamp(1, _maxDelay);
  }

  void _onEntryChanged(String value) {
    setState(() {
      _entryDelay = _parseDelay(value);
    });
  }

  void _onExitChanged(String value) {
    setState(() {
      _exitDelay = _parseDelay(value);
    });
  }

  Future<void> _save() async {
    final cubit = context.read<SyncTimeCubit>();
    if (cubit.state.getStatus(widget.simNumber, ConfigType.delay) ==
            SyncStatus.syncing ||
        _isSaving) {
      return;
    }

    final entry = _entryDelay;
    final exit = _exitDelay;

    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Update Delay',
      message:
          'Are you sure you want to update the entry and exit delay settings? This will send an SMS to the panel.',
      okText: 'Update Now',
      icon: Icons.timer_outlined,
    );

    if (confirmed != true) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _entryDelay = entry;
      _exitDelay = exit;
    });

    try {
      final command =
          '${entry.toString().padLeft(3, '0')},${exit.toString().padLeft(3, '0')}';

      cubit.startSync(widget.simNumber, ConfigType.delay);
      sl<PanelCommandService>().delayTime(widget.simNumber, command);

      await Future.wait([
        AppPreferences.put(
          '${PreferenceKeys.entryDelay}${widget.simNumber}',
          entry.toString(),
        ),
        AppPreferences.put(
          '${PreferenceKeys.entryExit}${widget.simNumber}',
          exit.toString(),
        ),
      ]);
    } catch (e) {
      debugPrint('Save delay error: $e');
      if (!mounted) return;
      context.showError('Unable to update delay settings.');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _entryController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Set Delay',
      bottomNavigationBar: BlocBuilder<SyncTimeCubit, SyncTimeState>(
        builder: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.delay);
          return _buildSaveBar(scheme, status);
        },
      ),
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.delay);
          if (status == SyncStatus.updated) {
            context.showSuccess('Delay settings updated successfully.');
          } else if (status == SyncStatus.failed) {
            context.showError('Sync Failed: No response from panel.');
          }
        },
        builder: (context, state) {
          return _isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: scheme.primary,
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          _buildModernIntroCard(scheme),
                          const SizedBox(height: 20),
                          _DelayInputCard(
                            title: 'Entry Delay',
                            subtitle: 'Countdown before triggering entry alarm',
                            icon: Icons.login_rounded,
                            accentColor: scheme.primary,
                            currentValue: _entryDelay,
                            maxValue: _maxDelay,
                            presetValues: const [30, 60, 90, 120],
                            controller: _entryController,
                            onChanged: _onEntryChanged,
                            onDecrement: () {
                              final newVal = (_entryDelay - 5).clamp(
                                1,
                                _maxDelay,
                              );
                              setState(() => _entryDelay = newVal);
                              _entryController.text = newVal.toString();
                            },
                            onIncrement: () {
                              final newVal = (_entryDelay + 5).clamp(
                                1,
                                _maxDelay,
                              );
                              setState(() => _entryDelay = newVal);
                              _entryController.text = newVal.toString();
                            },
                            onSelectPreset: (val) {
                              setState(() => _entryDelay = val);
                              _entryController.text = val.toString();
                            },
                          ),
                          const SizedBox(height: 18),
                          _DelayInputCard(
                            title: 'Exit Delay',
                            subtitle: 'Countdown before system becomes armed',
                            icon: Icons.logout_rounded,
                            accentColor: scheme.tertiary,
                            currentValue: _exitDelay,
                            maxValue: _maxDelay,
                            presetValues: const [30, 60, 90, 120],
                            controller: _exitController,
                            onChanged: _onExitChanged,
                            onDecrement: () {
                              final newVal = (_exitDelay - 5).clamp(
                                1,
                                _maxDelay,
                              );
                              setState(() => _exitDelay = newVal);
                              _exitController.text = newVal.toString();
                            },
                            onIncrement: () {
                              final newVal = (_exitDelay + 5).clamp(
                                1,
                                _maxDelay,
                              );
                              setState(() => _exitDelay = newVal);
                              _exitController.text = newVal.toString();
                            },
                            onSelectPreset: (val) {
                              setState(() => _exitDelay = val);
                              _exitController.text = val.toString();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                );
        },
      ),
    );
  }

  Widget _buildModernIntroCard(ColorScheme scheme) {
    return CommonContainer(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.4),
            scheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          CommonContainer(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.shutter_speed_rounded,
              color: scheme.primary,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Panel Timing Configuration',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Define response delays before state arming or alert execution.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveBar(ColorScheme scheme, SyncStatus status) {
    final isSyncing = status == SyncStatus.syncing;
    Color buttonColor = scheme.primary;
    String buttonText = 'Save Delay';
    IconData buttonIcon = Icons.check_circle_outline_rounded;

    if (status == SyncStatus.updated) {
      buttonColor = Colors.green.shade600;
      buttonText = 'Updated Successfully';
      buttonIcon = Icons.verified_rounded;
    } else if (status == SyncStatus.failed) {
      buttonColor = scheme.error;
      buttonText = 'Failed (Tap to Retry)';
      buttonIcon = Icons.refresh_rounded;
    }

    return BottomNavActionContainer(
      child: CommandGlassButton(
        label: isSyncing ? 'Updating Panel...' : buttonText,
        icon: buttonIcon,
        onPressed: isSyncing ? null : _save,
        color: buttonColor,
        loading: isSyncing,
        expanded: true,
      ),
    );
  }
}

class _DelayInputCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final int currentValue;
  final int maxValue;
  final List<int> presetValues;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<int> onSelectPreset;
  final ValueChanged<String> onChanged;
  final TextEditingController controller;

  const _DelayInputCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.currentValue,
    required this.maxValue,
    required this.presetValues,
    required this.onDecrement,
    required this.onIncrement,
    required this.onSelectPreset,
    required this.onChanged,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CommonContainer(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.03),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CommonContainer(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          CommonContainer(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _AnimatedStepperButton(
                  icon: Icons.remove_rounded,
                  color: accentColor,
                  enabled: currentValue > 1,
                  onTap: onDecrement,
                ),
                Expanded(
                  child: CommonContainer(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IntrinsicWidth(
                          child: TextField(
                            controller: controller,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,

                            onChanged: onChanged,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              TextInputFormatter.withFunction((
                                oldValue,
                                newValue,
                              ) {
                                if (newValue.text.isEmpty) return newValue;
                                final intVal = int.tryParse(newValue.text) ?? 1;
                                if (intVal > maxValue) {
                                  return TextEditingValue(
                                    text: maxValue.toString(),
                                    selection: TextSelection.collapsed(
                                      offset: maxValue.toString().length,
                                    ),
                                  );
                                }
                                return newValue;
                              }),
                            ],
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: accentColor,
                              letterSpacing: -0.5,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              fillColor: Colors.transparent,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              hoverColor: Colors.transparent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'sec',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurfaceVariant.withValues(
                              alpha: 0.65,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _AnimatedStepperButton(
                  icon: Icons.add_rounded,
                  color: accentColor,
                  enabled: currentValue < maxValue,
                  onTap: onIncrement,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                "Presets:",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: presetValues.map((val) {
                    final isSelected = currentValue == val;
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelectPreset(val);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? accentColor
                              : colors.surfaceContainerHighest.withValues(
                                  alpha: 0.4,
                                ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? accentColor
                                : colors.outlineVariant.withValues(alpha: 0.25),
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: accentColor.withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : [],
                        ),
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 150),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : colors.onSurface,
                          ),
                          child: Text("${val}s"),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnimatedStepperButton extends StatefulWidget {
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _AnimatedStepperButton({
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_AnimatedStepperButton> createState() => _AnimatedStepperButtonState();
}

class _AnimatedStepperButtonState extends State<_AnimatedStepperButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled
          ? (_) => setState(() => _isPressed = true)
          : null,
      onTapUp: widget.enabled
          ? (_) {
              setState(() => _isPressed = false);
              HapticFeedback.lightImpact();
              widget.onTap();
            }
          : null,
      onTapCancel: widget.enabled
          ? () => setState(() => _isPressed = false)
          : null,
      child: AnimatedScale(
        scale: _isPressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: widget.enabled
                ? widget.color.withValues(alpha: 0.12)
                : Colors.grey.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            widget.icon,
            color: widget.enabled ? widget.color : Colors.grey.shade400,
            size: 22,
          ),
        ),
      ),
    );
  }
}
