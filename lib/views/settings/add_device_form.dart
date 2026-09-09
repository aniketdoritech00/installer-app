import 'package:di_cqur/constants/dropdowns_list.dart';
import 'package:di_cqur/constants/text_constants.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/model/common_model.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/shared_preference/passcode_prefs.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/input_formater.dart';
import '../../cubits/site/site_cubit.dart';
import '../../db/db_model/create_site_model.dart';
import '../../shared_preference/save_protection_mode.dart';
import '../../widget/custom_image_load.dart';

class AddDeviceForm extends StatefulWidget {
  final bool isEdit;
  final SiteMasterModel? site;
  final String? phone;

  const AddDeviceForm({super.key, this.isEdit = false, this.site, this.phone});

  @override
  State<AddDeviceForm> createState() => _AddDeviceFormState();
}

class _AddDeviceFormState extends State<AddDeviceForm> {
  PanelTypeInfo selectedPanelType = const PanelTypeInfo(
    label: "Select Device Type",
    icon: "select_type",
  );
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
  SiteMasterModel? _pendingUpdateModel;

  @override
  void initState() {
    super.initState();

    if (widget.isEdit && widget.site != null) {
      _refreshSiteData();
    } else if (widget.site != null) {
      _setSiteData(widget.site!);
    }
  }

  Future<void> _refreshSiteData() async {
    if (widget.site?.id == null) return;
    try {
      final latestSite = await SiteRepository().getById(widget.site!.id!);
      if (latestSite != null && mounted) {
        setState(() {
          _setSiteData(latestSite);
        });
      }
    } catch (e) {
      debugPrint("Error refreshing site data: $e");
      if (mounted) _setSiteData(widget.site!);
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
    _siteNameController.text = site.siteName;
    _addressController.text = site.address;
    _panelModelController.text = site.panelModel;
    _simNumberController.text = site.simNumber;
    _panelPinController.text = site.panelPin;
    _timeZoneController.text = site.timeZone;
    _businessHoursController.text = site.businessHours;
    _contactPersonController.text = site.contactPersonDetails;
    _panelUserId.text = site.panelUserID;

    final panelLabel = site.panelType == 'Fire Guard'
        ? 'Guard NG (GSM)'
        : site.panelType;
    selectedPanelType = DropdownsList.fireGuardOptions.firstWhere(
      (element) => element.label == panelLabel,
      orElse: () => DropdownsList.fireGuardOptions.first,
    );
    selectedSmsProtocol = site.smsProtocolType;
    _numberOfZones = site.numberOfZone;

    _latCtrl.text = site.latitude?.toString() ?? '';
    _langCtrl.text = site.longitude?.toString() ?? '';
  }

  SiteMasterModel _buildSiteModel() {
    return SiteMasterModel(
      id: widget.site?.id,
      siteName: _siteNameController.text.trim(),
      address: _addressController.text.trim(),
      panelType: selectedPanelType.label.trim(),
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
      final controlCubit = context.read<ControlCubit>();
      final syncCubit = context.read<SyncTimeCubit>();
      final model = _buildSiteModel();

      final String simNumber = _simNumberController.text.trim();
      final String currentProtocol =
          widget.site?.smsProtocolType ?? 'Caller ID';

      bool protocolChanged = false;

      if (widget.isEdit &&
          selectedSmsProtocol != 'Select Protection Type' &&
          selectedSmsProtocol != currentProtocol) {
        protocolChanged = true;
      }

      if (protocolChanged) {
        String modeValue = '0';
        if (selectedSmsProtocol == 'Passcode') modeValue = '1';
        if (selectedSmsProtocol == 'ID-Passcode') modeValue = '2';

        syncCubit.startSync(simNumber, ConfigType.protectionMode);

        await controlCubit.changeProtectionMode(
          simNumber,
          modeValue,
          overridePin: _panelPinController.text.trim(),
          overrideUserId: _panelUserId.text.trim(),
          overrideProtocol: widget.isEdit
              ? currentProtocol
              : selectedSmsProtocol,
        );
      }

      if (!protocolChanged) {
        if (widget.isEdit) {
          await cubit.updateSite(model);
        } else {
          await cubit.addSite(model);
        }

        await SaveProtectionMode().saveProtectionMode(
          simNumber,
          selectedSmsProtocol,
        );

        if (!widget.isEdit) {
          await PasscodeService().savePasscode(
            simNumber,
            _panelPinController.text.trim(),
          );
        }

        _finalizeSave();
      } else {
        _pendingUpdateModel = model;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      context.showError(e.toString());
    }
  }

  void _finalizeSave() {
    if (!mounted) return;

    context.showSuccess(
      widget.isEdit
          ? 'Device updated successfully'
          : 'Device added successfully',
    );

    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted) {
        Navigator.pop(context, true);
      }
    });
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

      context.showSuccess('Device deleted successfully');

      await Future.delayed(const Duration(milliseconds: 350));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      context.showError(e.toString());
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
      body: BlocConsumer<SyncTimeCubit, SyncTimeState>(
        listener: (context, state) async {
          final String simNumber = _simNumberController.text.trim();
          final status = state.getStatus(simNumber, ConfigType.protectionMode);

          if (status == SyncStatus.updated && _pendingUpdateModel != null) {
            try {
              final siteCubit = context.read<SiteCubit>();
              if (widget.isEdit) {
                await siteCubit.updateSite(_pendingUpdateModel!);
              } else {
                await siteCubit.addSite(_pendingUpdateModel!);
              }
              await SaveProtectionMode().saveProtectionMode(
                simNumber,
                selectedSmsProtocol,
              );

              if (!widget.isEdit) {
                await PasscodeService().savePasscode(
                  simNumber,
                  _panelPinController.text.trim(),
                );
              }

              _pendingUpdateModel = null;
              setState(() => _isSaving = false);
              _finalizeSave();
            } catch (e) {
              setState(() => _isSaving = false);
              context.showError('Local update failed: $e');
            }
          } else if (status == SyncStatus.failed && _isSaving) {
            setState(() => _isSaving = false);
            context.showError('Panel did not respond to protocol change.');
          }
        },
        builder: (context, state) {
          final String simNumber = _simNumberController.text.trim();
          final status = state.getStatus(simNumber, ConfigType.protectionMode);
          final isSyncing = status == SyncStatus.syncing;

          return Stack(
            children: [
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderBanner(scheme),
                      const SizedBox(height: 20),
                      _buildSectionCard(
                        scheme,
                        icon: Icons.devices_outlined,
                        title: 'Device Information',
                        subtitle: 'Primary details of your security panel',
                        children: [
                          _buildTopLabelInput(
                            label: 'Site Name',
                            controller: _siteNameController,
                            hintText: 'Enter site name',
                            inputFormatters: FormValidators.textNumberFormatter,
                            validator: FormValidators.requiredField(
                              'Site Name',
                            ),
                          ),
                          _buildTopLabelInput(
                            label: 'Address',
                            controller: _addressController,
                            hintText: 'Enter full address',
                          ),
                          _buildTopLabelDropdown<PanelTypeInfo>(
                            label: 'Panel Type',
                            value: selectedPanelType,
                            items: DropdownsList.fireGuardOptions,
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                selectedPanelType = value;
                              });
                            },
                            validator: FormValidators.panelRequiredField(
                              'Panel Type',
                            ),
                            itemBuilder: (item) {
                              return Row(
                                children: [
                                  if (item.icon == 'select_type')
                                    Icon(
                                      Icons.touch_app_rounded,
                                      size: 18,
                                      color: scheme.primary,
                                    )
                                  else
                                    CustomImageLoadWidget(
                                      imageUrl: item.icon,
                                      width: 20,
                                      height: 20,
                                    ),
                                  const SizedBox(width: 10),
                                  Text(
                                    item.label,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ],
                              );
                            },
                          ),
                          _buildTopLabelInput(
                            label: 'SIM Number',
                            controller: _simNumberController,
                            hintText: 'e.g. +91 9876543210',
                            keyboardType: TextInputType.phone,
                            inputFormatters: AppInputFormatters.mobileFormatter,
                            validator: FormValidators.validateMobile,
                          ),
                          if (!AppUtils.isUser)
                            _buildTopLabelDropdown<String>(
                              label: 'Number of Zones',
                              value: _numberOfZones,
                              items: DropdownsList.numberOfZones,
                              hintText: 'Select total zones',
                              validator: FormValidators.validateZoneCount,
                              onChanged: (value) {
                                setState(() {
                                  _numberOfZones = value;
                                });
                              },
                              itemBuilder: (item) => Text(
                                item,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _buildSectionCard(
                        scheme,
                        icon: Icons.shield_outlined,
                        title: 'Communication & Security',
                        subtitle: 'Protection level & access credentials',
                        children: [
                          _buildTopLabelDropdown<String>(
                            label: 'SMS Protection',
                            value: selectedSmsProtocol,
                            items: DropdownsList.securityOptions,
                            validator: FormValidators.requiredField(
                              'SMS Protection',
                              placeholder: 'Select Protection Type',
                            ),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                selectedSmsProtocol = value;
                              });
                              _formKey.currentState?.validate();
                            },
                            itemBuilder: (item) => Text(
                              item,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          _buildTopLabelInput(
                            label: 'Panel User ID',
                            controller: _panelUserId,
                            hintText: 'Enter User ID',
                            keyboardType: TextInputType.number,
                            inputFormatters: AppInputFormatters.panelUserId,
                            validator: FormValidators.validatePanelUserId,
                          ),
                          if (!widget.isEdit)
                            _buildTopLabelInput(
                              label: 'Panel PIN',
                              controller: _panelPinController,
                              hintText: 'Enter Passcode/PIN',
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              inputFormatters: AppInputFormatters.panelPin,
                              validator: (value) =>
                                  FormValidators.validatePanelPin(
                                    value,
                                    selectedSmsProtocol,
                                  ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _buildSectionCard(
                        scheme,
                        icon: Icons.location_on_outlined,
                        title: 'Geofence & Location',
                        subtitle: 'Geographical coordinates of panel',
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildTopLabelInput(
                                  label: 'Latitude',
                                  controller: _latCtrl,
                                  hintText: '00.0000',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^-?\d*\.?\d*'),
                                    ),
                                  ],
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    if (text.isEmpty) return null;
                                    final latitude = double.tryParse(text);
                                    if (latitude == null) return 'Invalid';
                                    if (latitude < -90 || latitude > 90) {
                                      return '-90 to 90';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTopLabelInput(
                                  label: 'Longitude',
                                  controller: _langCtrl,
                                  hintText: '00.0000',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^-?\d*\.?\d*'),
                                    ),
                                  ],
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    if (text.isEmpty) return null;
                                    final longitude = double.tryParse(text);
                                    if (longitude == null) return 'Invalid';
                                    if (longitude < -180 || longitude > 180) {
                                      return '-180 to 180';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      _buildActionButtons(scheme),
                    ],
                  ),
                ),
              ),
              if (_isSaving || isSyncing)
                _buildLoadingOverlay(scheme, isSyncing),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeaderBanner(ColorScheme scheme) {
    final isEdit = widget.isEdit;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isEdit ? Icons.edit_sharp : Icons.add_moderator_rounded,
              color: scheme.onPrimaryContainer,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit
                      ? 'Update Device Configuration'
                      : 'Register New Device',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEdit
                      ? 'Modify settings and submit changes to your device.'
                      : 'Fill in parameters to sync panel with cloud.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTopLabelInput({
    required String label,
    required TextEditingController controller,
    String? hintText,
    bool obscureText = false,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            validator: validator,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                fontSize: 13,
              ),
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: scheme.primary, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: scheme.error),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopLabelDropdown<T>({
    required String label,
    required T? value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
    required Widget Function(T) itemBuilder,
    String? hintText,
    String? Function(T?)? validator,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<T>(
            initialValue: value,
            validator: validator,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                fontSize: 13,
              ),
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: scheme.primary, width: 1.5),
              ),
            ),
            items: items
                .map(
                  (item) => DropdownMenuItem<T>(
                    value: item,
                    child: itemBuilder(item),
                  ),
                )
                .toList(),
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
            child: AppButton(
              text: 'Delete',
              icon: Icons.delete_outline,
              style: AppButtonStyle.outlined,
              height: 50,
              borderRadius: 12,
              fontWeight: FontWeight.w700,
              fontSize: 14,
              foregroundColor: scheme.error,
              backgroundColor: scheme.error,
              onPressed: _isSaving ? null : () => _deleteDevice(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: AppButton(
              text: 'Save Changes',
              icon: Icons.check_circle_outline,
              height: 50,
              borderRadius: 12,
              fontWeight: FontWeight.w700,
              fontSize: 14,
              isLoading: _isSaving,
              onPressed: () => _saveDevice(),
            ),
          ),
        ],
      );
    }

    return AppButton(
      text: 'Add Device',
      icon: Icons.add_rounded,
      height: 50,
      borderRadius: 12,
      fontWeight: FontWeight.w700,
      fontSize: 14,
      isLoading: _isSaving,
      onPressed: () => _saveDevice(),
    );
  }

  Widget _buildLoadingOverlay(ColorScheme scheme, bool isSyncing) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.35),
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: scheme.primary),
                const SizedBox(height: 16),
                Text(
                  isSyncing
                      ? 'Syncing Protection Mode...'
                      : widget.isEdit
                      ? 'Updating Device...'
                      : 'Saving Device...',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
