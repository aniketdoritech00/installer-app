import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/shared_preference/save_protection_mode.dart';
import 'package:di_cqur/views/settings/widget/appbar_with_subtitle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../constants/dropdowns_list.dart';
import '../../cubits/controls/controls_cubit.dart';
import '../../cubits/site/site_cubit.dart';

class ProtectionModePage extends StatefulWidget {
  final String simNumber;
  final String siteName;

  const ProtectionModePage({
    super.key,
    required this.simNumber,
    required this.siteName,
  });

  @override
  _ProtectionModePageState createState() => _ProtectionModePageState();
}

class _ProtectionModePageState extends State<ProtectionModePage>
    with WidgetsBindingObserver {
  String? _selectedMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadProtectionMode();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [ProtectionModePage] Resumed - Refreshing status");
      _loadProtectionMode();
    }
  }

  Future<void> _loadProtectionMode() async {
    await AppPreferences.reload();
    final mode = await SaveProtectionMode().getProtectionMode(widget.simNumber);
    print("Saved protection mode $mode");
    setState(() {
      _selectedMode = mode ?? DropdownsList.securityOptions[0];
    });
  }

  Future<void> _updateProtectionMode() async {
    if (_selectedMode == null) return;

    int modeValue;

    switch (_selectedMode) {
      case "Caller ID":
        modeValue = 0;
        break;

      case "Passcode":
        modeValue = 1;
        break;

      case "ID-Passcode":
        modeValue = 2;
        break;

      default:
        return;
    }

    await context.read<ControlCubit>().changeProtectionMode(
      widget.simNumber,
      modeValue.toString(),
    );

    await context.read<SiteCubit>().updateProtectionMode(
      widget.simNumber,
      _selectedMode!,
    );

    _handleUpdate();
  }

  @override
  Widget build(BuildContext context) {
    // Accessing theme data for dynamic styling
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: "Protection Mode",
          subtitle: widget.siteName,
        ), //const Text("Protection Mode"),
        // Note: AppBar styling is handled in your AppTheme class
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Update Protection Mode",
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "SIM: ${widget.simNumber}",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Choose how you would like to verify your identity.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 30),

              // The Dropdown Menu
              DropdownButtonFormField<String>(
                initialValue: _selectedMode,
                // Styling pulled from AppTheme.inputDecorationTheme
                decoration: const InputDecoration(
                  labelText: "Protection Type",
                  prefixIcon: Icon(Icons.security),
                ),
                dropdownColor: theme.canvasColor,
                // Ensures dropdown list matches theme
                items: DropdownsList.securityOptions.map((String mode) {
                  return DropdownMenuItem<String>(
                    value: mode,
                    child: Text(
                      mode,
                      style: TextStyle(color: colorScheme.onSurface),
                    ),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _selectedMode = newValue;
                  });
                },
              ),

              const Spacer(),

              // Action Button
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _selectedMode == DropdownsList.securityOptions[0]
                      ? null // Automatically uses theme.disabledColor
                      : () {
                          _updateProtectionMode();
                        },
                  child: const Text(
                    "Update Mode",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleUpdate() {
    // Access the current theme's color scheme
    final colorScheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        // Optional: makes it look more modern
        content: Text(
          "Mode updated to $_selectedMode",
          style: TextStyle(
            color: colorScheme.onPrimary,
            // Ensures text is visible on the primary color
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pop(context);
    });
  }
}
