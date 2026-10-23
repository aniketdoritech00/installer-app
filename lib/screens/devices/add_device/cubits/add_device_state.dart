part of 'add_device_cubit.dart';

enum AddDeviceStatus { initial, loading, success, error }

class AddDeviceState {
  final PanelTypeInfo? selectedPanelType;
  final String? initialPanelType;
  final String selectedSmsProtocol;
  final String? numberOfZones;
  final bool isSaving;
  final bool isPinObscured;
  final AddDeviceStatus status;
  final String? errorMessage;
  final String? successMessage;
  final SiteMasterModel? pendingUpdateModel;

  const AddDeviceState({
    this.selectedPanelType,
    this.initialPanelType,
    this.selectedSmsProtocol = 'Select Protection Type',
    this.numberOfZones,
    this.isSaving = false,
    this.isPinObscured = true,
    this.status = AddDeviceStatus.initial,
    this.errorMessage,
    this.successMessage,
    this.pendingUpdateModel,
  });

  AddDeviceState copyWith({
    PanelTypeInfo? selectedPanelType,
    bool clearSelectedPanelType = false,
    String? initialPanelType,
    String? selectedSmsProtocol,
    String? numberOfZones,
    bool? isSaving,
    bool? isPinObscured,
    AddDeviceStatus? status,
    String? errorMessage,
    String? successMessage,
    SiteMasterModel? pendingUpdateModel,
  }) {
    final newZones = numberOfZones ?? this.numberOfZones;
    return AddDeviceState(
      selectedPanelType: clearSelectedPanelType
          ? null
          : (selectedPanelType ?? this.selectedPanelType),
      initialPanelType: initialPanelType ?? this.initialPanelType,
      selectedSmsProtocol: selectedSmsProtocol ?? this.selectedSmsProtocol,
      numberOfZones: (newZones != null && newZones.trim().isNotEmpty)
          ? newZones.trim()
          : null,
      isSaving: isSaving ?? this.isSaving,
      isPinObscured: isPinObscured ?? this.isPinObscured,
      status: status ?? this.status,
      errorMessage: errorMessage,
      successMessage: successMessage,
      pendingUpdateModel: pendingUpdateModel ?? this.pendingUpdateModel,
    );
  }
}
