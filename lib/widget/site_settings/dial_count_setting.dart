import 'package:di_cqur/cubits/controls/controls_cubit.dart';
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

class _DialSettingsPageState extends State<DialSettingsPage> {
  final TextEditingController _dialCountController = TextEditingController();
  final TextEditingController _retryCountController = TextEditingController();

  int _dialCount = 0;
  int _retryCount = 0;
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _dialCountController.text = _dialCount.toString();
    _retryCountController.text = _retryCount.toString();
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    setState(() => _isLoading = true);

    try {
      // Try to load from SharedPreferences first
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
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveToLocalStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('dial_count_${widget.simNumber}', _dialCount);
    await prefs.setInt('retry_count_${widget.simNumber}', _retryCount);
  }

  void _incrementDialCount() {
    if (_dialCount < 9) {
      setState(() {
        _dialCount++;
        _dialCountController.text = _dialCount.toString();
      });
    }
  }

  void _decrementDialCount() {
    if (_dialCount > 0) {
      setState(() {
        _dialCount--;
        _dialCountController.text = _dialCount.toString();
      });
    }
  }

  // void _incrementDialCount() {
  //   setState(() {
  //     _dialCount++;
  //     _dialCountController.text = _dialCount.toString();
  //   });
  // }
  //
  // void _decrementDialCount() {
  //   if (_dialCount > 1) {
  //     setState(() {
  //       _dialCount--;
  //       _dialCountController.text = _dialCount.toString();
  //     });
  //   }
  // }

  // void _incrementRetryCount() {
  //   setState(() {
  //     _retryCount++;
  //     _retryCountController.text = _retryCount.toString();
  //   });
  // }
  //
  // void _decrementRetryCount() {
  //   if (_retryCount > 0) {
  //     setState(() {
  //       _retryCount--;
  //       _retryCountController.text = _retryCount.toString();
  //     });
  //   }
  // }
  void _incrementRetryCount() {
    if (_retryCount < 9) {
      setState(() {
        _retryCount++;
        _retryCountController.text = _retryCount.toString();
      });
    }
  }

  void _decrementRetryCount() {
    if (_retryCount > 0) {
      setState(() {
        _retryCount--;
        _retryCountController.text = _retryCount.toString();
      });
    }
  }

  void _saveSettings() {
    // Save logic here
    final cubit = context.read<ControlCubit>();

    cubit.dialCount(widget.simNumber, '$_dialCount,$_retryCount');
    _saveToLocalStorage();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 10),
            Text('Settings saved successfully!'),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _dialCountController.dispose();
    _retryCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: "Dial Settings",
          subtitle: widget.siteName,
        ),
        // const Text(
        //   "Dial Settings",
        //   style: TextStyle(fontWeight: FontWeight.w600),
        // ),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              _showInfoDialog(context);
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [const Color(0xFF1E1E1E), const Color(0xFF121212)]
                  : [
                      Colors.blue.shade50,
                      Colors.lightBlue.shade50,
                      Colors.white,
                    ],
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      // Big Logo Section
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 22),
                        child: Column(
                          children: [
                            Container(
                              width: 140,
                              height: 120,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isDark
                                      ? [
                                          Colors.blue.shade800,
                                          Colors.blue.shade600,
                                        ]
                                      : [
                                          Colors.blue.shade400,
                                          Colors.blue.shade600,
                                        ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark
                                        ? Colors.blue.commonOpacity(0.3)
                                        : Colors.blue.commonOpacity(0.4),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.phone_in_talk_rounded,
                                color: Colors.white,
                                size: 70,
                              ),
                            ),
                            20.verticalSpace,
                            Text(
                              "Dial Configuration",
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : Colors.blue.shade800,
                              ),
                            ),
                            8.verticalSpace,
                            Text(
                              "Configure your dialing preferences",
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark
                                    ? Colors.grey.shade400
                                    : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Settings Card
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Dial Count Section
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.blue.commonOpacity(0.2)
                                          : Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.call_made,
                                      color: theme.colorScheme.primary,
                                      size: 24,
                                    ),
                                  ),
                                  12.horizontalSpace,
                                  const Text(
                                    "Dial Count",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              10.verticalSpace,

                              // Dial Count Input with Stepper
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _dialCountController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: "Number of dials",
                                        hintText: "Enter dial count",
                                        prefixIcon: const Icon(
                                          Icons.timer_outlined,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        filled: true,
                                        fillColor: isDark
                                            ? const Color(0xFF2C2C2C)
                                            : Colors.grey.shade50,
                                      ),
                                      onChanged: (value) {
                                        int val = int.tryParse(value) ?? 0;

                                        if (val < 0) val = 0;
                                        if (val > 9) val = 9;

                                        _dialCount = val;
                                        _dialCountController.text = val
                                            .toString();
                                        _dialCountController.selection =
                                            TextSelection.fromPosition(
                                              TextPosition(
                                                offset: _dialCountController
                                                    .text
                                                    .length,
                                              ),
                                            );
                                        setState(() {});
                                      },
                                      // onChanged: (value) {
                                      //   setState(() {
                                      //     _dialCount = int.tryParse(value) ?? 1;
                                      //     if (_dialCount < 1) _dialCount = 1;
                                      //   });
                                      // },
                                    ),
                                  ),
                                  8.horizontalSpace,
                                  Container(
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF2C2C2C)
                                          : Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.remove),
                                          onPressed: _decrementDialCount,
                                          color: theme.colorScheme.primary,
                                        ),
                                        Text(
                                          _dialCount.toString(),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.add),
                                          onPressed: _incrementDialCount,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              10.verticalSpace,

                              // Retry Count Section
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.orange.withOpacity(0.2)
                                          : Colors.orange.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.repeat,
                                      color: Colors.orange.shade700,
                                      size: 24,
                                    ),
                                  ),
                                  12.horizontalSpace,
                                  const Text(
                                    "Retry Count",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              10.verticalSpace,

                              // Retry Count Input with Stepper
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _retryCountController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: "Number of retries",
                                        hintText: "Enter retry count",
                                        prefixIcon: const Icon(
                                          Icons.repeat_outlined,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        filled: true,
                                        fillColor: isDark
                                            ? const Color(0xFF2C2C2C)
                                            : Colors.grey.shade50,
                                      ),
                                      onChanged: (value) {
                                        int val = int.tryParse(value) ?? 0;

                                        if (val < 0) val = 0;
                                        if (val > 9) val = 9;

                                        _retryCount = val;
                                        _retryCountController.text = val
                                            .toString();
                                        _retryCountController.selection =
                                            TextSelection.fromPosition(
                                              TextPosition(
                                                offset: _retryCountController
                                                    .text
                                                    .length,
                                              ),
                                            );
                                        setState(() {});
                                      },
                                      // onChanged: (value) {
                                      //   setState(() {
                                      //     _retryCount = int.tryParse(value) ?? 0;
                                      //     if (_retryCount < 0) _retryCount = 0;
                                      //   });
                                      // },
                                    ),
                                  ),
                                  8.horizontalSpace,
                                  Container(
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF2C2C2C)
                                          : Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.remove),
                                          onPressed: _decrementRetryCount,
                                          color: Colors.orange.shade700,
                                        ),
                                        Text(
                                          _retryCount.toString(),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.add),
                                          onPressed: _incrementRetryCount,
                                          color: Colors.orange.shade700,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              32.verticalSpace,

                              // Description
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.blue.commonOpacity(0.1)
                                      : Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: theme.colorScheme.primary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        "Dial count determines how many times the system will attempt to dial. Retry count specifies how many times to retry failed calls.",
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark
                                              ? Colors.grey.shade300
                                              : Colors.grey.shade700,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      30.verticalSpace,

                      // Save Button
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _saveSettings,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.save_rounded),
                        SizedBox(width: 10),
                        Text(
                          "Save Settings",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInfoDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info, color: Colors.blue),
            SizedBox(width: 10),
            Text("About Dial Settings"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow(
              "Dial Count",
              "Number of dial attempts per contact",
              Icons.call_made,
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              "Retry Count",
              "Number of retry attempts for failed calls",
              Icons.repeat,
            ),
          ],
        ),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Got it"),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String title, String description, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: isDark ? Colors.blue.shade200 : Colors.blue.shade700,
        ),
        12.horizontalSpace,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              4.verticalSpace,
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
