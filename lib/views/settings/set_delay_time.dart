import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/input_formater.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubits/controls/controls_cubit.dart';

/// =======================
/// SET DELAY PAGE
/// =======================

class SetDelayPage extends StatefulWidget {
  final String simNumber;

  const SetDelayPage({required this.simNumber, super.key});

  @override
  State<SetDelayPage> createState() => _SetDelayPageState();
}

class _SetDelayPageState extends State<SetDelayPage> {
  final TextEditingController _entryDelayController = TextEditingController();

  final TextEditingController _exitDelayController = TextEditingController();

  int _entryDelay = 0;
  int _exitDelay = 0;

  @override
  void initState() {
    super.initState();
    _getData();
    // _exitDelayController.text = _exitDelay.toString();
  }

  void _getData() async {
     _entryDelay = await AppPreferences.get('${PreferenceKeys.entryDelay}${widget.simNumber}', 60);

     _exitDelay = await AppPreferences.get('${PreferenceKeys.entryExit}${widget.simNumber}', 60);

    print("delay =========> $_entryDelay $_exitDelay");

    _entryDelayController.text = "$_entryDelay";
    _exitDelayController.text = "$_exitDelay";
  }

  void _saveDelay() async {
    final cubit = context.read<ControlCubit>();

    /// Send format => entry,exit
    cubit.delayTime(
      widget.simNumber,
      "${_entryDelay.toString().padLeft(3, '0')},${_exitDelay.toString().padLeft(3, '0')}",
    );

    await AppPreferences.put(
      '${PreferenceKeys.entryDelay}${widget.simNumber}',
      _entryDelayController.text,
    );
    await AppPreferences.put(
      '${PreferenceKeys.entryExit}${widget.simNumber}',
      _exitDelayController.text,
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Delay updated successfully")));
  }

  @override
  void dispose() {
    _entryDelayController.dispose();
    _exitDelayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Set Delay")),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              /// ENTRY DELAY
              TextField(
                controller: _entryDelayController,
                keyboardType: TextInputType.number,
                inputFormatters: AppInputFormatters.delayCount,
                decoration: const InputDecoration(
                  labelText: "Entry Delay (000-225)",
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
        
                  setState(() {
                    _entryDelay = int.tryParse(value)??00;
        
        
                    _entryDelayController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _entryDelayController.text.length),
                    );
                  });
                },
              ),
        
              const SizedBox(height: 20),
        
              /// EXIT DELAY
              TextField(
                controller: _exitDelayController,
                keyboardType: TextInputType.number,
                inputFormatters: AppInputFormatters.delayCount,
                decoration: const InputDecoration(
                  labelText: "Exit Delay (000-225)",
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
        
                  _exitDelay = int.tryParse(value)??00;
        
                  _exitDelayController.value = TextEditingValue(
                    text: value,
                    selection: TextSelection.collapsed(offset: value.length),
                  );
        
                  setState(() {});
                },
              ),
        
              const Spacer(),
        
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveDelay,
                  child: const Text("Save Delay"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
