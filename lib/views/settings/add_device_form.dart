import 'package:di_cqur/constants/dropdowns_list.dart';
import 'package:di_cqur/constants/text_containts.dart';
import 'package:di_cqur/shared_preference/passcode_prefs.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/input_formater.dart';
import 'package:di_cqur/widget/button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubits/site/site_cubit.dart';
import '../../db/db_model/create_site_model.dart';
import '../../shared_preference/save_protection_mode.dart';
import '../../utils/app_confirmation_popup.dart';
import '../../widget/dropdown_widget.dart';
import '../../widget/input_feild_row.dart';

class AddDeviceForm extends StatefulWidget {
  final bool isEdit;
  final SiteMasterModel? site;
  final String? phone;

  const AddDeviceForm({super.key, this.isEdit = false, this.site, this.phone});

  @override
  State<AddDeviceForm> createState() => _AddDeviceFormState();
}

class _AddDeviceFormState extends State<AddDeviceForm> {
  // Dropdowns
  String selectedPanelType = 'Select Device Type';
  String selectedSmsProtocol = 'Select Protection Type';
  String? _numberOfZones;
  bool _saveTriggered = false;
  final List<String> _passModes = [
    'Pass + Caller Id',
    'Pass-Mode',
    'Called-Id',
  ];
  final List<String> timeZone = const [
    'GMT-12:00',
    'GMT-11:00',
    'GMT-10:00',
    'GMT-09:00',
    'GMT-08:00',
    'GMT-07:00',
    'GMT-06:00',
    'GMT-05:00',
    'GMT-04:00',
    'GMT-03:00',
    'GMT-02:00',
    'GMT-01:00',
    'GMT+00:00',
    'GMT+01:00',
    'GMT+02:00',
    'GMT+03:00',
    'GMT+04:00',
    'GMT+05:00',
    'GMT+05:30',
    'GMT+06:00',
    'GMT+07:00',
    'GMT+08:00',
    'GMT+09:00',
    'GMT+10:00',
    'GMT+11:00',
    'GMT+12:00',
  ];

  // Controllers
  final TextEditingController _siteNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _panelModelController = TextEditingController();
  final TextEditingController _simNumberController = TextEditingController();
  final TextEditingController _panelPinController = TextEditingController();
  final TextEditingController _latCtrl = TextEditingController();
  final TextEditingController _langCtrl = TextEditingController();
  final TextEditingController _timeZoneController = TextEditingController(
    text: 'GMT+05:30',
  );
  final TextEditingController _businessHoursController =
      TextEditingController();
  final TextEditingController _contactPersonController =
      TextEditingController();
  final TextEditingController _panelUserId = TextEditingController();

  //final TextEditingController _numberOfZones = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    if (widget.site == null) return;
    _setSiteData(widget.site!);
    // if (widget.phone != null) {
    //   context.read<SiteCubit>().loadSiteByPhone(widget.phone!);
    // }
  }

  void _setSiteData(SiteMasterModel site) {
    _siteNameController.text = site.siteName ?? '';
    _addressController.text = site.address ?? '';
    selectedPanelType = site.panelType;
    _panelModelController.text = site.panelModel ?? '';
    _simNumberController.text = site.simNumber ?? '';
    selectedSmsProtocol = site.smsProtocolType;
    _panelPinController.text = site.panelPin ?? '';
    _timeZoneController.text = site.timeZone ?? '';
    _businessHoursController.text = site.businessHours ?? '';
    _contactPersonController.text = site.contactPersonDetails ?? '';
    _panelUserId.text = site.panelUserID;
    _numberOfZones = site.numberOfZone ?? '';
    _latCtrl.text = site.latitude?.toString() ?? '';
    _langCtrl.text = site.longitude?.toString() ?? '';
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  SiteMasterModel _buildSiteModel() {
    return SiteMasterModel(
      id: widget.site?.id,
      siteName: _siteNameController.text,
      address: _addressController.text,
      panelType: selectedPanelType,
      panelModel: _panelModelController.text,
      simNumber: _simNumberController.text,
      smsProtocolType: selectedSmsProtocol,
      panelPin: _panelPinController.text,
      timeZone: _timeZoneController.text,
      businessHours: _businessHoursController.text,
      contactPersonDetails: _contactPersonController.text.trim(),
      panelUserID: _panelUserId.text,
      // _selectedPassModes,
      numberOfZone: _numberOfZones ?? '',
      createdAt: widget.site?.createdAt ?? DateTime.now().toIso8601String(),
      latitude: double.tryParse(_latCtrl.text) ?? 0.0,
      longitude: double.tryParse(_langCtrl.text) ?? 0.0,
      isEnable: widget.site?.isEnable ?? 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SiteCubit, SiteState>(
      listenWhen: (previous, current) =>
          _saveTriggered && (current is SiteLoaded || current is SiteError),
      listener: (context, state) {
        if (!mounted) return;

        if (state is SiteError) {
          _saveTriggered = false;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        } else if (state is SiteLoaded) {
          _saveTriggered = false;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.isEdit
                    ? 'Site updated successfully'
                    : 'Site added successfully',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEdit
                ? TextConstants.edit_device_form_title
                : TextConstants.add_device_form_title,
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Form(
                autovalidateMode: AutovalidateMode.onUserInteraction,
                key: _formKey,
                child: Column(
                  children: [
                    InputFieldRow(
                      label: 'Site Name',
                      controller: _siteNameController,
                      inputFormatters: FormValidators.textNumberFormatter,
                      validator: FormValidators.requiredField('Site Name'),
                    ),
                    InputFieldRow(
                      label: 'Address',
                      controller: _addressController,
                    ),
                    dropdownRow<String>(
                      label: "Panel Type",
                      value: selectedPanelType,
                      options: DropdownsList.fireGuardOptions,
                      validator: FormValidators.requiredField('Panel Type'),
                      onChanged: (val) =>
                          setState(() => selectedPanelType = val!),
                    ),
                    // InputFieldRow(
                    //   label: 'Panel Model',
                    //   controller: _panelModelController,
                    // ),
                    InputFieldRow(
                      label: 'SIM Number',
                      controller: _simNumberController,
                      keyboardType: TextInputType.number,
                      validator: FormValidators.validateMobile,
                      inputFormatters: AppInputFormatters.mobileFormatter,
                    ),
                    dropdownRow<String>(
                      label: "SMS Protocol",
                      value: selectedSmsProtocol,
                      options: DropdownsList.securityOptions,
                      onChanged: (val) {
                        setState(() {
                          selectedSmsProtocol = val!;

                          // //  RESET dependent fields
                          // _panelPinController.clear();
                          // _panelUserId.clear();
                        });

                        // Revalidate form after change
                        _formKey.currentState?.validate();
                      },
                      // setState(() => selectedSmsProtocol = val!),
                    ),

                    //  if (selectedSmsProtocol == 'Passcode')
                    InputFieldRow(
                      label: 'Panel User Id',
                      keyboardType: TextInputType.number,
                      inputFormatters: AppInputFormatters.panelUserId,
                      validator: (value) => FormValidators.validatePanelUserId(
                        value,
                        // selectedSmsProtocol,
                      ),
                      controller: _panelUserId,
                    ),
                    // dropdownRow<String>(
                    //   label: "Protection Mode",
                    //   value: _selectedPassModes,
                    //   options: _passModes,
                    //   onChanged: (val) => setState(() => _selectedPassModes = val!),
                    // ),
                    // if (selectedSmsProtocol == 'ID-Passcode' ||
                    //     selectedSmsProtocol == 'Passcode') ...[
                    if (!widget.isEdit)
                    InputFieldRow(
                      label: 'Panel PIN',
                      keyboardType: TextInputType.number,
                      inputFormatters: AppInputFormatters.panelPin,
                      validator: (value) => FormValidators.validatePanelPin(
                        value,
                        selectedSmsProtocol,
                      ),
                      controller: _panelPinController,
                    ),
                    //],
                    // if (selectedSmsProtocol == 'ID-Passcode' ||
                    //     selectedSmsProtocol == 'Passcode')...[
                    //   InputFieldRow(
                    //     label: 'Panel PIN',
                    //     keyboardType: TextInputType.number,
                    //    // validator: FormValidators.validateMobile,
                    //     inputFormatters: AppInputFormatters.panelPin,
                    //     validator: (value) {
                    //       if (selectedSmsProtocol == 'Passcode' ||
                    //           selectedSmsProtocol == 'ID-Passcode') {
                    //         if (value == null || value.isEmpty) {
                    //           return 'Panel PIN is required';
                    //         }
                    //       }
                    //       return null;
                    //     },
                    //     controller: _panelPinController,
                    //   ),
                    //   if(selectedSmsProtocol == 'Passcode')
                    //   InputFieldRow(
                    //     label: 'Panel User Id',
                    //     keyboardType: TextInputType.number,
                    //     // validator: FormValidators.validateMobile,
                    //     inputFormatters: AppInputFormatters.panelUserId,
                    //     validator: (value) {
                    //       if (selectedSmsProtocol == 'Passcode') {
                    //         if (value == null || value.isEmpty) {
                    //           return 'Panel User Id is required';
                    //         }
                    //       }
                    //       return null;
                    //     },
                    //     controller: _panelUserId,
                    //   ),
                    // ],
                    InputFieldRow(
                      label: 'Latitude',
                      keyboardType: TextInputType.number,
                      // inputFormatters: AppInputFormatters.,
                      controller: _latCtrl,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^-?\d*\.?\d*'),
                        ),
                      ],
                      validator: (value) {
                        var text = value?.trim().toString() ?? '';
                        if (text.isNotEmpty) {
                          final lat = double.tryParse(text);

                          if (lat == null) {
                            return 'Please enter a valid latitude';
                          }

                          if (lat < -90 || lat > 90) {
                            return 'Latitude must be between -90 and 90';
                          }

                          return null;
                        }

                        return null;
                      },
                    ),
                    InputFieldRow(
                      label: 'Longitude',
                      keyboardType: TextInputType.number,
                      controller: _langCtrl,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^-?\d*\.?\d*'),
                        ),
                      ],
                      validator: (value) {
                        var text = value?.trim().toString() ?? '';
                        if (text.isNotEmpty) {
                          final lng = double.tryParse(text);

                          if (lng == null) {
                            return 'Please enter a valid longitude';
                          }

                          if (lng < -180 || lng > 180) {
                            return 'Longitude must be between -180 and 180';
                          }

                          return null;
                        }

                        return null;
                      },
                    ),
                    InputFieldRow(
                      label: 'Time Zone',
                      readOnly: true,
                      controller: _timeZoneController,
                    ),

                    // inputFieldRowDropdown(
                    //   label: 'Time Zone',
                    //   hintText: 'Select time zone',
                    //   controller: _timeZoneController,
                    //   dropdownOptions: timeZone,
                    //   context: context,
                    // ),

                    // inputFieldRowDropdown(
                    //   label: 'Business Hours',
                    //   hintText: 'Select business hours',
                    //   controller: _businessHoursController,
                    //   isTimePicker: true,
                    //   onTimeSelected: (start, end) {
                    //     print(
                    //       'Business hours set: ${start.format(context)} - ${end.format(context)}',
                    //     );
                    //   },
                    //   context: context,
                    // ),
                    // InputFieldRow(
                    //   label: 'Contact Person',
                    //   controller: _contactPersonController,
                    // ),
                    dropdownRow<String>(
                      label: "Number of zone",
                      value: _numberOfZones,
                      hint: "Select no. of zones",
                      options: DropdownsList.numberOfZones,
                      onChanged: (val) => setState(() => _numberOfZones = val!),
                      validator: FormValidators.validateZoneCount,
                    ),
                    // InputFieldRow(
                    //   label: 'Number of zone',
                    //   controller: _numberOfZones,
                    //   keyboardType: TextInputType.phone,
                    //   // inputFormatters: AppInputFormatters,
                    //   validator: FormValidators.validateZoneCount,
                    // ),
                    const SizedBox(height: 20),
                    if (widget.isEdit)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          button(
                            onPressed: () async {
                              if (_formKey.currentState!.validate()) {
                                final siteModel = _buildSiteModel();
                                // print("Site model created: $siteModel");

                                // print("Calling updateSite() in SiteCubit");
                                _saveTriggered = true;
                                context.read<SiteCubit>().updateSite(siteModel);
                                await SaveProtectionMode().saveProtectionMode(
                                  _simNumberController.text.trim(),
                                  selectedSmsProtocol,
                                );
                                await Future.delayed(
                                  const Duration(milliseconds: 500),
                                );
                                Navigator.pop(context);
                              }
                            },

                            buttonName: TextConstants.edit_device_form_title,
                          ),
                          button(
                            onPressed: () async {
                              showAppConfirmationDialog(
                                context: context,
                                title: "Delete",
                                message: "Are you sure?",
                                okText: "Sure",
                                cancelText: "No",
                                onCancel: () {
                                  Navigator.of(context).pop();
                                },
                                onOk: () async {
                                  if (widget.site != null) {
                                    context.read<SiteCubit>().deleteSite(
                                      widget.site!.id!,
                                    );

                                    await Future.delayed(
                                      const Duration(milliseconds: 500),
                                    );
                                    Navigator.pop(context);
                                  }
                                },
                              );
                              // if (widget.site != null) {
                              //   context.read<SiteCubit>().deleteSite(
                              //     widget.site!.id!,
                              //   );
                              //   await Future.delayed(
                              //     const Duration(milliseconds: 500),
                              //   );
                              //   Navigator.pop(context);
                              // }
                            },
                            buttonName: TextConstants.delete_device_form_title,
                          ),
                        ],
                      ),
                    if (!widget.isEdit)
                      button(
                        onPressed: () async {
                          //if (!_validateForm(context)) return;
                          if (_formKey.currentState!.validate()) {
                            context.read<SiteCubit>().addSite(
                              _buildSiteModel(),
                            );
                            await SaveProtectionMode().saveProtectionMode(
                              _simNumberController.text.trim(),
                              selectedSmsProtocol,
                            );
                            await PasscodeService().savePasscode(
                              _simNumberController.text.trim(),
                              _panelPinController.text.trim(),
                            );
                            await Future.delayed(
                              const Duration(milliseconds: 500),
                            );
                            Navigator.pop(context);
                          }
                          // await Future.delayed(
                          //   const Duration(milliseconds: 500),
                          // );
                          // Navigator.pop(context);
                        },
                        buttonName: TextConstants.add_device_form_title,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
