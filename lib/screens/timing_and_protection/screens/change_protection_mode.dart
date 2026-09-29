import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/preferences/save_protection_mode.dart';
import 'package:di_cqur/screens/site_settings/widgets/appbar_with_subtitle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/core/constants/dropdowns_list.dart';
import 'package:di_cqur/core/services/panel_command_service.dart';
import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/screens/devices/devices_presentation.dart';

import 'package:di_cqur/core/utils/app_exports.dart';

class ProtectionModePage extends StatefulWidget {
  final ScreenArgs args;

  ProtectionModePage({
    super.key,
    ScreenArgs? args,
    String? simNumber,
    String? siteName,
  }) : args = args ?? ScreenArgs(simNumber: simNumber, siteName: siteName);

  String get simNumber => args.effectiveSimNumber;
  String get siteName => args.effectiveSiteName;

  @override
  State<ProtectionModePage> createState() => _ProtectionModePageState();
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
    debugPrint("Saved protection mode $mode");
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

    await sl<PanelCommandService>().changeProtectionMode(
      widget.simNumber,
      modeValue.toString(),
    );

    await SaveProtectionMode().saveProtectionMode(
      widget.simNumber,
      _selectedMode!,
    );
    await SiteRepository().updateProtectionMode(
      widget.simNumber,
      _selectedMode!,
    );
    if (mounted) {
      await context.read<DevicesDashboardCubit>().loadSites();
    }

    _handleUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: "Protection Mode",
          subtitle: widget.siteName,
        ),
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
              DropdownButtonFormField<String>(
                initialValue: _selectedMode,
                decoration: const InputDecoration(
                  labelText: "Protection Type",
                  prefixIcon: Icon(Icons.security),
                ),
                dropdownColor: theme.canvasColor,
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
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _selectedMode == DropdownsList.securityOptions[0]
                      ? null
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
    final colorScheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        content: Text(
          "Mode updated to $_selectedMode",
          style: TextStyle(
            color: colorScheme.onPrimary,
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
