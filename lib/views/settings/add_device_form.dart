import 'package:di_cqur/constants/dropdowns_list.dart';
import 'package:di_cqur/constants/text_constants.dart';
import 'package:di_cqur/shared_preference/passcode_prefs.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/input_formater.dart';
import 'package:di_cqur/widget/button.dart';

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
  String selectedPanelType = 'Select Device Type';
  String selectedSmsProtocol = 'Select Protection Type';
  String? _numberOfZones;

  bool _isSaving = false;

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

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final List<String> _timeZones = const [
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

  @override
  void initState() {
    super.initState();

    final site = widget.site;

    if (site != null) {
      _setSiteData(site);
    }
  }

  @override
  void dispose() {
    _siteNameController.dispose();
    _addressController.dispose();
    _panelModelController.dispose();
    _simNumberController.dispose();
    _panelPinController.dispose();
    _latCtrl.dispose();
    _langCtrl.dispose();
    _timeZoneController.dispose();
    _businessHoursController.dispose();
    _contactPersonController.dispose();
    _panelUserId.dispose();

    super.dispose();
  }

  void _setSiteData(SiteMasterModel site) {
    _siteNameController.text = site.siteName ?? '';
    _addressController.text = site.address ?? '';
    _panelModelController.text = site.panelModel ?? '';
    _simNumberController.text = site.simNumber ?? '';
    _panelPinController.text = site.panelPin ?? '';
    _timeZoneController.text = site.timeZone ?? 'GMT+05:30';
    _businessHoursController.text = site.businessHours ?? '';
    _contactPersonController.text = site.contactPersonDetails ?? '';
    _panelUserId.text = site.panelUserID;

    selectedPanelType = site.panelType;
    selectedSmsProtocol = site.smsProtocolType;
    _numberOfZones = site.numberOfZone ?? '';

    _latCtrl.text = site.latitude?.toString() ?? '';

    _langCtrl.text = site.longitude?.toString() ?? '';
  }

  SiteMasterModel _buildSiteModel() {
    return SiteMasterModel(
      id: widget.site?.id,
      siteName: _siteNameController.text.trim(),
      address: _addressController.text.trim(),
      panelType: selectedPanelType,
      panelModel: _panelModelController.text.trim(),
      simNumber: _simNumberController.text.trim(),
      smsProtocolType: selectedSmsProtocol,
      panelPin: _panelPinController.text.trim(),
      timeZone: _timeZoneController.text.trim(),
      businessHours: _businessHoursController.text.trim(),
      contactPersonDetails: _contactPersonController.text.trim(),
      panelUserID: _panelUserId.text.trim(),
      numberOfZone: _numberOfZones ?? '',
      createdAt: widget.site?.createdAt ?? DateTime.now().toIso8601String(),
      latitude: double.tryParse(_latCtrl.text.trim()) ?? 0.0,
      longitude: double.tryParse(_langCtrl.text.trim()) ?? 0.0,
      isEnable: widget.site?.isEnable ?? 1,
    );
  }

  Future<void> _saveDevice() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final cubit = context.read<SiteCubit>();
      final model = _buildSiteModel();

      if (widget.isEdit) {
        await cubit.updateSite(model);
      } else {
        await cubit.addSite(model);
      }

      await SaveProtectionMode().saveProtectionMode(
        _simNumberController.text.trim(),
        selectedSmsProtocol,
      );

      if (!widget.isEdit) {
        await PasscodeService().savePasscode(
          _simNumberController.text.trim(),
          _panelPinController.text.trim(),
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit
                ? 'Device updated successfully'
                : 'Device added successfully',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green.shade700,
          margin: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 450));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade700,
          margin: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _deleteDevice() async {
    if (widget.site?.id == null) return;

    FocusScope.of(context).unfocus();

    final confirm = await showAppConfirmationDialog(
      context: context,
      title: 'Delete Device',
      message:
          'Are you sure you want to delete this device? '
          'This action cannot be undone.',
      okText: 'Delete',
      cancelText: 'Cancel',
      icon: Icons.delete_forever_rounded,
      primaryColor: Colors.red,
    );

    if (confirm != true || !mounted) {
      return;
    }

    try {
      setState(() {
        _isSaving = true;
      });

      await context.read<SiteCubit>().deleteSite(widget.site!.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Device deleted successfully'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade700,
          margin: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 350));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade700,
          margin: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return CustomScaffold(
      title: widget.isEdit
          ? TextConstants.edit_device_form_title
          : TextConstants.add_device_form_title,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 30),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFormHeader(scheme),

                  16.verticalSpace,

                  _buildSectionCard(
                    scheme,
                    icon: Icons.devices_other_rounded,
                    title: 'Device Information',
                    subtitle: 'Basic details of your security panel',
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
                        label: 'Panel Type',
                        value: selectedPanelType,
                        options: DropdownsList.fireGuardOptions,
                        validator: FormValidators.requiredField('Panel Type'),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          setState(() {
                            selectedPanelType = value;
                          });
                        },
                      ),
                      InputFieldRow(
                        label: 'SIM Number',
                        controller: _simNumberController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: AppInputFormatters.mobileFormatter,
                        validator: FormValidators.validateMobile,
                      ),
                      if (!AppUtils.isUser)
                        dropdownRow<String>(
                          label: 'Number of Zones',
                          value: _numberOfZones,
                          hint: 'Select number of zones',
                          options: DropdownsList.numberOfZones,
                          validator: FormValidators.validateZoneCount,
                          onChanged: (value) {
                            setState(() {
                              _numberOfZones = value;
                            });
                          },
                        ),
                    ],
                  ),
                  14.verticalSpace,
                  _buildSectionCard(
                    scheme,
                    icon: Icons.sms_rounded,
                    title: 'Communication',
                    subtitle: 'Configure panel communication settings',
                    children: [
                      dropdownRow<String>(
                        label: 'SMS Protocol',
                        value: selectedSmsProtocol,
                        options: DropdownsList.securityOptions,
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          setState(() {
                            selectedSmsProtocol = value;
                          });

                          _formKey.currentState?.validate();
                        },
                      ),
                      InputFieldRow(
                        label: 'Panel User ID',
                        keyboardType: TextInputType.number,
                        inputFormatters: AppInputFormatters.panelUserId,
                        validator: FormValidators.validatePanelUserId,
                        controller: _panelUserId,
                      ),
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
                    ],
                  ),

                  14.verticalSpace,

                  _buildSectionCard(
                    scheme,
                    icon: Icons.location_on_outlined,
                    title: 'Location',
                    subtitle: 'Set the device installation location',
                    children: [
                      InputFieldRow(
                        label: 'Latitude',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        controller: _latCtrl,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^-?\d*\.?\d*'),
                          ),
                        ],
                        validator: (value) {
                          final text = value?.trim() ?? '';

                          if (text.isEmpty) {
                            return null;
                          }

                          final latitude = double.tryParse(text);

                          if (latitude == null) {
                            return 'Please enter a valid latitude';
                          }

                          if (latitude < -90 || latitude > 90) {
                            return 'Latitude must be between -90 and 90';
                          }

                          return null;
                        },
                      ),
                      InputFieldRow(
                        label: 'Longitude',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        controller: _langCtrl,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^-?\d*\.?\d*'),
                          ),
                        ],
                        validator: (value) {
                          final text = value?.trim() ?? '';

                          if (text.isEmpty) {
                            return null;
                          }

                          final longitude = double.tryParse(text);

                          if (longitude == null) {
                            return 'Please enter a valid longitude';
                          }

                          if (longitude < -180 || longitude > 180) {
                            return 'Longitude must be between -180 and 180';
                          }

                          return null;
                        },
                      ),
                      InputFieldRow(
                        label: 'Time Zone',
                        readOnly: true,
                        controller: _timeZoneController,
                      ),
                    ],
                  ),

                  22.verticalSpace,

                  _buildActionButtons(scheme),

                  10.verticalSpace,
                ],
              ),
            ),
          ),

          if (_isSaving) _buildLoadingOverlay(scheme),
        ],
      ),
    );
  }

  Widget _buildFormHeader(ColorScheme scheme) {
    final isEdit = widget.isEdit;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            scheme.primary.withValues(alpha: 0.10),
            scheme.primary.withValues(alpha: 0.025),
          ],
        ),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isEdit ? Icons.edit_rounded : Icons.add_moderator_rounded,
              color: scheme.primary,
              size: 23,
            ),
          ),

          12.horizontalSpace,

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Update Device' : 'Add New Device',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                3.verticalSpace,
                Text(
                  isEdit
                      ? 'Update your device configuration'
                      : 'Configure your security panel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    ColorScheme scheme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.025),
            blurRadius: 12,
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
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),

              11.horizontalSpace,

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 9.5,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.58),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          12.verticalSpace,

          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.25),
          ),

          6.verticalSpace,

          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoTile(
    ColorScheme scheme, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.primary.withValues(alpha: 0.72)),

          10.horizontalSpace,

          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(ColorScheme scheme) {
    if (widget.isEdit) {
      return Row(
        children: [
          Expanded(
            child: button(
              onPressed: _isSaving ? null : () => _saveDevice(),
              buttonName: TextConstants.edit_device_form_title,
            ),
          ),

          10.horizontalSpace,

          Expanded(
            child: button(
              onPressed: _isSaving ? null : () => _deleteDevice(),
              buttonName: TextConstants.delete_device_form_title,
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      child: button(
        onPressed: _isSaving ? null : () => _saveDevice(),
        buttonName: TextConstants.add_device_form_title,
      ),
    );
  }

  Widget _buildLoadingOverlay(ColorScheme scheme) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.28),
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 34,
                  width: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: scheme.primary,
                  ),
                ),

                12.verticalSpace,

                Text(
                  widget.isEdit ? 'Updating device...' : 'Adding device...',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),

                4.verticalSpace,

                Text(
                  'Please wait',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.58),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
