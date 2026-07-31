import 'package:di_cqur/core/app_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';

import '../../cubits/controls/controls_cubit.dart';

class SyncTimePage extends StatefulWidget {
  final simNumber;
  const SyncTimePage({required this.simNumber, super.key});

  @override
  State<SyncTimePage> createState() => _SyncTimePageState();
}

class _SyncTimePageState extends State<SyncTimePage> {
  late Timer _timer;
  DateTime _currentTime = DateTime.now();
  bool _isSyncing = false;
  String? _lastSyncDetails;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _currentTime = DateTime.now();
      });
    });
    _loadSyncPreference();
  }
  Future<void> _loadSyncPreference() async {
    final value = await AppPreferences.getSyncTime(widget.simNumber);

    if (value.isEmpty) return;

    final parts = value.split(',');

    if (parts.length != 3) return;

    final datePart = parts[0]; // 24.02.26
    final timePart = parts[1]; // 14:35:10
    final dayNumber = int.tryParse(parts[2]) ?? 1;

    final dayName = _getDayName(dayNumber);

    setState(() {
      _lastSyncDetails =
      "Date: $datePart\nTime: $timePart\nDay: $dayName";
    });

    print("Restored Sync Time: $_lastSyncDetails");
  }
  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().substring(2);
    return '$day.$month.$year';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  String _getDayName(int day) {
    switch (day) {
      case 1:
        return 'Sunday';
      case 2:
        return 'Monday';
      case 3:
        return 'Tuesday';
      case 4:
        return 'Wednesday';
      case 5:
        return 'Thursday';
      case 6:
        return 'Friday';
      case 7:
        return 'Saturday';
      default:
        return 'Sunday';
    }
  }

  int _getDayNumber(DateTime date) {
    return date.weekday == 7 ? 1 : date.weekday + 1;
  }

  Future<void> _syncTime() async {
    final cubit = context.read<ControlCubit>();

    setState(() {
      _isSyncing = true;
    });

    Future.delayed(const Duration(seconds: 2), () async {
      final syncDetails =
          '${_formatDate(_currentTime)},${_formatTime(_currentTime)},${_getDayNumber(_currentTime)}';

      setState(() {
        _isSyncing = false;
        _lastSyncDetails = syncDetails;
      });

      cubit.syncTime(widget.simNumber, syncDetails);
      await AppPreferences.setSyncTime(widget.simNumber , syncDetails);
      _showSyncSuccess(syncDetails);
    });
  }

  void _showSyncSuccess(String details) {
    final snackBar = SnackBar(
      backgroundColor: Theme.of(context).colorScheme.primary,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Time Synced Successfully',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Details sent: $details',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Time'),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [

              // ======= YOUR COMPLETE EXISTING UI =======
              // (Nothing changed in design below)

              Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withOpacity(0.9),
                      Colors.white,
                    ],
                    stops: const [0.0, 0.3, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'CURRENT TIME',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _formatDate(_currentTime),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _formatTime(_currentTime),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _getDayName(_getDayNumber(_currentTime)),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              Icon(
                Icons.watch_later_outlined,
                size: 140,
                color: Theme.of(context).colorScheme.primary,
              ),

              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  onPressed: _isSyncing ? null : _syncTime,
                  icon: _isSyncing
                      ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                      : const Icon(Icons.sync_rounded, size: 24),
                  label: Text(
                    _isSyncing ? 'SYNCING...' : 'SYNC CURRENT TIME',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              if (_lastSyncDetails != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.2),
                    ),
                  ),
                  child: SelectableText(_lastSyncDetails!),
                ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}


// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'dart:async';
//
// import '../../cubits/controls/controls_cubit.dart';
//
// class SyncTimePage extends StatefulWidget {
//   final simNumber;
//   const SyncTimePage({required this.simNumber , super.key});
//
//   @override
//   State<SyncTimePage> createState() => _SyncTimePageState();
// }
//
// class _SyncTimePageState extends State<SyncTimePage> {
//
//   late Timer _timer;
//   DateTime _currentTime = DateTime.now();
//   bool _isSyncing = false;
//   String? _lastSyncDetails;
//
//   @override
//   void initState() {
//     super.initState();
//     // Update time every second
//     _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
//       setState(() {
//         _currentTime = DateTime.now();
//       });
//     });
//   }
//
//   @override
//   void dispose() {
//     _timer.cancel();
//     super.dispose();
//   }
//
//   String _formatDate(DateTime date) {
//     final day = date.day.toString().padLeft(2, '0');
//     final month = date.month.toString().padLeft(2, '0');
//     final year = date.year.toString().substring(2);
//     return '$day.$month.$year';
//   }
//
//   String _formatTime(DateTime date) {
//     final hour = date.hour.toString().padLeft(2, '0');
//     final minute = date.minute.toString().padLeft(2, '0');
//     final second = date.second.toString().padLeft(2, '0');
//     return '$hour:$minute:$second';
//   }
//
//   String _getDayName(int day) {
//     switch (day) {
//       case 1:
//         return 'Sunday';
//       case 2:
//         return 'Monday';
//       case 3:
//         return 'Tuesday';
//       case 4:
//         return 'Wednesday';
//       case 5:
//         return 'Thursday';
//       case 6:
//         return 'Friday';
//       case 7:
//         return 'Saturday';
//       default:
//         return 'Sunday';
//     }
//   }
//
//   int _getDayNumber(DateTime date) {
//     // Convert to 1-7 format (Sunday=1, Monday=2, ..., Saturday=7)
//     return date.weekday == 7 ? 1 : date.weekday + 1;
//   }
//
//   Future<void> _syncTime() async {
//     final cubit = context.read<ControlCubit>();
//     setState(() {
//       _isSyncing = true;
//     });
//
//     // Simulate sync process
//     Future.delayed(const Duration(seconds: 2), () {
//       final syncDetails =
//           '${_formatDate(_currentTime)},${_formatTime(_currentTime)},${_getDayNumber(_currentTime)}';
//
//       setState(() {
//         _isSyncing = false;
//         _lastSyncDetails = syncDetails;
//       });
//
//       cubit.syncTime(widget.simNumber , syncDetails);
//       // Show success message with details
//       _showSyncSuccess(syncDetails);
//
//       // In real app, send details to server/API here
//       print('Sending sync details: $syncDetails');
//     });
//   }
//
//   void _showSyncSuccess(String details) {
//     final snackBar = SnackBar(
//       backgroundColor: Theme.of(context).colorScheme.primary,
//       content: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text(
//             'Time Synced Successfully',
//             style: TextStyle(
//               color: Colors.white,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             'Details sent: $details',
//             style: TextStyle(
//               color: Colors.white.withOpacity(0.9),
//               fontSize: 12,
//             ),
//           ),
//         ],
//       ),
//       duration: const Duration(seconds: 3),
//       behavior: SnackBarBehavior.floating,
//     );
//
//     ScaffoldMessenger.of(context).showSnackBar(snackBar);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Sync Time'),
//         centerTitle: true,
//       ),
//       body: SafeArea(
//         top: false,
//         child: Padding(
//           padding: const EdgeInsets.all(20.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               // Modern gradient time display card
//               Container(
//                 width: double.infinity,
//                 height: 180,
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                     colors: [
//                       Theme.of(context).colorScheme.primary,
//                       Theme.of(context).colorScheme.primary.withOpacity(0.9),
//                       Colors.white,
//                     ],
//                     stops: const [0.0, 0.3, 1.0],
//                   ),
//                   borderRadius: BorderRadius.circular(20),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
//                       blurRadius: 15,
//                       offset: const Offset(0, 5),
//                     ),
//                   ],
//                 ),
//                 child: Padding(
//                   padding: const EdgeInsets.all(24.0),
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Text(
//                         'CURRENT TIME',
//                         style: TextStyle(
//                           fontSize: 12,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.white.withOpacity(0.9),
//                           letterSpacing: 1.2,
//                         ),
//                       ),
//                       const SizedBox(height: 8),
//                       // Date and Time in a row
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 12, vertical: 4),
//                             decoration: BoxDecoration(
//                               color: Colors.white.withOpacity(0.15),
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                             child: Text(
//                               _formatDate(_currentTime),
//                               style: const TextStyle(
//                                 fontSize: 20,
//                                 fontWeight: FontWeight.w700,
//                                 color: Colors.white,
//                               ),
//                             ),
//                           ),
//                           const SizedBox(width: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 12, vertical: 4),
//                             decoration: BoxDecoration(
//                               color: Colors.white.withOpacity(0.15),
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                             child: Text(
//                               _formatTime(_currentTime),
//                               style: const TextStyle(
//                                 fontSize: 20,
//                                 fontWeight: FontWeight.w700,
//                                 color: Colors.white,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 12),
//                       // Day information
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 16, vertical: 6),
//                             decoration: BoxDecoration(
//                               color: Colors.white,
//                               borderRadius: BorderRadius.circular(20),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: Colors.black.withOpacity(0.1),
//                                   blurRadius: 5,
//                                   offset: const Offset(0, 2),
//                                 ),
//                               ],
//                             ),
//                             child: Row(
//                               children: [
//                                 Icon(
//                                   Icons.calendar_today,
//                                   size: 16,
//                                   color: Theme.of(context).colorScheme.primary,
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   _getDayName(_getDayNumber(_currentTime)),
//                                   style: TextStyle(
//                                     fontSize: 14,
//                                     fontWeight: FontWeight.w600,
//                                     color: Theme.of(context).colorScheme.primary,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                           const SizedBox(width: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 16, vertical: 6),
//                             decoration: BoxDecoration(
//                               color: Colors.white.withOpacity(0.9),
//                               borderRadius: BorderRadius.circular(20),
//                               border: Border.all(
//                                 color: Colors.white.withOpacity(0.5),
//                                 width: 1,
//                               ),
//                             ),
//                             child: Text(
//                               'Day ${_getDayNumber(_currentTime)}',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.w600,
//                                 color: Theme.of(context).colorScheme.primary,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//
//               const SizedBox(height: 40),
//
//               // Large watch icon with animated background
//               Stack(
//                 alignment: Alignment.center,
//                 children: [
//                   Container(
//                     width: 220,
//                     height: 220,
//                     decoration: BoxDecoration(
//                       gradient: RadialGradient(
//                         center: Alignment.center,
//                         radius: 0.8,
//                         colors: [
//                           Theme.of(context).colorScheme.primary.withOpacity(0.2),
//                           Theme.of(context).colorScheme.primary.withOpacity(0.05),
//                         ],
//                       ),
//                       shape: BoxShape.circle,
//                     ),
//                   ),
//                   Container(
//                     width: 200,
//                     height: 200,
//                     decoration: BoxDecoration(
//                       color: Colors.white,
//                       shape: BoxShape.circle,
//                       boxShadow: [
//                         BoxShadow(
//                           color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
//                           blurRadius: 20,
//                           spreadRadius: 2,
//                         ),
//                       ],
//                     ),
//                     child: Icon(
//                       Icons.watch_later_outlined,
//                       size: 140,
//                       color: Theme.of(context).colorScheme.primary,
//                     ),
//                   ),
//                 ],
//               ),
//
//               const Spacer(),
//
//               // Sync button with modern style
//               Container(
//                 width: double.infinity,
//                 height: 60,
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(15),
//                   gradient: LinearGradient(
//                     begin: Alignment.centerLeft,
//                     end: Alignment.centerRight,
//                     colors: [
//                       Theme.of(context).colorScheme.primary,
//                       Theme.of(context).colorScheme.secondary,
//                     ],
//                   ),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
//                       blurRadius: 10,
//                       offset: const Offset(0, 4),
//                     ),
//                   ],
//                 ),
//                 child: ElevatedButton.icon(
//                   onPressed: _isSyncing ? null : _syncTime,
//                   icon: _isSyncing
//                       ? SizedBox(
//                     width: 24,
//                     height: 24,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 3,
//                       color: Theme.of(context).colorScheme.onPrimary,
//                     ),
//                   )
//                       : const Icon(Icons.sync_rounded, size: 24),
//                   label: Text(
//                     _isSyncing ? 'SYNCING...' : 'SYNC CURRENT TIME',
//                     style: const TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       letterSpacing: 0.5,
//                     ),
//                   ),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.transparent,
//                     shadowColor: Colors.transparent,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(15),
//                     ),
//                     padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
//                   ),
//                 ),
//               ),
//
//               const SizedBox(height: 30),
//
//               // Last sync details
//               if (_lastSyncDetails != null)
//                 AnimatedContainer(
//                   duration: const Duration(milliseconds: 300),
//                   width: double.infinity,
//                   padding: const EdgeInsets.all(20),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                       colors: [
//                         Theme.of(context).colorScheme.surfaceVariant,
//                         Theme.of(context).colorScheme.surface,
//                       ],
//                     ),
//                     borderRadius: BorderRadius.circular(15),
//                     border: Border.all(
//                       color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
//                       width: 1,
//                     ),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withOpacity(0.05),
//                         blurRadius: 8,
//                         offset: const Offset(0, 4),
//                       ),
//                     ],
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         children: [
//                           Icon(
//                             Icons.check_circle,
//                             color: Theme.of(context).colorScheme.primary,
//                             size: 20,
//                           ),
//                           const SizedBox(width: 8),
//                           Text(
//                             'Last Sync Details',
//                             style: TextStyle(
//                               fontSize: 16,
//                               fontWeight: FontWeight.w700,
//                               color: Theme.of(context).colorScheme.primary,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 12),
//                       Container(
//                         width: double.infinity,
//                         padding: const EdgeInsets.all(12),
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(10),
//                           border: Border.all(
//                             color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
//                           ),
//                         ),
//                         child: SelectableText(
//                           _lastSyncDetails!,
//                           style: TextStyle(
//                             fontSize: 15,
//                             fontFamily: 'Monospace',
//                             fontWeight: FontWeight.w500,
//                             color: Theme.of(context).colorScheme.onSurface,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(height: 8),
//                       Text(
//                         'Format: dd.mm.yy,hh.mm.ss,day (1-7)\n1=Sunday, 2=Monday, 3=Tuesday, 4=Wednesday, 5=Thursday, 6=Friday, 7=Saturday',
//                         style: TextStyle(
//                           fontSize: 12,
//                           color: Theme.of(context).colorScheme.outline,
//                           fontStyle: FontStyle.italic,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // Tab button widget for navigation
// class SyncTabButton extends StatelessWidget {
//   final bool isActive;
//   final VoidCallback onTap;
//
//   const SyncTabButton({
//     super.key,
//     required this.isActive,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 300),
//         padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//         decoration: BoxDecoration(
//           gradient: isActive
//               ? LinearGradient(
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//             colors: [
//               Theme.of(context).colorScheme.primary,
//               Theme.of(context).colorScheme.secondary,
//             ],
//           )
//               : null,
//           color: isActive ? null : Colors.transparent,
//           borderRadius: BorderRadius.circular(25),
//           border: Border.all(
//             color: Theme.of(context).colorScheme.primary,
//             width: isActive ? 0 : 1.5,
//           ),
//           boxShadow: isActive
//               ? [
//             BoxShadow(
//               color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
//               blurRadius: 8,
//               offset: const Offset(0, 3),
//             ),
//           ]
//               : null,
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(
//               Icons.schedule_rounded,
//               color: isActive
//                   ? Theme.of(context).colorScheme.onPrimary
//                   : Theme.of(context).colorScheme.primary,
//               size: 20,
//             ),
//             const SizedBox(width: 8),
//             Text(
//               'Sync Time',
//               style: TextStyle(
//                 color: isActive
//                     ? Theme.of(context).colorScheme.onPrimary
//                     : Theme.of(context).colorScheme.primary,
//                 fontWeight: FontWeight.w600,
//                 fontSize: 14,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
