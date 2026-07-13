 import 'package:flutter/material.dart';

class UpdateNumbersPage extends StatefulWidget {
  final simNumber;
  const UpdateNumbersPage({required this.simNumber , super.key});

  @override
  State<UpdateNumbersPage> createState() => _UpdateNumbersPageState();
}

class _UpdateNumbersPageState extends State<UpdateNumbersPage> {
  final _primaryController = TextEditingController();
  final _secondaryController = TextEditingController();
  final _monitoringController = TextEditingController();

  @override
  void dispose() {
    _primaryController.dispose();
    _secondaryController.dispose();
    _monitoringController.dispose();
    super.dispose();
  }

  void _updateNumber(String type, String value) {
    if (value.isEmpty || value.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text("Enter valid 10 digit $type number"),
            ],
          ),
        //  backgroundColor: Colors.orange.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    // 🔥 API call goes here
    debugPrint("$type number updated: $value");

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline,
                color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text("$type number updated successfully"),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );

    // Haptic feedback
    // HapticFeedback.lightImpact(); // Uncomment if you want haptic feedback
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: const Text(
          "Update Contact Numbers",
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      //  backgroundColor: Colors.transparent,
        elevation: 0,
      //  foregroundColor: Theme.of(context).colorScheme.primary,
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade50,
              Colors.indigo.shade50,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              // Header Info Card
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
                              Colors.blue.shade100,
                              Colors.indigo.shade100,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.contacts_rounded,
                          color: Colors.indigo,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Emergency Contacts",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Update contact numbers for different purposes",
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

              // Primary Number Card
              _numberCard(
                title: "Primary Number",
                subtitle: "Main contact for critical alerts",
                controller: _primaryController,
                onUpdate: () =>
                    _updateNumber("Primary", _primaryController.text),
                icon: Icons.star_rounded,
                iconColor: Colors.blueAccent,
                cardColor: Colors.amber.shade50,
              ),

              const SizedBox(height: 20),

              // Secondary Number Card
              _numberCard(
                title: "Secondary Number",
                subtitle: "Backup contact for notifications",
                controller: _secondaryController,
                onUpdate: () =>
                    _updateNumber("Secondary", _secondaryController.text),
                icon: Icons.backup_rounded,
                iconColor: Colors.blueAccent,
                cardColor: Colors.blue.shade50,
              ),

              const SizedBox(height: 20),

              // Monitoring Number Card
              _numberCard(
                title: "Monitoring Center",
                subtitle: "24/7 monitoring service contact",
                controller: _monitoringController,
                onUpdate: () =>
                    _updateNumber("Monitoring", _monitoringController.text),
                icon: Icons.security_rounded,
                iconColor: Colors.blueAccent,
                cardColor: Colors.green.shade50,
              ),

              const SizedBox(height: 32),

              // Update All Button
              // Container(
              //   padding: const EdgeInsets.all(20),
              //   decoration: BoxDecoration(
              //     color: Colors.white,
              //     borderRadius: BorderRadius.circular(20),
              //     boxShadow: [
              //       BoxShadow(
              //         color: Colors.blue.withOpacity(0.1),
              //         blurRadius: 20,
              //         spreadRadius: 2,
              //       ),
              //     ],
              //   ),
              //   child: Column(
              //     children: [
              //       Row(
              //         mainAxisAlignment: MainAxisAlignment.center,
              //         children: [
              //           Icon(
              //             Icons.update_rounded,
              //             color: Colors.blue.shade600,
              //             size: 24,
              //           ),
              //           const SizedBox(width: 12),
              //           Text(
              //             "Update All Numbers",
              //             style: TextStyle(
              //               fontSize: 18,
              //               fontWeight: FontWeight.w600,
              //               color: Colors.blueAccent,
              //             ),
              //           ),
              //         ],
              //       ),
              //       const SizedBox(height: 16),
              //       Text(
              //         "Update all contact numbers at once",
              //         style: TextStyle(
              //           color: Colors.grey.shade600,
              //         ),
              //       ),
              //       const SizedBox(height: 20),
              //       SizedBox(
              //         height: 56,
              //         child: ElevatedButton(
              //           onPressed: () {
              //             if (_primaryController.text.isNotEmpty &&
              //                 _primaryController.text.length == 10 &&
              //                 _secondaryController.text.isNotEmpty &&
              //                 _secondaryController.text.length == 10 &&
              //                 _monitoringController.text.isNotEmpty &&
              //                 _monitoringController.text.length == 10) {
              //               _updateNumber("All", "numbers");
              //             } else {
              //               ScaffoldMessenger.of(context).showSnackBar(
              //                 SnackBar(
              //                   content: Row(
              //                     children: [
              //                       const Icon(Icons.warning_amber_rounded,
              //                           color: Colors.white, size: 20),
              //                       const SizedBox(width: 10),
              //                       const Text(
              //                           "Please fill all numbers correctly"),
              //                     ],
              //                   ),
              //                  // backgroundColor: Colors.orange.shade600,
              //                 ),
              //               );
              //             }
              //           },
              //           style: ElevatedButton.styleFrom(
              //             // backgroundColor: Colors.indigo.shade600,
              //             // foregroundColor: Colors.white,
              //             shape: RoundedRectangleBorder(
              //               borderRadius: BorderRadius.circular(16),
              //             ),
              //             elevation: 2,
              //             shadowColor: Colors.indigo.withOpacity(0.3),
              //           ),
              //           child: Row(
              //             mainAxisAlignment: MainAxisAlignment.center,
              //             children: [
              //               const Icon(Icons.update_rounded),
              //               const SizedBox(width: 10),
              //               const Text(
              //                 "Update All Contacts",
              //                 style: TextStyle(
              //                   fontSize: 16,
              //                   fontWeight: FontWeight.w600,
              //                 ),
              //               ),
              //             ],
              //           ),
              //         ),
              //       ),
              //     ],
              //   ),
              // ),

             // const SizedBox(height: 40),

              // Info Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.grey.shade200,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.blue.shade600,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "All numbers will receive alerts and notifications based on their priority level.",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberCard({
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required VoidCallback onUpdate,
    required IconData icon,
    required Color iconColor,
    required Color cardColor,
  }) {
    return Card(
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
              cardColor,
              Colors.white,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with Icon
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: iconColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: iconColor.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      icon,
                      color: iconColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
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

              const SizedBox(height: 20),

              // Phone Input Field
              TextField(
                controller: controller,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade800,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: "Enter 10-digit mobile number",
                  hintStyle: TextStyle(color: Colors.grey.shade500),
                  prefixIcon: Container(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.phone_android_rounded,
                          color: iconColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "+91",
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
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
                    borderSide: BorderSide(color: iconColor),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  counterText: "",
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                ),
              ),

              const SizedBox(height: 20),

              // Update Button
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: onUpdate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: iconColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                    shadowColor: iconColor.withOpacity(0.3),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.update_rounded),
                      const SizedBox(width: 10),
                      Text(
                        "Update $title",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Quick Actions
              if (controller.text.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: () {
                        // Copy to clipboard
                        // Clipboard.setData(ClipboardData(text: controller.text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(Icons.copy_all_rounded,
                                    color: Colors.white, size: 20),
                                const SizedBox(width: 10),
                                const Text("Number copied to clipboard"),
                              ],
                            ),
                            backgroundColor: Colors.green.shade600,
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.copy_all_rounded,
                        color: Colors.grey.shade600,
                        size: 20,
                      ),
                      tooltip: "Copy number",
                    ),
                    IconButton(
                      onPressed: () {
                        // Clear field
                        controller.clear();
                        setState(() {});
                      },
                      icon: Icon(
                        Icons.clear_rounded,
                        color: Colors.grey.shade600,
                        size: 20,
                      ),
                      tooltip: "Clear field",
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}


// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// class UpdateNumbersPage extends StatefulWidget {
//   const UpdateNumbersPage({super.key});
//
//   @override
//   State<UpdateNumbersPage> createState() => _UpdateNumbersPageState();
// }
//
// class _UpdateNumbersPageState extends State<UpdateNumbersPage> {
//   final _primaryController = TextEditingController();
//   final _secondaryController = TextEditingController();
//   final _monitoringController = TextEditingController();
//
//   @override
//   void dispose() {
//     _primaryController.dispose();
//     _secondaryController.dispose();
//     _monitoringController.dispose();
//     super.dispose();
//   }
//
//   void _updateNumber(String type, String value) {
//     if (value.isEmpty || value.length != 10) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Enter valid 10 digit $type number")),
//       );
//       return;
//     }
//
//     // 🔥 API call goes here
//     debugPrint("$type number updated: $value");
//
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text("$type number updated successfully")),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//           automaticallyImplyLeading: true,
//           title: const Text("Update Contact Numbers")),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: SingleChildScrollView(
//           child: Column(
//             children: [
//               _numberCard(
//                 title: "Primary Number",
//                 controller: _primaryController,
//                 onUpdate: () =>
//                     _updateNumber("Primary", _primaryController.text),
//               ),
//               const SizedBox(height: 16),
//               _numberCard(
//                 title: "Secondary Number",
//                 controller: _secondaryController,
//                 onUpdate: () =>
//                     _updateNumber("Secondary", _secondaryController.text),
//               ),
//               const SizedBox(height: 16),
//               _numberCard(
//                 title: "Monitoring Number",
//                 controller: _monitoringController,
//                 onUpdate: () =>
//                     _updateNumber("Monitoring", _monitoringController.text),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _numberCard({
//     required String title,
//     required TextEditingController controller,
//     required VoidCallback onUpdate,
//   }) {
//     return Material(
//       elevation: 2,
//       borderRadius: BorderRadius.circular(14),
//       child: Padding(
//         padding: const EdgeInsets.all(14),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(title,
//                 style:
//                 const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
//             const SizedBox(height: 10),
//             TextField(
//               controller: controller,
//               keyboardType: TextInputType.phone,
//               maxLength: 10,
//               decoration: const InputDecoration(
//                 hintText: "Enter 10 digit number",
//                 counterText: "",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 12),
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 onPressed: onUpdate,
//                 child: const Text("Update"),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
