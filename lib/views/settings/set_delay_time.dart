import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/utils/app_confirmation_popup.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/input_formater.dart';
import 'package:di_cqur/widget/custom_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/controls/controls_cubit.dart';
import '../../cubits/sync_time/sync_time_cubit.dart';

class SetDelayPage extends StatefulWidget {
  final String simNumber;

  const SetDelayPage({super.key, required this.simNumber});

  @override
  State<SetDelayPage> createState() => _SetDelayPageState();
}

class _SetDelayPageState extends State<SetDelayPage> {
  static const int _maxDelay = 225;
  static const int _defaultDelay = 90;

  final _entryController = TextEditingController();
  final _exitController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  int _entryDelay = _defaultDelay;
  int _exitDelay = _defaultDelay;

  @override
  void initState() {
    super.initState();
    _loadDelay();
    context.read<SyncTimeCubit>().checkStatus(widget.simNumber, ConfigType.delay);
  }

  Future<void> _loadDelay() async {
    try {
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

      _showMessage('Unable to load delay settings.', error: true);
    }
  }

  int _parseDelay(dynamic value) {
    final parsed = int.tryParse(value.toString()) ?? _defaultDelay;

    return parsed.clamp(0, _maxDelay);
  }

  void _onEntryChanged(String value) {
    _entryDelay = _parseDelay(value);
  }

  void _onExitChanged(String value) {
    _exitDelay = _parseDelay(value);
  }

  Future<void> _save() async {
    final cubit = context.read<SyncTimeCubit>();
    if (cubit.state.getStatus(widget.simNumber, ConfigType.delay) == SyncStatus.syncing || _isSaving) return;

    final entry = _parseDelay(_entryController.text);
    final exit = _parseDelay(_exitController.text);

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
      final controlCubit = context.read<ControlCubit>();
      final command =
          '${entry.toString().padLeft(3, '0')},'
          '${exit.toString().padLeft(3, '0')}';

      cubit.startSync(widget.simNumber, ConfigType.delay);
      controlCubit.delayTime(widget.simNumber, command);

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

      _showMessage('Unable to update delay settings.', error: true);
    }
  }

  void _showMessage(String message, {bool error = false}) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          backgroundColor: error ? scheme.error : scheme.primary,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(
                error
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  void dispose() {
    _entryController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: 'Set Delay',
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.delay);
          if (status == SyncStatus.updated) {
            _showMessage('Delay settings updated successfully.');
          } else if (status == SyncStatus.failed) {
            _showMessage('Sync Failed: No response from panel.', error: true);
          }
        },
        builder: (context, state) {
          final status = state.getStatus(widget.simNumber, ConfigType.delay);
          final isSyncing = status == SyncStatus.syncing;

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
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                        children: [
                          _buildIntro(scheme),
                          const SizedBox(height: 18),
                          _buildDelaySection(
                            scheme: scheme,
                            title: 'Entry Delay',
                            subtitle: 'Time before entry alarm activates',
                            controller: _entryController,
                            value: _entryDelay,
                            icon: Icons.login_rounded,
                            accent: scheme.primary,
                            onChanged: _onEntryChanged,
                          ),
                          const SizedBox(height: 12),
                          _buildDelaySection(
                            scheme: scheme,
                            title: 'Exit Delay',
                            subtitle: 'Time before the panel arms',
                            controller: _exitController,
                            value: _exitDelay,
                            icon: Icons.logout_rounded,
                            accent: scheme.secondary,
                            onChanged: _onExitChanged,
                          ),
                        ],
                      ),
                    ),
                    _buildSaveBar(scheme, status),
                  ],
                );
        },
      ),
    );
  }

  Widget _buildIntro(ColorScheme scheme) {
    return Row(
      children: [
        Container(
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.timer_outlined, color: scheme.primary, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Panel Timing',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                'Configure how long the panel waits.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDelaySection({
    required ColorScheme scheme,
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required int value,
    required IconData icon,
    required Color accent,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.58),
                      ),
                    ),
                  ],
                ),
              ),
              _buildValue(value, accent),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: AppInputFormatters.delayCount,
            onChanged: onChanged,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Delay',
              hintText: '000 - 225 seconds',
              prefixIcon: Icon(
                Icons.schedule_outlined,
                size: 20,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
              ),
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.28),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 15,
              ),
              border: _border(scheme),
              enabledBorder: _border(scheme),
              focusedBorder: _border(scheme, color: accent, width: 1.5),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 5),
              Text(
                'Allowed range: 000 – 225 seconds',
                style: TextStyle(
                  fontSize: 10.5,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.50),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildValue(int value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '${value}s',
        style: TextStyle(
          color: accent,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  OutlineInputBorder _border(
    ColorScheme scheme, {
    Color? color,
    double width = 1,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: color ?? scheme.outlineVariant.withValues(alpha: 0.60),
        width: width,
      ),
    );
  }

  Widget _buildSaveBar(ColorScheme scheme, SyncStatus status) {
    final isSyncing = status == SyncStatus.syncing;
    Color buttonColor = scheme.primary;
    String buttonText = 'Save Delay';
    IconData buttonIcon = Icons.check_rounded;

    if (status == SyncStatus.updated) {
      buttonColor = Colors.green;
      buttonText = 'Updated';
    } else if (status == SyncStatus.failed) {
      buttonColor = scheme.error;
      buttonText = 'Failed (Retry)';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
        ),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isSyncing ? null : _save,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: buttonColor,
              foregroundColor: scheme.onPrimary,
              disabledBackgroundColor: buttonColor.withValues(alpha: 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: isSyncing
                  ? const SizedBox(
                      key: ValueKey('loading'),
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      key: ValueKey('save'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(buttonIcon, size: 20),
                        const SizedBox(width: 7),
                        Text(
                          isSyncing ? 'Updating...' : buttonText,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
