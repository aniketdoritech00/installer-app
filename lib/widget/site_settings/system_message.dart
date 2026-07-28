import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/db/db_model/settings_model/zoneMasterModel.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubits/controls/controls_cubit.dart';
import '../../views/settings/widget/appbar_with_subtitle.dart';

class SendSystemMessagePage extends StatefulWidget {
  final String siteName;
  final int siteId;
  final String simNumber;

  const SendSystemMessagePage({
    required this.siteName,
    required this.simNumber,
    super.key,
    required this.siteId,
  });

  @override
  State<SendSystemMessagePage> createState() => _SendSystemMessagePageState();
}

class _SendSystemMessagePageState extends State<SendSystemMessagePage> {
  List<ZoneMasterModel> zones = [];
  bool isLoading = false;

  //ZoneMasterModel? _selectedZone;
  //String? selectedZone;
  String? selectedZoneLabel;
  int? selectedZoneIndex;
  int? zoneID;

  final TextEditingController _messageController = TextEditingController();
  int _charCount = 0;
  int _maxChars = 160; // Default GSM 7-bit max
  int _smsCount = 1;

  @override
  void initState() {
    super.initState();
    // zoneDetails();

    context.read<ZoneCubit>().loadZones(widget.siteId);
    _messageController.addListener(_updateCharCount);
  }

  // void zoneDetails() async {
  //   try {
  //     final result = await ZoneLoaderService.loadZones(widget.siteId);
  //
  //     setState(() {
  //       zones = result;
  //       isLoading = false; //  IMPORTANT
  //     });
  //   } catch (e) {
  //     debugPrint(" zoneDetails error: $e");
  //
  //     setState(() {
  //       isLoading = false; //  prevent infinite loader
  //     });
  //   }
  // }
  void _updateCharCount() {
    final text = _messageController.text;

    // Enforce 100 character limit
    if (text.length > 100) {
      final truncated = text.substring(0, 100);
      _messageController.value = TextEditingValue(
        text: truncated,
        selection: TextSelection.collapsed(offset: truncated.length),
      );
    }

    setState(() {
      _charCount = _messageController.text.length;
      _maxChars = 100; // Fixed at 100 characters
      _smsCount = 1; // Always 1 SMS
    });
  }

  Future<void> _sendAlertMessage() async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (selectedZoneIndex == null) {
      _showMessage('Please select a zone', isError: true);
      return;
    }

    if (_messageController.text.trim().isEmpty) {
      _showMessage('Please enter an System message', isError: true);
      return;
    }

    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send System Message'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildConfirmRow(
              'Zone',
              '$selectedZoneLabel (Zone $selectedZoneIndex)',
            ),
            8.verticalSpace,
            _buildConfirmRow('Message', _messageController.text),
            8.verticalSpace,
            _buildConfirmRow('SMS Parts', '$_smsCount message(s)'),
            8.verticalSpace,
            _buildConfirmRow('Characters', '$_charCount / $_maxChars'),
            16.verticalSpace,
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                  8.horizontalSpace,
                  Expanded(
                    child: Text(
                      'This System will be sent to the selected zone immediately.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('SEND ALERT'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Show sending indicator
    setState(() => isLoading = true);
    if (zoneID == null && zones.isEmpty) {
      _showMessage('Something went wrong', isError: true);
      return;
    }
    try {
      // Prepare alert data
      final alertData = {
        'simNumber': widget.simNumber,
        'zoneIndex': selectedZoneIndex,
        'zoneLabel': selectedZoneLabel,
        'message': _messageController.text.trim(),
        'timestamp': DateTime.now().toIso8601String(),
        'charCount': _charCount,
      };

      await context.read<ZoneCubit>().updateMessage(
        zoneId: zoneID!,
        message: _messageController.text.trim(),
      );
      // final cubit =;
      await context.read<ControlCubit>().alertMessage(
        widget.simNumber,
        '$selectedZoneIndex,${_messageController.text}',
      );

      // await AlertService().sendAlert(alertData);

      // Simulate API call
      await Future.delayed(const Duration(seconds: 2));

      _showMessage('Update message successfully!', isError: false);

      // Clear form after successful send
      _messageController.clear();
      setState(() {
        // selectedZone = null;
        selectedZoneLabel = null;
        selectedZoneIndex = null;
      });
    } catch (e) {
      debugPrint('Error sending System: $e');
      _showMessage('Failed to send System. Please try again.', isError: true);
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget _buildConfirmRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;

    final colorScheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            10.horizontalSpace,
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade600 : colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Send System Message',
          subtitle: widget.siteName,
        ),
        // Text(
        //   "Send System Message ${widget.siteName}" , softWrap: true,
        //   style: TextStyle(fontWeight: FontWeight.w600),
        // ),
        elevation: 0,
        centerTitle: true,
      ),
      body: BlocListener<ControlCubit, ControlState>(
        listener: (context, state) {
          setState(() {
            isLoading = state.isLoading;
          });

          debugPrint("Control loading: $isLoading");
        },
        child: BlocBuilder<ZoneCubit, ZoneState>(
          builder: (context, state) {
            /// LOADING
            if (state is ZoneLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            ///  ERROR
            if (state is ZoneError) {
              return Center(child: Text(state.message));
            }

            /// LOADED
            // if (state is ZoneLoaded) {
            //   final zones = state.zoneMap.values.toList()
            //     ..sort((a, b) =>
            //         (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));
            //
            //   if (zones.isEmpty) {
            //     return const Center(child: Text("No zones found"));
            //   }
            /// LOADED
            if (state is ZoneLoaded) {
              final zones = List<ZoneMasterModel>.from(
                state.zones,
              )..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

              if (zones.isEmpty) {
                return const Center(child: Text("No zones found"));
              }
              return SafeArea(
                top: false,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [const Color(0xFF1E1E1E), const Color(0xFF121212)]
                          : [
                              colorScheme.primary.commonOpacity(0.06),
                              colorScheme.secondary.commonOpacity(0.06),
                              Colors.white,
                            ],
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              10.horizontalSpace,
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    margin: EdgeInsets.only(top: 10),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: isDark
                                            ? [
                                                colorScheme.primary,
                                                colorScheme.secondary,
                                              ]
                                            : [
                                                colorScheme.primary,
                                                colorScheme.secondary,
                                              ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: colorScheme.primary
                                              .commonOpacity(0.3),
                                          blurRadius: 20,
                                          spreadRadius: 5,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.campaign_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  15.horizontalSpace,
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 12),
                                      Text(
                                        "Send System message",
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: isDark
                                                  ? Colors.white
                                                  : colorScheme.primary,
                                              fontSize: 16,
                                            ),
                                      ),
                                      5.horizontalSpace,
                                      Text(
                                        "Send System message to selected zone",
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: isDark
                                                  ? Colors.grey.shade400
                                                  : Colors.grey.shade600,
                                              fontSize: 12,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              // Zone Selection
                              20.verticalSpace,
                              const Text(
                                "Select Zone",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              10.verticalSpace,
                              // Zone Grid
                              if (zones.isNotEmpty)
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 8,
                                        mainAxisSpacing: 8,
                                        childAspectRatio: 1.2,
                                      ),
                                  itemCount: zones.length,
                                  itemBuilder: (context, index) {
                                    final zone = zones[index];
                                    final isSelected =
                                        selectedZoneIndex == zone.zoneIndex;
                                    final isActive = zone.isActive ?? false;

                                    return GestureDetector(
                                      onTap: isActive
                                          ? () {
                                              zoneID = zone.id;
                                              selectedZoneIndex =
                                                  zone.zoneIndex;
                                              selectedZoneLabel = zone.zoneName;
                                              setState(() {});
                                            }
                                          : null,
                                      onDoubleTap: () {
                                        context.read<ZoneCubit>().showMoreAlert(
                                          context,
                                          zone.zoneName ?? "",
                                          zone.zoneMessage ?? "",
                                        );
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? colorScheme.primary.withOpacity(
                                                  0.1,
                                                )
                                              : (isDark
                                                    ? const Color(0xFF2C2C2C)
                                                    : Colors.grey.shade50),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? colorScheme.primary
                                                : (isDark
                                                      ? Colors.grey.shade700
                                                      : Colors.grey.shade300),
                                            width: isSelected ? 2 : 1,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.location_on,
                                              color: isSelected
                                                  ? colorScheme.primary
                                                  : Colors.grey,
                                              size: 12,
                                            ),
                                            4.verticalSpace,
                                            Text(
                                              zone.zoneLabel != null
                                                  ? (zone.zoneLabel ?? "")
                                                  : (zone.zoneName ??
                                                        "No name"),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                color: isSelected
                                                    ? colorScheme.primary
                                                    : Colors.grey,
                                              ),
                                            ),
                                            4.verticalSpace,
                                            Flexible(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                    ),
                                                child: Text(
                                                  zone.zoneMessage != null
                                                      ? (zone.zoneMessage ?? "")
                                                      : "No message",
                                                  softWrap: true,

                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    fontWeight: isSelected
                                                        ? FontWeight.bold
                                                        : FontWeight.normal,
                                                    color: isSelected
                                                        ? colorScheme.primary
                                                        : Colors.grey,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (zone.zoneName !=
                                                'Zone ${zone.zoneIndex}')
                                              Text(
                                                zone.zoneName ?? "",
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: isSelected
                                                      ? colorScheme.secondary
                                                      : colorScheme.primary,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            if (!isActive)
                                              const Padding(
                                                padding: EdgeInsets.only(
                                                  top: 6,
                                                ),
                                                child: Text(
                                                  "Disabled",
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),

                              if (zones.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF2C2C2C)
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Center(
                                    child: Text('No zones available'),
                                  ),
                                ),

                              20.verticalSpace,
                            ],
                          ),
                        ),
                      ),
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        margin: EdgeInsets.zero,
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (selectedZoneIndex != null) ...[
                                16.verticalSpace,
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.commonOpacity(
                                      0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: colorScheme.primary.commonOpacity(
                                        0.3,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info,
                                        color: colorScheme.primary,
                                        size: 20,
                                      ),
                                      8.horizontalSpace,
                                      Expanded(
                                        child: Text(
                                          'Selected: Zone $selectedZoneIndex - $selectedZoneLabel',
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              15.verticalSpace,

                              // Message Input
                              const Text(
                                "System Message",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              8.verticalSpace,
                              TextField(
                                controller: _messageController,
                                minLines: 1,
                                maxLines: 5,
                                keyboardType: TextInputType.multiline,
                                maxLength: _maxChars * 3,
                                // Allow for multipart
                                decoration: InputDecoration(
                                  hintText: "Enter your system message here...",
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: colorScheme.primary,
                                      width: 2,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: isDark
                                      ? const Color(0xFF2C2C2C)
                                      : Colors.grey.shade50,
                                  counter: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _charCount > _maxChars
                                          ? Colors.red.shade100
                                          : colorScheme.primary.withOpacity(
                                              0.08,
                                            ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.sms,
                                          size: 14,
                                          color: _charCount > _maxChars
                                              ? Colors.red
                                              : colorScheme.primary,
                                        ),
                                        4.horizontalSpace,
                                        Text(
                                          '$_charCount/$_maxChars',
                                          style: TextStyle(
                                            color: _charCount > _maxChars
                                                ? Colors.red
                                                : colorScheme.primary,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 12,
                                          ),
                                        ),
                                        if (_smsCount > 1) ...[
                                          4.horizontalSpace,
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme.secondary
                                                  .withOpacity(0.15),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '$_smsCount SMS',
                                              style: TextStyle(
                                                color: colorScheme.secondary,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              12.verticalSpace,

                              // Send Button
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  onPressed: isLoading
                                      ? null
                                      : _sendAlertMessage,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colorScheme.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: isLoading
                                      ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            ),
                                            10.horizontalSpace,
                                            Text("Sending Alert..."),
                                          ],
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.send_rounded),
                                            10.horizontalSpace,
                                            Text(
                                              "SEND MESSAGE",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              16.verticalSpace,

                              // SMS Info Card
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF2C2C2C)
                                      : Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: colorScheme.primary,
                                      size: 20,
                                    ),
                                    8.horizontalSpace,
                                    Expanded(
                                      child: Text(
                                        'Maximum message length depends on your SIM carrier. '
                                        'Long messages will be split into multiple parts.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.grey.shade400
                                              : Colors.grey.shade700,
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
                      10.verticalSpace,
                    ],
                  ),
                ),
              );
            }
            return const SizedBox();
          },
        ),
      ),
    );
  }
}
