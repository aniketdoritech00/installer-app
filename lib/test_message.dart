import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:flutter/material.dart';
import 'package:another_telephony/telephony.dart';
import 'package:permission_handler/permission_handler.dart';

class SendCommandPage extends StatefulWidget {
  final String phoneNo;
  final String? passcode;
  final String? protectionType;

  const SendCommandPage({
    super.key,
    required this.phoneNo,
    this.passcode,
    this.protectionType,
  });

  @override
  State<SendCommandPage> createState() => _SendCommandPageState();
}

class _SendCommandPageState extends State<SendCommandPage> {
  final Telephony _telephony = Telephony.instance;
  final TextEditingController _commandCtrl = TextEditingController();

  bool _sending = false;
  String? _sendStatus;
  String? _responseMessage;

  @override
  void initState() {
    super.initState();
    _initSmsListener();
  }

  @override
  void dispose() {
    _commandCtrl.dispose();
    super.dispose();
  }

  /// Checks and requests necessary permissions
  Future<bool> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.sms,
      Permission.phone,
    ].request();

    return statuses[Permission.sms]!.isGranted &&
        statuses[Permission.phone]!.isGranted;
  }

  void _initSmsListener() async {
    final hasPermission = await _requestPermissions();
    if (!hasPermission) {
      _showSnack("SMS permissions are required to receive responses.");
      return;
    }

    _telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) {
        // Filter: only show message if it comes from the target device
        // Note: Normalize phone numbers (strip spaces/country codes) if comparison fails
        if (message.address != null &&
            message.address!.contains(widget.phoneNo.replaceAll(' ', ''))) {
          setState(() {
            _responseMessage = message.body;
          });
        }
      },
      listenInBackground: false,
    );
  }

  Future<void> _sendCommand() async {
    final command = _commandCtrl.text.trim();
    if (command.isEmpty) {
      _showSnack("Please enter a command");
      return;
    }

    final hasPermission = await _requestPermissions();
    if (!hasPermission) {
      _showSnack("SMS permission denied");
      return;
    }

    setState(() {
      _sending = true;
      _sendStatus = "Sending...";
      _responseMessage = null;
    });

    // Prepare message with passcode if required
    String finalMessage = command;
    if (widget.protectionType?.toLowerCase() == "passcode" &&
        widget.passcode != null && widget.passcode!.isNotEmpty) {
      finalMessage = "${widget.passcode} $command";
    }

    try {
      await SimSmsService.sendSms(
        phoneNumber: widget.phoneNo,
        message: finalMessage,
        statusListener: (status) {
          print('sms sent status => $status');
        },
      );
      // await _telephony.sendSms(
      //   to: widget.phoneNo,
      //   message: finalMessage,
      // );

      setState(() {
        _sendStatus = "Command sent. Waiting for response...";
      });
    } catch (e) {
      setState(() {
        _sendStatus = "Error: ${e.toString()}";
      });
      _showSnack("Failed to send SMS");
    } finally {
      setState(() => _sending = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Send Command"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 0,
              color: Colors.blue.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  "Sending to: ${widget.phoneNo}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _commandCtrl,
              decoration: const InputDecoration(
                labelText: "Command",
                hintText: "e.g., LOCK, UNLOCK, STATUS",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.terminal),
              ),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _sending ? null : _sendCommand,
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16)),
              icon: _sending
                  ? const SizedBox(width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
              label: Text(_sending ? "SENDING..." : "SEND COMMAND"),
            ),
            const SizedBox(height: 20),
            if (_sendStatus != null)
              Text(
                _sendStatus!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _sendStatus!.contains("Error") ? Colors.red : Colors
                      .blueGrey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            const Divider(height: 40),
            const Row(
              children: [
                Icon(Icons.history, size: 20),
                SizedBox(width: 8),
                Text(
                  "Device Response",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _responseMessage ?? "Waiting for response from device...",
                style: TextStyle(
                  fontSize: 15,
                  color: _responseMessage == null ? Colors.grey : Colors
                      .black87,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// import 'package:flutter/material.dart';
// import 'package:another_telephony/telephony.dart';
// import 'package:permission_handler/permission_handler.dart';
//
// class SendCommandPage extends StatefulWidget {
//   final String phoneNo;
//   final String? passcode;
//   final String? protectionType;
//
//   const SendCommandPage({
//     super.key,
//     required this.phoneNo,
//     this.passcode,
//     this.protectionType,
//   });
//
//   @override
//   State<SendCommandPage> createState() => _SendCommandPageState();
// }
//
// class _SendCommandPageState extends State<SendCommandPage> {
//   final Telephony _telephony = Telephony.instance;
//   final TextEditingController _commandCtrl = TextEditingController();
//
//   bool _sending = false;
//   String? _sendStatus;
//   String? _responseMessage;
//
//   @override
//   void initState() {
//     super.initState();
//     _startListeningSms();
//   }
//
//   Future<bool> _hasPermission() async {
//     final sms = await Permission.sms.status;
//     final phone = await Permission.phone.status;
//     return sms.isGranted && phone.isGranted;
//   }
//   void _startListeningSms() async {
//     print("[DEBUG] _startListeningSms called");
//     final hasPermission = await _hasPermission();
//     print("[DEBUG] SMS/Phone permission granted? $hasPermission");
//
//     if (!hasPermission) {
//       print("[DEBUG] Permission not granted, exiting listener");
//       return;
//     }
//     _telephony.listenIncomingSms(
//       onNewMessage: (SmsMessage message) {
//         print("[DEBUG] Incoming SMS: address=${message.address}, body=${message.body}");
//         // Filter later
//         setState(() {
//           _responseMessage = message.body;
//         });
//       },
//       listenInBackground: false ,
//     );
//
//     // _telephony.listenIncomingSms(
//     //   onNewMessage: (SmsMessage message) {
//     //     print("[DEBUG] Incoming SMS received: address=${message.address}, body=${message.body}");
//     //
//     //     // Filter only device response
//     //     if (message.address == widget.phoneNo) {
//     //       print("[DEBUG] SMS matches device phone number: ${widget.phoneNo}");
//     //       setState(() {
//     //         _responseMessage = message.body;
//     //       });
//     //     } else {
//     //       print("[DEBUG] SMS from other number: ${message.address}");
//     //     }
//     //   },
//     //   listenInBackground: false,
//     // );
//
//     print("[DEBUG] SMS listener initialized");
//   }
//
//   Future<void> _sendCommand() async {
//     final command = _commandCtrl.text.trim();
//     print("[DEBUG] _sendCommand called with command: '$command'");
//
//     if (command.isEmpty) {
//       _showSnack("Enter command");
//       print("[DEBUG] Command empty, returning");
//       return;
//     }
//
//     final hasPermission = await _hasPermission();
//     print("[DEBUG] SMS/Phone permission granted? $hasPermission");
//
//     if (!hasPermission) {
//       _showSnack("SMS permission not granted");
//       print("[DEBUG] Permission denied, cannot send SMS");
//       return;
//     }
//
//     setState(() {
//       _sending = true;
//       _sendStatus = null;
//       _responseMessage = null;
//     });
//
//     String message = command;
//     // Uncomment if passcode logic needed
//     // if (widget.protectionType?.toLowerCase() == "passcode" &&
//     //     widget.passcode != null) {
//     //   message = "${widget.passcode} $command";
//     // }
//
//     try {
//       print("[DEBUG] Sending SMS to ${widget.phoneNo} with message: '$message'");
//       await _telephony.sendSms(
//         to: widget.phoneNo,
//         message: message,
//       );
//
//       setState(() {
//         _sendStatus = "Command sent. Waiting for response...";
//       });
//       print("[DEBUG] SMS send function completed successfully");
//
//     } catch (e) {
//       setState(() {
//         _sendStatus = "Failed to send SMS: $e";
//       });
//       print("[DEBUG] Error sending SMS: $e");
//     } finally {
//       setState(() => _sending = false);
//       print("[DEBUG] _sendCommand finished, _sending=false");
//     }
//   }
//
//   void _showSnack(String msg) {
//     print("[DEBUG] Showing snack: $msg");
//     ScaffoldMessenger.of(context)
//         .showSnackBar(SnackBar(content: Text(msg)));
//   }
//
//   //
//   // void _startListeningSms() async {
//   //   final hasPermission = await _hasPermission();
//   //   if (!hasPermission) return;
//   //
//   //   _telephony.listenIncomingSms(
//   //     onNewMessage: (SmsMessage message) {
//   //       // Filter only device response
//   //       if (message.address == widget.phoneNo) {
//   //         setState(() {
//   //           _responseMessage = message.body;
//   //         });
//   //       }
//   //     },
//   //     listenInBackground: false,
//   //   );
//   // }
//   //
//   // Future<void> _sendCommand() async {
//   //   final command = _commandCtrl.text.trim();
//   //   if (command.isEmpty) {
//   //     _showSnack("Enter command");
//   //     return;
//   //   }
//   //
//   //   final hasPermission = await _hasPermission();
//   //   if (!hasPermission) {
//   //     _showSnack("SMS permission not granted");
//   //     return;
//   //   }
//   //
//   //   setState(() {
//   //     _sending = true;
//   //     _sendStatus = null;
//   //     _responseMessage = null;
//   //   });
//   //
//   //   String message = command;
//   //   // if (widget.protectionType?.toLowerCase() == "passcode" &&
//   //   //     widget.passcode != null) {
//   //   //   message = "${widget.passcode} $command";
//   //   // }
//   //
//   //   try {
//   //     await _telephony.sendSms(
//   //       to: widget.phoneNo,
//   //       message: message,
//   //     );
//   //
//   //     setState(() {
//   //       _sendStatus = " Command sent. Waiting for response...";
//   //     });
//   //   } catch (e) {
//   //     setState(() {
//   //       _sendStatus = "Failed to send SMS: $e";
//   //     });
//   //   } finally {
//   //     setState(() => _sending = false);
//   //   }
//   // }
//   //
//   // void _showSnack(String msg) {
//   //   ScaffoldMessenger.of(context)
//   //       .showSnackBar(SnackBar(content: Text(msg)));
//   // }
//   //
//   // @override
//   // void dispose() {
//   //   _commandCtrl.dispose();
//   //   super.dispose();
//   // }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Send Command")),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             TextFormField(
//               controller: _commandCtrl,
//               decoration: const InputDecoration(
//                 labelText: "Command",
//                 hintText: "LOCK / UNLOCK / STATUS",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 16),
//
//             ElevatedButton.icon(
//               onPressed: _sending ? null : _sendCommand,
//               icon: const Icon(Icons.send),
//               label: Text(_sending ? "Sending..." : "Send Command"),
//             ),
//
//             const SizedBox(height: 16),
//
//             if (_sendStatus != null)
//               Text(
//                 _sendStatus!,
//                 textAlign: TextAlign.center,
//                 style: const TextStyle(fontWeight: FontWeight.w500),
//               ),
//
//             const Divider(height: 32),
//
//             const Text(
//               "Device Response",
//               style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//             ),
//
//             const SizedBox(height: 8),
//
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.grey),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Text(
//                 _responseMessage ?? "Waiting for response...",
//                 style: TextStyle(
//                   color: _responseMessage == null
//                       ? Colors.grey
//                       : Colors.black,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
