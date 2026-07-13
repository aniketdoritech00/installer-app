import 'package:flutter/material.dart';

class SmsProtocolUpdatePage extends StatefulWidget {
  const SmsProtocolUpdatePage({super.key});

  @override
  State<SmsProtocolUpdatePage> createState() => _SmsProtocolUpdatePageState();
}

class _SmsProtocolUpdatePageState extends State<SmsProtocolUpdatePage> {
  String? selectedSmsCode;
  final TextEditingController _templateController = TextEditingController();
  final Map<String, Map<String, dynamic>> smsData = {
    "LOGIN_OTP": {
      "template": "Your OTP is {OTP}. Do not share it.",
      "icon": Icons.lock_outline_rounded,
      "color": Colors.blue,
      "variables": ["{OTP}"]
    },
    "ALERT_POWER_FAIL": {
      "template": "Alert! Power failure at {SITE_NAME}. Time: {TIME}",
      "icon": Icons.power_off_rounded,
      "color": Colors.red,
      "variables": ["{SITE_NAME}", "{TIME}"]
    },
    "ALERT_POWER_RESTORE": {
      "template": "Power restored at {SITE_NAME}. Time: {TIME}",
      "icon": Icons.power_rounded,
      "color": Colors.green,
      "variables": ["{SITE_NAME}", "{TIME}"]
    },
    "DEVICE_OFFLINE": {
      "template": "Device {DEVICE_ID} is offline. Last seen: {TIMESTAMP}",
      "icon": Icons.wifi_off_rounded,
      "color": Colors.orange,
      "variables": ["{DEVICE_ID}", "{TIMESTAMP}"]
    },
    "DEVICE_ONLINE": {
      "template": "Device {DEVICE_ID} is now online.",
      "icon": Icons.wifi_rounded,
      "color": Colors.teal,
      "variables": ["{DEVICE_ID}"]
    },
  };

  String _currentHint = "Select SMS code to see template hint";
  Color _currentColor = Colors.grey;
  IconData _currentIcon = Icons.sms_outlined;

  final List<String> smsCodes = [
    "LOGIN_OTP",
    "ALERT_POWER_FAIL",
    "ALERT_POWER_RESTORE",
    "DEVICE_OFFLINE",
    "DEVICE_ONLINE",
  ];

  void _updateTemplate() {
    if (selectedSmsCode == null) {
      _showMsg("Please select SMS Code", isError: true);
      return;
    }

    if (_templateController.text.trim().isEmpty) {
      _showMsg("SMS template cannot be empty", isError: true);
      return;
    }

    // 🔥 API call here
    debugPrint("SMS Code: $selectedSmsCode");
    debugPrint("Template: ${_templateController.text}");

    _showMsg("SMS template updated successfully", isError: false);
  }

  void _showMsg(String msg, {required bool isError}) {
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
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: isError ? Colors.orange.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _showVariablesDialog() {
    if (selectedSmsCode == null) return;

    final variables = smsData[selectedSmsCode]?['variables'] as List<String>? ?? [];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.code_rounded, color: _currentColor),
            const SizedBox(width: 12),
            const Text("Available Variables"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "You can use these variables in your template:",
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ...variables.map((variable) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _currentColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      variable,
                      style: TextStyle(
                        color: _currentColor,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 16),
            Text(
              "These will be replaced with actual values when SMS is sent.",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _templateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: const Text(
          "SMS Protocol Templates",
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        //backgroundColor: Colors.transparent,
        elevation: 0,
       // foregroundColor: Theme.of(context).colorScheme.primary,
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.purple.shade50,
              Colors.blue.shade50,
            ],
          ),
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
                color: Colors.white.withOpacity(0.9),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.purple.shade100,
                              Colors.blue.shade100,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.message_rounded,
                          color: Colors.purple,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "SMS Protocol Templates",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Customize SMS messages for different events",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Main Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: Colors.grey.shade200,
                    width: 1,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white,
                        Colors.blue.shade50,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // SMS Code Selection
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _currentColor.withOpacity(0.1),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _currentColor.withOpacity(0.3),
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                _currentIcon,
                                color: _currentColor,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "SMS Code",
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    selectedSmsCode ?? "Select SMS Code",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: selectedSmsCode != null
                                          ? Colors.grey.shade800
                                          : Colors.grey.shade400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Dropdown
                        DropdownButtonFormField<String>(
                          value: selectedSmsCode,
                          isExpanded: true,
                          decoration: InputDecoration(
                            hintText: "Select SMS Code",
                            hintStyle: TextStyle(color: Colors.grey.shade500),
                            prefixIcon: Icon(Icons.code_rounded,
                                color: Colors.grey.shade600),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.blue),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          items: smsCodes.map((code) {
                            final data = smsData[code]!;
                            return DropdownMenuItem<String>(
                              value: code,
                              child: Row(
                                children: [
                                  Icon(data['icon'] as IconData,
                                      color: data['color'] as Color, size: 20),
                                  const SizedBox(width: 12),
                                  Text(
                                    code.toLowerCase(),
                                    style: TextStyle(
                                      color: Colors.grey.shade800,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (data['variables'] != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (data['color'] as Color)
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "${(data['variables'] as List).length} var",
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: data['color'] as Color,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedSmsCode = value;
                              if (value != null) {
                                final data = smsData[value]!;
                                _currentHint = data['template'] as String;
                                _currentColor = data['color'] as Color;
                                _currentIcon = data['icon'] as IconData;
                                _templateController.clear();
                              } else {
                                _currentHint =
                                "Select SMS code to see template hint";
                                _currentColor = Colors.grey;
                                _currentIcon = Icons.sms_outlined;
                              }
                            });
                          },
                        ),

                        const SizedBox(height: 24),

                        // Template Editor Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "SMS Template",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Customize the message template",
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                            if (selectedSmsCode != null)
                              IconButton(
                                onPressed: _showVariablesDialog,
                                icon: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _currentColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.help_outline_rounded,
                                    color: _currentColor,
                                    size: 20,
                                  ),
                                ),
                                tooltip: "View available variables",
                              ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Template Editor
                        TextField(
                          controller: _templateController,
                          maxLines: 6,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade800,
                            fontFamily: 'monospace',
                          ),
                          decoration: InputDecoration(
                            hintText: _currentHint,
                            hintStyle: TextStyle(
                              color: Colors.grey.shade500,
                              fontFamily: 'monospace',
                            ),
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: _currentColor),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Variables Preview
                        if (selectedSmsCode != null)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (smsData[selectedSmsCode]?['variables']
                            as List<String>? ??
                                [])
                                .map((variable) => GestureDetector(
                              onTap: () {
                                final cursorPos =
                                    _templateController.selection.baseOffset;
                                final newText =
                                    _templateController.text;
                                final newTextWithVariable =
                                    newText.substring(0, cursorPos) +
                                        variable +
                                        newText.substring(cursorPos);
                                _templateController.text =
                                    newTextWithVariable;
                                _templateController.selection =
                                    TextSelection.fromPosition(
                                      TextPosition(
                                          offset: cursorPos +
                                              variable.length),
                                    );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _currentColor.withOpacity(0.1),
                                  borderRadius:
                                  BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _currentColor.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.add_circle_outline_rounded,
                                      color: _currentColor,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      variable,
                                      style: TextStyle(
                                        color: _currentColor,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ))
                                .toList(),
                          ),

                        const SizedBox(height: 32),

                        // Update Button
                        SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _updateTemplate,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _currentColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 2,
                              shadowColor: _currentColor.withOpacity(0.3),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.update_rounded),
                                const SizedBox(width: 10),
                                const Text(
                                  "Update Template",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (selectedSmsCode != null) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      selectedSmsCode!.toLowerCase(),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Info Section
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade200,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: Colors.purple,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  "Templates support variables like {OTP}, {SITE_NAME}, etc. These will be replaced with actual values when SMS is sent.",
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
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
              ),

              const SizedBox(height: 40),

              // SMS Codes List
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
                          const Icon(Icons.list_alt_rounded,
                              color: Colors.purple),
                          const SizedBox(width: 12),
                          Text(
                            "Available SMS Codes",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ...smsCodes.map((code) {
                        final data = smsData[code]!;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (data['color'] as Color).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                data['icon'] as IconData,
                                color: data['color'] as Color,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              code,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            subtitle: Text(
                              data['template'] as String,
                              style: TextStyle(color: Colors.grey.shade600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: (data['color'] as Color).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "${(data['variables'] as List).length} vars",
                                style: TextStyle(
                                  color: data['color'] as Color,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            onTap: () {
                              setState(() {
                                selectedSmsCode = code;
                                final data = smsData[code]!;
                                _currentHint = data['template'] as String;
                                _currentColor = data['color'] as Color;
                                _currentIcon = data['icon'] as IconData;
                                _templateController.clear();
                              });
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// import 'package:flutter/material.dart';
//
// class SmsProtocolUpdatePage extends StatefulWidget {
//   const SmsProtocolUpdatePage({super.key});
//
//   @override
//   State<SmsProtocolUpdatePage> createState() => _SmsProtocolUpdatePageState();
// }
//
// class _SmsProtocolUpdatePageState extends State<SmsProtocolUpdatePage> {
//   String? selectedSmsCode;
//   final TextEditingController _templateController = TextEditingController();
//   final Map<String, String> smsHintMap = {
//     "LOGIN_OTP": "Your OTP is {OTP}. Do not share it.",
//     "ALERT_POWER_FAIL": "Alert! Power failure at {SITE_NAME}.",
//     "ALERT_POWER_RESTORE": "Power restored at {SITE_NAME}.",
//     "DEVICE_OFFLINE": "Device {DEVICE_ID} is offline.",
//     "DEVICE_ONLINE": "Device {DEVICE_ID} is online.",
//   };
//   String _currentHint = "Select SMS code to see template hint";
//
//   final List<String> smsCodes = [
//     "LOGIN_OTP",
//     "ALERT_POWER_FAIL",
//     "ALERT_POWER_RESTORE",
//     "DEVICE_OFFLINE",
//     "DEVICE_ONLINE",
//   ];
//
//   void _updateTemplate() {
//     if (selectedSmsCode == null) {
//       _showMsg("Please select SMS Code");
//       return;
//     }
//
//     if (_templateController.text.trim().isEmpty) {
//       _showMsg("SMS template cannot be empty");
//       return;
//     }
//
//     // 🔥 API call here
//     debugPrint("SMS Code: $selectedSmsCode");
//     debugPrint("Template: ${_templateController.text}");
//
//     _showMsg("SMS template updated successfully");
//   }
//
//   void _showMsg(String msg) {
//     ScaffoldMessenger.of(context)
//         .showSnackBar(SnackBar(content: Text(msg)));
//   }
//
//   @override
//   void dispose() {
//     _templateController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//           automaticallyImplyLeading: true,
//           title: const Text("Update SMS Protocol Template")),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Card(
//           elevation: 3,
//           shape:
//           RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//           child: Padding(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   "SMS Code",
//                   style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
//                 ),
//                 const SizedBox(height: 8),
//                 DropdownButtonFormField<String>(
//                   value: selectedSmsCode,
//                   isExpanded: true,
//                   decoration: const InputDecoration(
//                     border: OutlineInputBorder(),
//                     hintText: "Select SMS Code",
//                   ),
//                   items: smsCodes
//                       .map(
//                         (code) => DropdownMenuItem(
//                       value: code,
//                       child: Text(code),
//                     ),
//                   )
//                       .toList(),
//                   onChanged: (value) {
//                     setState(() {
//                       selectedSmsCode = value;
//                       _currentHint = smsHintMap[value] ??
//                           "Enter SMS protocol template";
//                       _templateController.clear();
//                     });
//
//                     // 🔁 Optional: fetch existing template by SMS code
//                   },
//                 ),
//                 const SizedBox(height: 16),
//                 const Text(
//                   "SMS Protocol Template",
//                   style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
//                 ),
//                 const SizedBox(height: 8),
//                 TextField(
//                   controller: _templateController,
//                   maxLines: 4,
//                   decoration: InputDecoration(
//                     hintText:
//                     _currentHint,
//                     border: const OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 SizedBox(
//                   width: double.infinity,
//                   child: ElevatedButton(
//                     onPressed: _updateTemplate,
//                     child: const Text("Update Template"),
//                   ),
//                 )
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
