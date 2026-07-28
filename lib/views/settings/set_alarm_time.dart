import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// =======================
/// SET ALARM TIME PAGE
/// =======================

class SetAlarmTimePage extends StatefulWidget {
  final String simNumber;

  const SetAlarmTimePage({required this.simNumber, super.key});

  @override
  State<SetAlarmTimePage> createState() => _SetAlarmTimePageState();
}

class _SetAlarmTimePageState extends State<SetAlarmTimePage> {
  final TextEditingController _alarmTimeController = TextEditingController();

  int _alarmTime = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      getData();
    });
  }

  void getData() async {
    _alarmTime = await AppPreferences.get('${PreferenceKeys.alarmTime}${widget.simNumber}', 10);
    _alarmTimeController.text = '$_alarmTime';
    setState(() {});
  }

  void _incrementAlarmTime() {
    if (_alarmTime < 120) {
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

  void _saveAlarmTime() async {
    final cubit = context.read<ControlCubit>();

    /// Send only minutes
    cubit.alarmTime(widget.simNumber, _alarmTime.toString().padLeft(3, '0'));
    await AppPreferences.put('${PreferenceKeys.alarmTime}${widget.simNumber}', _alarmTime);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Alarm time updated successfully")),
    );
  }

  @override
  void dispose() {
    _alarmTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Set Alarm Time")),
      body: SafeArea(
        child: Padding(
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
                  int val = int.tryParse(value) ?? 10;
        
                  if (val < 0) val = 0;
                  if (val > 120) val = 120;
        
                  setState(() {
                    _alarmTime = val;
                    _alarmTimeController.text = val.toString();
                    _alarmTimeController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _alarmTimeController.text.length),
                    );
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
                    _alarmTime.toString(),
                    style: const TextStyle(
                      fontSize: 22,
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
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveAlarmTime,
                  child: const Text("Save Alarm Time"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
