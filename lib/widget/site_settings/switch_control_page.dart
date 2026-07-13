import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/views/settings/widgte/appbar_with_subtitle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/schedule_prefs.dart';
import '../../db/db_model/settings_model/zone_status_check.dart';
import '../../model/schedule_model.dart';
import '../../repository/site_repo.dart';
import '../../repository/zone_lable_repo.dart';
import '../../repository/zone_status_repo.dart';

class AutoSwitchControlPage extends StatefulWidget {
  final simNumber;
  final siteName;

  const AutoSwitchControlPage({
    super.key,
    required this.simNumber,
    required this.siteName,
  });

  @override
  State<AutoSwitchControlPage> createState() => _AutoSwitchControlPageState();
}

class _AutoSwitchControlPageState extends State<AutoSwitchControlPage> {
  // Switch states
  bool _isAutoModeEnabled = false;
  bool _isMondayEnabled = true;
  bool _isTuesdayEnabled = true;
  bool _isWednesdayEnabled = true;
  bool _isThursdayEnabled = true;
  bool _isFridayEnabled = true;
  bool _isSaturdayEnabled = false;
  bool _isSundayEnabled = false;

  // Time controllers
  TimeOfDay? _switchOnTime;
  TimeOfDay? _switchOffTime;

  // Date picker status
  bool _isOnTimeSelected = false;
  bool _isOffTimeSelected = false;

  // Device selector
  //String? _selectedDevice;
  // final List<String> _devices = [
  //   // 'Living Room Lights',
  //   // 'Bedroom AC',
  //   // 'Kitchen Exhaust',
  //   // 'Garden Lights',
  //   // 'Security Lights',
  // ];
  List<ZoneSetting> zones = [];
  // Schedule list
  final List<Map<String, dynamic>> _schedules = [];

  @override
  void initState() {
    super.initState();
    // Initialize with default times
    _switchOnTime = const TimeOfDay(hour: 18, minute: 30); // 6:30 PM
    _switchOffTime = const TimeOfDay(hour: 23, minute: 0); // 11:00 PM
    // loadZones();
    _loadSchedules();
    // if (zones.isNotEmpty) {
    //   _selectedDevice = widget.siteName;//zones.first.name;
    // }
    autoSwitchControlPage();
    _isOnTimeSelected = true;
    _isOffTimeSelected = true;
  }

  Future<void> autoSwitchControlPage() async {
    final mode = await SchedulePrefs.getAutoSwitchControl(
      simNumber: widget.simNumber,
    );
    setState(() {
      _isAutoModeEnabled = mode;
    });
  }
  Future<void> _loadSchedules() async {
    debugPrint('================ SCHEDULE LOAD START ================');
    debugPrint('SIM Number: ${widget.simNumber}');

    final schedules =
    await SchedulePrefs.getSchedules(widget.simNumber);

    debugPrint('Schedules Count: ${schedules.length}');

    for (final schedule in schedules) {
      debugPrint(
        '''
Schedule:
  id       : ${schedule.id}
  device   : ${schedule.device}
  onTime   : ${schedule.onTime}
  offTime  : ${schedule.offTime}
  days     : ${schedule.days}
  isActive : ${schedule.isActive}
''',
      );
    }

    setState(() {
      _schedules.clear();

      _schedules.addAll(
        schedules.map(
              (e) => {
            'id': e.id,
            'device': e.device,
            'onTime': e.onTime,
            'offTime': e.offTime,
            'days': e.days,
            'isActive': e.isActive,
          },
        ),
      );
    });

    debugPrint('Local _schedules Count: ${_schedules.length}');
    debugPrint('Local _schedules Data: $_schedules');
    debugPrint('================ SCHEDULE LOAD END =================');
  }
  //
  // Future<void> _loadSchedules() async {
  //   final schedules = await SchedulePrefs.getSchedules(widget.simNumber);
  //
  //   setState(() {
  //     _schedules.clear();
  //
  //     _schedules.addAll(
  //       schedules.map(
  //         (e) => {
  //           'id': e.id,
  //           'device': e.device,
  //           'onTime': e.onTime,
  //           'offTime': e.offTime,
  //           'days': e.days,
  //           'isActive': e.isActive,
  //         },
  //       ),
  //     );
  //   });
  // }

  Future<void> _selectOnTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _switchOnTime ?? TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _switchOnTime) {
      setState(() {
        _switchOnTime = picked;
        _isOnTimeSelected = true;
      });
    }
  }

  Future<void> _selectOffTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _switchOffTime ?? TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.orange,
              onPrimary: Colors.white,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _switchOffTime) {
      setState(() {
        _switchOffTime = picked;
        _isOffTimeSelected = true;
      });
    }
  }

  void _addSchedule() async {
    if (_switchOnTime == null || _switchOffTime == null) {
      _showMessage('Please select both ON and OFF times', isError: true);
      return;
    }

    // if (_selectedDevice == null) {
    //   _showMessage('Please select a device', isError: true);
    //   return;
    // }

    // Check if ON time is before OFF time
    final onTimeInMinutes = _switchOnTime!.hour * 60 + _switchOnTime!.minute;
    final offTimeInMinutes = _switchOffTime!.hour * 60 + _switchOffTime!.minute;

    if (offTimeInMinutes <= onTimeInMinutes) {
      _showMessage('OFF time must be after ON time', isError: true);
      return;
    }

    final List<String> selectedDays = [];
    if (_isMondayEnabled) selectedDays.add('Mon');
    if (_isTuesdayEnabled) selectedDays.add('Tue');
    if (_isWednesdayEnabled) selectedDays.add('Wed');
    if (_isThursdayEnabled) selectedDays.add('Thu');
    if (_isFridayEnabled) selectedDays.add('Fri');
    if (_isSaturdayEnabled) selectedDays.add('Sat');
    if (_isSundayEnabled) selectedDays.add('Sun');

    if (selectedDays.isEmpty) {
      _showMessage('Please select at least one day', isError: true);
      return;
    }

    final newSchedule = {
      'device': widget.siteName,
      // 'onTime': _switchOnTime,
      // 'offTime': _switchOffTime,
      'onTime': _switchOnTime!.hour * 60 + _switchOnTime!.minute,
      'offTime': _switchOffTime!.hour * 60 + _switchOffTime!.minute,
      'days': selectedDays,
      'isActive': true,
      'id': DateTime.now().millisecondsSinceEpoch,
    };

    // setState(() {
    //   _schedules.add(newSchedule);
    // });
    setState(() {
      _schedules.add(newSchedule);
    });

    await _saveSchedules();
    _showMessage('Schedule added successfully', isError: false);
  }

  Future<void> _saveSchedules() async {
    final schedules = _schedules.map((e) {
      return ScheduleModel(
        id: e['id'],
        device: e['device'],
        onTime: e['onTime'],//.toString(),
        offTime: e['offTime'],//.toString(),
        // onTime: e['onTime'].format(context),
        // offTime: e['offTime'].format(context),
        days: List<String>.from(e['days']),
        isActive: e['isActive'],
      );
    }).toList();

    await SchedulePrefs.saveSchedules(
      simNumber: widget.simNumber.toString(),
      schedules: schedules,
    );
  }

  // void _toggleSchedule(int index) {
  //   setState(() {
  //     _schedules[index]['isActive'] = !_schedules[index]['isActive'];
  //   });
  // }
  // void _deleteSchedule(int index) async {
  //   setState(() {
  //     _schedules.removeAt(index);
  //   });
  //
  //   await _saveSchedules();
  // }
  TimeOfDay minutesToTimeOfDay(int totalMinutes) {
    return TimeOfDay(hour: totalMinutes ~/ 60, minute: totalMinutes % 60);
  }

  String formatMinutes(int totalMinutes) {
    final time = minutesToTimeOfDay(totalMinutes);

    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }
  //
  // void _toggleSchedule(int index) async {
  //   setState(() {
  //     _schedules[index]['isActive'] = !_schedules[index]['isActive'];
  //   });
  //
  //   await _saveSchedules();
  //   context.read<ControlCubit>().autoSwitch(widget.simNumber, vale)
  //   if (_schedules[index]['isActive']) {
  //     _showMessage('Schedule activated', isError: false);
  //   } else {
  //     _showMessage('Schedule deactivated', isError: false);
  //   }
  //
  // }
  void _toggleSchedule(int index) async {
    setState(() {
      _schedules[index]['isActive'] =
      !_schedules[index]['isActive'];
    });

    await _saveSchedules();

    final schedule = _schedules[index];

    final value =
        '${schedule['isActive'] ? 1 : 0} '
        '${minutesToHHMMSS(schedule['onTime'])} '
        '${minutesToHHMMSS(schedule['offTime'])} '
        '${daysToNumbers(List<String>.from(schedule['days']))}';

    debugPrint('Auto Switch Command: $value');

    context.read<ControlCubit>().autoSwitch(
      widget.simNumber,
      value,
    );

    _showMessage(
      schedule['isActive']
          ? 'Schedule activated'
          : 'Schedule deactivated',
      isError: false,
    );
  }
  void _deleteSchedule(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.red),
            SizedBox(width: 12),
            Text('Delete Schedule'),
          ],
        ),
        content: const Text('Are you sure you want to delete this schedule?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() {
                _schedules.removeAt(index);
              });
              await _saveSchedules();
              _showMessage('Schedule deleted', isError: false);
            },
            style: ElevatedButton.styleFrom(
              // backgroundColor: Colors.red,
              // foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message, {required bool isError}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? colorScheme.error : colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final hour = tod.hourOfPeriod;
    final minute = tod.minute.toString().padLeft(2, '0');
    final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Widget _buildDaySelector(String day, bool value, Function(bool) onChanged) {
    final Map<String, dynamic> dayData = {
      'Mon': {'label': 'M', 'color': Colors.blue},
      'Tue': {'label': 'T', 'color': Colors.green},
      'Wed': {'label': 'W', 'color': Colors.orange},
      'Thu': {'label': 'T', 'color': Colors.purple},
      'Fri': {'label': 'F', 'color': Colors.red},
      'Sat': {'label': 'S', 'color': Colors.teal},
      'Sun': {'label': 'S', 'color': Colors.pink},
    };

    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: value ? dayData[day]!['color'] : Colors.grey.shade200,
          shape: BoxShape.circle,
          border: Border.all(
            color: value ? dayData[day]!['color'] : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            dayData[day]!['label'],
            style: TextStyle(
              color: value ? Colors.white : Colors.grey.shade600,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: AppBarTitleWithSubtitle(
          title: "Auto Switch Control",
          subtitle: widget.siteName,
        ),
        // const Text(
        //   'Auto Switch Control',
        //   style: TextStyle(fontWeight: FontWeight.w600),
        // ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            // gradient: LinearGradient(
            //   begin: Alignment.topCenter,
            //   end: Alignment.bottomCenter,
            //   colors: [
            //     Colors.blue.shade50,
            //     Colors.purple.shade50,
            //   ],
            // ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                // Header Card
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  color: colorScheme.surface.withOpacity(0.9),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.blue.shade100,
                                Colors.purple.shade100,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isAutoModeEnabled
                                ? Icons.autorenew_rounded
                                : Icons.schedule_rounded,
                            color: colorScheme.primary,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Automated Switch Control',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _isAutoModeEnabled
                                    ? 'Auto mode is active'
                                    : 'Schedule your device operations',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: colorScheme.onSurface.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: _isAutoModeEnabled,
                          onChanged: (value) {
                            SchedulePrefs.setAutoSwitchControl(
                              simNumber: widget.simNumber,
                              isAutoModeEnabled: value,
                            );
                            setState(() => _isAutoModeEnabled = value);
                          },
                          activeColor: colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                if (_isAutoModeEnabled) ...[
                  // Main Control Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: Colors.grey.shade200, width: 1),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colorScheme.surface,
                            colorScheme.primaryContainer.withOpacity(0.4),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Device Selection
                            RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Selected Device: ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  TextSpan(
                                    text: widget.siteName ?? 'Select Device',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Text(
                            //   widget.siteName != null? 'Selected Device: ${widget.siteName}' : 'Select Device',
                            //   style: TextStyle(
                            //     fontSize: 16,
                            //     fontWeight: FontWeight.w600,
                            //     color: Theme.of(context).colorScheme.onSurface,
                            //   ),
                            // ),
                            const SizedBox(height: 8),

                            // DropdownButtonFormField<String>(
                            //   menuMaxHeight: 400,
                            //   isExpanded: true,
                            //   borderRadius: BorderRadius.circular(12),
                            //   value: _selectedDevice,
                            //   decoration: InputDecoration(
                            //
                            //     hintText: 'Choose device',
                            //     hintStyle: TextStyle(
                            //       color: Colors.grey.shade500,
                            //     ),
                            //     prefixIcon: Icon(
                            //       Icons.devices_rounded,
                            //       color: colorScheme.primary,
                            //     ),
                            //     border: OutlineInputBorder(
                            //       borderRadius: BorderRadius.circular(12),
                            //       borderSide: BorderSide(
                            //         color: theme.dividerColor,
                            //       ),
                            //     ),
                            //     enabledBorder: OutlineInputBorder(
                            //       borderRadius: BorderRadius.circular(12),
                            //       borderSide: BorderSide(
                            //         color: theme.dividerColor,
                            //       ),
                            //     ),
                            //     focusedBorder: OutlineInputBorder(
                            //       borderRadius: BorderRadius.circular(12),
                            //       borderSide: BorderSide(
                            //         color: colorScheme.primary,
                            //       ),
                            //     ),
                            //     filled: true,
                            //     fillColor: colorScheme.surface,
                            //   ),
                            //   items: zones.map((device) {
                            //     return DropdownMenuItem<String>(
                            //       value: device.name,
                            //       child: Row(
                            //         children: [
                            //           const Icon(
                            //             Icons.device_hub_rounded,
                            //             size: 20,
                            //           ),
                            //           const SizedBox(width: 12),
                            //           Text(device.name),
                            //         ],
                            //       ),
                            //     );
                            //   }).toList(),
                            //   onChanged: (value) {
                            //     setState(() => _selectedDevice = value);
                            //   },
                            // ),
                            const SizedBox(height: 24),

                            // Time Selection Section
                            Text(
                              'Schedule Timing',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Set when to turn the device ON and OFF',
                              style: TextStyle(
                                fontSize: 14,
                                color: colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Time Pickers Row
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTimePickerCard(
                                    label: 'Switch ON Time',
                                    time: _switchOnTime,
                                    isSelected: _isOnTimeSelected,
                                    icon: Icons.power_settings_new_rounded,
                                    iconColor: Colors.green,
                                    onTap: () => _selectOnTime(context),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildTimePickerCard(
                                    label: 'Switch OFF Time',
                                    time: _switchOffTime,
                                    isSelected: _isOffTimeSelected,
                                    icon: Icons.power_off_rounded,
                                    iconColor: Colors.red,
                                    onTap: () => _selectOffTime(context),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Days Selector
                            Text(
                              'Select Days',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Choose days for this schedule',
                              style: TextStyle(
                                fontSize: 14,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Days Grid
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceVariant,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: theme.dividerColor),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildDaySelector(
                                        'Mon',
                                        _isMondayEnabled,
                                        (value) => setState(
                                          () => _isMondayEnabled = value,
                                        ),
                                      ),
                                      _buildDaySelector(
                                        'Tue',
                                        _isTuesdayEnabled,
                                        (value) => setState(
                                          () => _isTuesdayEnabled = value,
                                        ),
                                      ),
                                      _buildDaySelector(
                                        'Wed',
                                        _isWednesdayEnabled,
                                        (value) => setState(
                                          () => _isWednesdayEnabled = value,
                                        ),
                                      ),
                                      _buildDaySelector(
                                        'Thu',
                                        _isThursdayEnabled,
                                        (value) => setState(
                                          () => _isThursdayEnabled = value,
                                        ),
                                      ),
                                      _buildDaySelector(
                                        'Fri',
                                        _isFridayEnabled,
                                        (value) => setState(
                                          () => _isFridayEnabled = value,
                                        ),
                                      ),
                                      _buildDaySelector(
                                        'Sat',
                                        _isSaturdayEnabled,
                                        (value) => setState(
                                          () => _isSaturdayEnabled = value,
                                        ),
                                      ),
                                      _buildDaySelector(
                                        'Sun',
                                        _isSundayEnabled,
                                        (value) => setState(
                                          () => _isSundayEnabled = value,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        color: Colors.blue.shade600,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Tap on days to select/deselect',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 32),

                            // Add Schedule Button
                            SizedBox(
                              height: 56,
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _addSchedule,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 2,
                                  shadowColor: colorScheme.primary.withOpacity(
                                    0.3,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_alert_rounded),
                                    SizedBox(width: 10),
                                    Text(
                                      'Add Schedule',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Active Schedules
                  if (_schedules.isNotEmpty) ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Active Schedules',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_schedules.length}',
                                style: TextStyle(
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ..._schedules.asMap().entries.map((entry) {
                          final index = entry.key;
                          final schedule = entry.value;
                          return _buildScheduleCard(index, schedule);
                        }),
                      ],
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Info Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'How it works',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildInfoItem(
                            'Devices will automatically turn ON/OFF at scheduled times',
                            Icons.autorenew_rounded,
                          ),
                          _buildInfoItem(
                            'Schedules work even when the app is closed',
                            Icons.phonelink_lock_rounded,
                          ),
                          _buildInfoItem(
                            'You can have multiple schedules for same device',
                            Icons.layers_rounded,
                          ),
                          _buildInfoItem(
                            'Disable auto mode to turn off all schedules',
                            Icons.toggle_off_rounded,
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // Auto Mode Disabled State
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: Colors.grey.shade200, width: 1),
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colorScheme.surface,
                            colorScheme.surfaceVariant,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.toggle_off_rounded,
                              color: Colors.grey.shade400,
                              size: 64,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Auto Mode is Disabled',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Enable auto mode to create and manage automated schedules for your devices.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colorScheme.onSurface.withOpacity(0.7),
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 32),
                          SizedBox(
                            width: 200,
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() => _isAutoModeEnabled = true);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade600,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.power_settings_new_rounded),
                                  SizedBox(width: 10),
                                  Text('Enable Auto Mode'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimePickerCard({
    required String label,
    required TimeOfDay? time,
    required bool isSelected,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? iconColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.access_time_rounded,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              time != null ? _formatTimeOfDay(time) : 'Not set',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: time != null
                    ? Theme.of(context).colorScheme.onSurface
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap to set time',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleCard(int index, Map<String, dynamic> schedule) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          color: schedule['isActive']
              ? colorScheme.surface
              : colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: schedule['isActive']
                ? colorScheme.primary.withOpacity(0.2)
                : theme.dividerColor,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        schedule['isActive']
                            ? Icons.device_hub_rounded
                            : Icons.device_hub_outlined,
                        color: schedule['isActive'] ? Colors.blue : Colors.grey,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        schedule['device'],
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: schedule['isActive']
                              ? Colors.grey.shade800
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Switch.adaptive(
                        value: schedule['isActive'],
                        onChanged: (value) => _toggleSchedule(index),
                        activeColor: Colors.blue,
                        // Correct way to set thumbIcon
                        thumbIcon: MaterialStateProperty.resolveWith<Icon?>((
                          Set<MaterialState> states,
                        ) {
                          if (states.contains(MaterialState.selected)) {
                            return const Icon(Icons.check, size: 14);
                          }
                          return null;
                        }),
                      ),
                      IconButton(
                        onPressed: () => _deleteSchedule(index),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.grey.shade500,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.power_settings_new_rounded,
                          size: 14,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formatMinutes(
                            schedule['onTime'],
                          ), //  _formatTimeOfDay(schedule['onTime']),
                          style: TextStyle(
                            color: Colors.green.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.power_off_rounded,
                          size: 14,
                          color: Colors.red,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formatMinutes(
                            schedule['offTime'],
                          ), //_formatTimeOfDay(schedule['offTime']),
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (schedule['days'] as List<String>).map((day) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      day,
                      style: TextStyle(
                        color: Colors.blue.shade800,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(String text, IconData icon) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colorScheme.primary, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String minutesToHHMMSS(int totalMinutes) {
    final hour = totalMinutes ~/ 60;
    final minute = totalMinutes % 60;

    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}:00';
  }

  String daysToNumbers(List<String> days) {
    const dayMap = {
      'Sun': '1',
      'Mon': '2',
      'Tue': '3',
      'Wed': '4',
      'Thu': '5',
      'Fri': '6',
      'Sat': '7',
    };

    return days
        .map((e) => dayMap[e] ?? '')
        .where((e) => e.isNotEmpty)
        .join(',');
  }
}
