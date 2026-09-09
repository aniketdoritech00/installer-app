import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DialSettingsPage extends StatefulWidget {
  final String simNumber;
  final String siteName;

  const DialSettingsPage({
    required this.siteName,
    required this.simNumber,
    super.key,
  });

  @override
  State<DialSettingsPage> createState() => _DialSettingsPageState();
}

class _DialSettingsPageState extends State<DialSettingsPage> with WidgetsBindingObserver {
  final TextEditingController _dialCountController = TextEditingController();
  final TextEditingController _retryCountController = TextEditingController();

  int _dialCount = 2;
  int _retryCount = 5;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSavedSettings();
    _refreshSyncStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [DialSettingsPage] Resumed - Refreshing status");
      _loadSavedSettings();
      _refreshSyncStatus();
    }
  }

  void _refreshSyncStatus() {
    context.read<SyncTimeCubit>().checkStatus(
          widget.simNumber,
          ConfigType.dialSettings,
        );
  }

  Future<void> _loadSavedSettings() async {
    try {
      await AppPreferences.reload();
      final prefs = await SharedPreferences.getInstance();
      final savedDialCount = prefs.getInt('dial_count_${widget.simNumber}');
      final savedRetryCount = prefs.getInt('retry_count_${widget.simNumber}');

      if (savedDialCount != null && savedRetryCount != null) {
        setState(() {
          _dialCount = savedDialCount;
          _retryCount = savedRetryCount;
          _dialCountController.text = _dialCount.toString();
          _retryCountController.text = _retryCount.toString();
        });
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    final syncCubit = context.read<SyncTimeCubit>();
    if (syncCubit.state.getStatus(widget.simNumber, ConfigType.dialSettings) ==
        SyncStatus.syncing)
      return;

    final controlCubit = context.read<ControlCubit>();

    syncCubit.startSync(widget.simNumber, ConfigType.dialSettings);
    await controlCubit.dialCount(widget.simNumber, '$_dialCount,$_retryCount');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('dial_count_${widget.simNumber}', _dialCount);
    await prefs.setInt('retry_count_${widget.simNumber}', _retryCount);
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
    _dialCountController.dispose();
    _retryCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return CustomScaffold(
      title: "Dial Settings",
      subtitle: widget.siteName,
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) {
          final status = state.getStatus(
            widget.simNumber,
            ConfigType.dialSettings,
          );
          if (status == SyncStatus.updated) {
            _showMessage("Dial settings updated successfully");
          } else if (status == SyncStatus.failed) {
            _showMessage("Sync Failed: No response from panel", error: true);
          }
        },
        builder: (context, state) {
          final status = state.getStatus(
            widget.simNumber,
            ConfigType.dialSettings,
          );
          final isSyncing = status == SyncStatus.syncing;

          if (_isLoading)
            return const Center(child: CircularProgressIndicator());

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildCountSection(
                  "Dial Count",
                  "Number of dial attempts",
                  _dialCountController,
                  _dialCount,
                  Icons.call_made,
                  Colors.blue,
                  (val) => setState(() => _dialCount = val),
                  () {
                    if (_dialCount > 0) setState(() => _dialCount--);
                    _dialCountController.text = '$_dialCount';
                  },
                  () {
                    if (_dialCount < 9) setState(() => _dialCount++);
                    _dialCountController.text = '$_dialCount';
                  },
                ),
                const SizedBox(height: 20),
                _buildCountSection(
                  "Retry Count",
                  "Number of retries for failed calls",
                  _retryCountController,
                  _retryCount,
                  Icons.repeat,
                  Colors.orange,
                  (val) => setState(() => _retryCount = val),
                  () {
                    if (_retryCount > 0) setState(() => _retryCount--);
                    _retryCountController.text = '$_retryCount';
                  },
                  () {
                    if (_retryCount < 9) setState(() => _retryCount++);
                    _retryCountController.text = '$_retryCount';
                  },
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: isSyncing ? null : _saveSettings,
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
                                : 'Save Dial Settings',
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

  Widget _buildCountSection(
    String title,
    String subtitle,
    TextEditingController controller,
    int value,
    IconData icon,
    Color color,
    ValueChanged<int> onChanged,
    VoidCallback onDecrement,
    VoidCallback onIncrement,
  ) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) {
                      int val = int.tryParse(v) ?? 0;
                      if (val < 0) val = 0;
                      if (val > 9) val = 9;
                      onChanged(val);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Row(
                  children: [
                    IconButton(
                      onPressed: onDecrement,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$value',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: onIncrement,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
