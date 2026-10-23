import 'package:di_cqur/core/constants/dropdowns_list.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/input_formater.dart';
import 'package:di_cqur/core/widgets/app_dropdown_input.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/data/models/common_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/devices/add_device/cubits/add_device_cubit.dart';
import 'package:di_cqur/screens/devices/add_device/widgets/add_device_header_banner.dart';
import 'package:di_cqur/screens/devices/add_device/widgets/add_device_loading_overlay.dart';
import 'package:di_cqur/screens/devices/add_device/widgets/add_device_section_card.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

class AddDeviceForm extends StatefulWidget {
  final ScreenArgs args;

  AddDeviceForm({
    super.key,
    ScreenArgs? args,
    bool isEdit = false,
    SiteMasterModel? site,
    String? phone,
    String? initialPanelType,
  }) : args =
           args ??
           ScreenArgs(
             isEdit: isEdit,
             site: site,
             simNumber: phone,
             phoneNo: phone,
             initialPanelType: initialPanelType,
           );

  bool get isEdit => args.isEdit;

  SiteMasterModel? get site => args.site;

  String? get phone =>
      args.effectiveSimNumber.isNotEmpty ? args.effectiveSimNumber : null;

  String? get initialPanelType => args.initialPanelType;

  @override
  State<AddDeviceForm> createState() => _AddDeviceFormState();
}

class _AddDeviceFormState extends State<AddDeviceForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    AppSingleton.isFireGuard = AppUtils.isFireGuard(widget.initialPanelType);

    return BlocProvider<AddDeviceCubit>(
      create: (_) => sl<AddDeviceCubit>()
        ..initForm(
          site: widget.site,
          isEdit: widget.isEdit,
          initialPanelType: widget.initialPanelType,
        ),
      child: CustomScaffold(
        title: widget.isEdit
            ? AppSingleton.editDeviceTitle
            : AppSingleton.addDeviceTitle,
        body: BlocConsumer<AddDeviceCubit, AddDeviceState>(
          listener: (context, deviceState) {
            if (deviceState.status == AddDeviceStatus.success &&
                deviceState.successMessage != null) {
              context.showSuccess(deviceState.successMessage!);
              Future.delayed(const Duration(milliseconds: 450), () {
                if (context.mounted) {
                  Navigator.pop(context, true);
                }
              });
            } else if (deviceState.status == AddDeviceStatus.error &&
                deviceState.errorMessage != null) {
              context.showError(deviceState.errorMessage!);
            }
          },
          builder: (context, deviceState) {
            final cubit = context.read<AddDeviceCubit>();

            return BlocListener<SyncTimeCubit, SyncTimeState>(
              listener: (context, syncState) {
                final String simNumber = cubit.simNumberController.text.trim();
                final status = syncState.getStatus(
                  simNumber,
                  ConfigType.protectionMode,
                );

                if (status == SyncStatus.updated &&
                    deviceState.pendingUpdateModel != null) {
                  cubit.processPendingUpdate(isEdit: widget.isEdit);
                } else if (status == SyncStatus.failed &&
                    deviceState.isSaving) {
                  context.showError(
                    'Panel did not respond to protection mode change.',
                  );
                }
              },
              child: Stack(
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
                          AddDeviceHeaderBanner(
                            isEdit: widget.isEdit,
                            panelTypeLabel:
                                widget.initialPanelType ?? 'fire guard',
                          ),
                          20.verticalSpace,
                          AddDeviceSectionCard(
                            icon: Icons.devices_outlined,
                            badgeColor: scheme.primary,
                            title: 'Device Information',
                            subtitle: 'Primary details of your security panel',
                            children: [
                              AppFormField(
                                label: 'Site Name',
                                controller: cubit.siteNameController,
                                hintText: 'Enter site name',
                                prefixIcon: Icons.domain_rounded,
                                margin: const EdgeInsets.only(bottom: 16),
                                borderRadius: 14,
                                inputFormatters:
                                    FormValidators.textNumberFormatter,
                                validator: FormValidators.requiredField(
                                  'Site Name',
                                ),
                              ),
                              AppFormField(
                                label: 'Address',
                                controller: cubit.addressController,
                                hintText: 'Enter full address',
                                prefixIcon: Icons.place_outlined,
                                margin: const EdgeInsets.only(bottom: 16),
                                borderRadius: 14,
                              ),
                              AppDropdownInput<PanelTypeInfo>(
                                label: 'Panel Type',
                                value:
                                    (deviceState.selectedPanelType?.label ==
                                            "Select Device Type" ||
                                        deviceState.selectedPanelType == null)
                                    ? null
                                    : deviceState.selectedPanelType,
                                hintText: 'Select Device Type',
                                items: cubit.getPanelTypeOptions(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  cubit.setSelectedPanelType(value);
                                },
                                validator: FormValidators.panelRequiredField(
                                  'Panel Type',
                                ),
                                itemBuilder: (item) {
                                  return Row(
                                    children: [
                                      CustomImageLoadWidget(
                                        imageUrl: item.icon,
                                        width: 22,
                                        height: 22,
                                      ),
                                      10.horizontalSpace,
                                      Text(
                                        item.label,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              AppFormField(
                                label: 'SIM Number',
                                controller: cubit.simNumberController,
                                hintText: 'e.g. +91 9876543210',
                                prefixIcon: Icons.phone_android_rounded,
                                keyboardType: TextInputType.phone,
                                margin: const EdgeInsets.only(bottom: 16),
                                borderRadius: 14,
                                inputFormatters:
                                    AppInputFormatters.mobileFormatter,
                                validator: FormValidators.validateMobile,
                              ),
                              if (!AppUtils.isUser || AppSingleton.isFireGuard)
                                AppDropdownInput<String>(
                                  label: 'Number of Zones',
                                  value: deviceState.numberOfZones,
                                  items: DropdownsList.numberOfZones,
                                  hintText: 'Select total zones',
                                  prefixIcon: Icons.grid_view_rounded,
                                  validator: FormValidators.validateZoneCount,
                                  onChanged: (value) {
                                    cubit.setNumberOfZones(value);
                                  },
                                  itemBuilder: (item) => Text(
                                    '$item Zones',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          18.verticalSpace,
                          AddDeviceSectionCard(
                            icon: Icons.shield_outlined,
                            badgeColor: Colors.amber.shade800,
                            title: 'Communication & Security',
                            subtitle: 'Protection level & access credentials',
                            children: [
                              AppDropdownInput<String>(
                                label: 'SMS Protection',
                                value: deviceState.selectedSmsProtocol,
                                items: DropdownsList.securityOptions,
                                prefixIcon: Icons.lock_clock_rounded,
                                validator: FormValidators.requiredField(
                                  'SMS Protection',
                                  placeholder: 'Select Protection Type',
                                ),
                                onChanged: (value) {
                                  if (value == null) return;
                                  cubit.setSelectedSmsProtocol(value);
                                  _formKey.currentState?.validate();
                                },
                                itemBuilder: (item) => Text(
                                  item,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              AppFormField(
                                label: 'Panel User ID',
                                controller: cubit.panelUserId,
                                hintText: AddDeviceCubit.isGsmPanel(
                                          deviceState.selectedPanelType?.label ??
                                              widget.initialPanelType,
                                        )
                                    ? 'Enter 1-digit User ID'
                                    : 'Enter 2-digit User ID',
                                prefixIcon: Icons.badge_outlined,
                                keyboardType: TextInputType.number,
                                maxLength: AddDeviceCubit.isGsmPanel(
                                  deviceState.selectedPanelType?.label ??
                                      widget.initialPanelType,
                                )
                                    ? 1
                                    : 2,
                                margin: const EdgeInsets.only(bottom: 16),
                                borderRadius: 14,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(
                                    AddDeviceCubit.isGsmPanel(
                                      deviceState.selectedPanelType?.label ??
                                          widget.initialPanelType,
                                    )
                                        ? 1
                                        : 2,
                                  ),
                                ],
                                validator: FormValidators.validatePanelUserId,
                              ),
                              AppFormField(
                                label: 'Panel PIN',
                                controller: cubit.panelPinController,
                                hintText: 'Enter 4-digit Passcode/PIN',
                                prefixIcon: Icons.pin_rounded,
                                keyboardType: TextInputType.number,
                                obscureText: deviceState.isPinObscured,
                                margin: const EdgeInsets.only(bottom: 16),
                                borderRadius: 14,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    deviceState.isPinObscured
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: scheme.onSurfaceVariant,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    cubit.togglePinObscurity();
                                  },
                                ),
                                inputFormatters: AppInputFormatters.panelPin,
                                validator: (value) =>
                                    FormValidators.validatePanelPin(
                                      value,
                                      deviceState.selectedSmsProtocol,
                                    ),
                              ),
                            ],
                          ),
                          18.verticalSpace,
                          AddDeviceSectionCard(
                            icon: Icons.location_on_outlined,
                            badgeColor: Colors.teal,
                            title: 'Geofence & Location',
                            subtitle: 'Geographical coordinates of panel',
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: AppFormField(
                                      label: 'Latitude',
                                      controller: cubit.latCtrl,
                                      hintText: '00.0000',
                                      prefixIcon: Icons.my_location_rounded,
                                      margin: const EdgeInsets.only(bottom: 16),
                                      borderRadius: 14,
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
                                  12.horizontalSpace,
                                  Expanded(
                                    child: AppFormField(
                                      label: 'Longitude',
                                      controller: cubit.langCtrl,
                                      hintText: '00.0000',
                                      prefixIcon: Icons.explore_outlined,
                                      margin: const EdgeInsets.only(bottom: 16),
                                      borderRadius: 14,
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
                                        if (longitude < -180 ||
                                            longitude > 180) {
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
                          28.verticalSpace,
                          _buildActionButtons(
                            context,
                            scheme,
                            cubit,
                            deviceState,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (deviceState.isSaving)
                    AddDeviceLoadingOverlay(
                      isSyncing: false,
                      isEdit: widget.isEdit,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    ColorScheme scheme,
    AddDeviceCubit cubit,
    AddDeviceState deviceState,
  ) {
    if (widget.isEdit) {
      return Row(
        children: [
          Expanded(
            child: AppButton(
              text: 'Delete',
              icon: Icons.delete_outline_rounded,
              style: AppButtonStyle.outlined,
              foregroundColor: scheme.error,
              backgroundColor: scheme.error,
              onPressed: deviceState.isSaving
                  ? null
                  : () => _handleDelete(context, cubit),
            ),
          ),
          14.horizontalSpace,
          Expanded(
            flex: 2,
            child: AppButton(
              text: 'Save Changes',
              icon: Icons.check_circle_outline_rounded,
              isLoading: deviceState.isSaving,
              onPressed: () => _handleSave(context, cubit),
            ),
          ),
        ],
      );
    }

    return AppButton(
      text: 'Add Device',
      icon: Icons.add_rounded,
      isLoading: deviceState.isSaving,
      onPressed: () => _handleSave(context, cubit),
    );
  }

  void _handleSave(BuildContext context, AddDeviceCubit cubit) {
    FocusScope.of(context).unfocus();
    final panelType =
        cubit.state.selectedPanelType?.label ?? widget.initialPanelType;
    cubit.panelUserId.text = AddDeviceCubit.formatUserId(
      cubit.panelUserId.text,
      panelType,
    );
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final syncCubit = context.read<SyncTimeCubit>();
    cubit.saveDevice(
      context: context,
      isEdit: widget.isEdit,
      currentSite: widget.site,
      syncCubit: syncCubit,
    );
  }

  Future<void> _handleDelete(BuildContext context, AddDeviceCubit cubit) async {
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

    if (confirm == true && context.mounted) {
      cubit.deleteSite(widget.site!.id!);
    }
  }
}
