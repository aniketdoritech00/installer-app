import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';

class SetAlarmTimePage extends StatefulWidget {
  final String simNumber;

  const SetAlarmTimePage({required this.simNumber, super.key});

  @override
  State<SetAlarmTimePage> createState() => _SetAlarmTimePageState();
}

class _SetAlarmTimePageState extends State<SetAlarmTimePage> with WidgetsBindingObserver {
  final TextEditingController _alarmTimeController = TextEditingController();
  int _alarmTime = 10;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _getData();
    _refreshSyncStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [SetAlarmTimePage] Resumed - Refreshing status");
      _getData();
      _refreshSyncStatus();
    }
  }

  void _refreshSyncStatus() {
    context.read<SyncTimeCubit>().checkStatus(
          widget.simNumber,
          ConfigType.alarmTime,
        );
  }

  Future<void> _getData() async {
    await AppPreferences.reload();
    _alarmTime = await AppPreferences.get(
      '${PreferenceKeys.alarmTime}${widget.simNumber}',
      10,
    );
    _alarmTimeController.text = '$_alarmTime';
    if (mounted) setState(() => _isLoading = false);
  }

  void _incrementAlarmTime() {
    if (_alarmTime < 255) {
      setState(() {
        _alarmTime++;
        _alarmTimeController.text = _alarmTime.toString();
      });
    }
  }

  void _decrementAlarmTime() {
    if (_alarmTime > 0) {
      setState(() {
        _alarmTime--;
        _alarmTimeController.text = _alarmTime.toString();
      });
    }
  }

  Future<void> _saveAlarmTime() async {
    final syncCubit = context.read<SyncTimeCubit>();
    if (syncCubit.state.getStatus(widget.simNumber, ConfigType.alarmTime) ==
        SyncStatus.syncing)
      return;

    final controlCubit = context.read<ControlCubit>();

    syncCubit.startSync(widget.simNumber, ConfigType.alarmTime);
    await controlCubit.alarmTime(
      widget.simNumber,
      _alarmTime.toString().padLeft(3, '0'),
    );

    await AppPreferences.put(
      '${PreferenceKeys.alarmTime}${widget.simNumber}',
      _alarmTime,
    );
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _alarmTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CustomScaffold(
      title: "Set Alarm Time",
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) {
          final status = state.getStatus(
            widget.simNumber,
            ConfigType.alarmTime,
          );
          if (status == SyncStatus.updated) {
            _showMessage("Alarm time updated successfully");
          } else if (status == SyncStatus.failed) {
            _showMessage("Sync Failed: No response from panel", error: true);
          }
        },
        builder: (context, state) {
          final status = state.getStatus(
            widget.simNumber,
            ConfigType.alarmTime,
          );
          final isSyncing = status == SyncStatus.syncing;

          if (_isLoading)
            return const Center(child: CircularProgressIndicator());

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                TextField(
                  controller: _alarmTimeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Alarm Time (Minutes)",
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    int val = int.tryParse(value) ?? 0;
                    if (val < 0) val = 0;
                    if (val > 255) val = 255;
                    setState(() {
                      _alarmTime = val;
                    });
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _decrementAlarmTime,
                      icon: const Icon(Icons.remove),
                    ),
                    Text(
                      '$_alarmTime',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: _incrementAlarmTime,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: isSyncing ? null : _saveAlarmTime,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: status == SyncStatus.updated
                          ? Colors.green
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: isSyncing
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            status == SyncStatus.updated
                                ? 'Updated'
                                : 'Save Alarm Time',
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
