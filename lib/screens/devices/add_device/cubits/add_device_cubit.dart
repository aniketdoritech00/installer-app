import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/preferences/passcode_prefs.dart';
import 'package:di_cqur/core/preferences/save_protection_mode.dart';
import 'package:di_cqur/data/models/common_model.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

part 'add_device_state.dart';

class AddDeviceCubit extends Cubit<AddDeviceState> {
  final SiteRepository _repository;

  final TextEditingController siteNameController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController panelModelController = TextEditingController();
  final TextEditingController simNumberController = TextEditingController();
  final TextEditingController panelPinController = TextEditingController();
  final TextEditingController latCtrl = TextEditingController();
  final TextEditingController langCtrl = TextEditingController();
  final TextEditingController timeZoneController = TextEditingController(
    text: 'GMT+05:30',
  );
  final TextEditingController businessHoursController = TextEditingController();
  final TextEditingController contactPersonController = TextEditingController();
  final TextEditingController panelUserId = TextEditingController();

  AddDeviceCubit({SiteRepository? repository})
    : _repository = repository ?? SiteRepository(),
      super(const AddDeviceState());

  static bool isGsmPanel(String? panelType) {
    final type = (panelType ?? '').toLowerCase().trim();
    if (type.contains('ip')) return false;
    if (type.contains('fire')) return false;
    return type.contains('gsm') || type.contains('guard');
  }

  static String formatUserId(String rawUserId, String? panelType) {
    final clean = rawUserId.trim();
    if (clean.isEmpty) return '';
    if (isGsmPanel(panelType)) {
      return clean.length > 1 ? clean.substring(clean.length - 1) : clean;
    }
    return clean.padLeft(2, '0');
  }

  PanelTypeInfo? _resolvePanelTypeInfo(String panelType) {
    final cleanType = panelType.trim();
    if (cleanType.isEmpty || cleanType == "Select Device Type") return null;

    final List<PanelTypeInfo> allOptions = [
      const PanelTypeInfo(label: "Fire Guard", icon: AppAssets.fireNgLogo),
      const PanelTypeInfo(label: "Guard NG (GSM)", icon: AppAssets.guardNgLogo),
      const PanelTypeInfo(label: "Guard NG (IP)", icon: AppAssets.guardNgLogo),
    ];

    return allOptions.firstWhere(
      (element) => element.label.toLowerCase() == cleanType.toLowerCase(),
      orElse: () {
        if (cleanType.toLowerCase().contains('guard') &&
            !cleanType.toLowerCase().contains('gsm') &&
            !cleanType.toLowerCase().contains('ip')) {
          return const PanelTypeInfo(
            label: "Guard NG (GSM)",
            icon: AppAssets.guardNgLogo,
          );
        }
        return PanelTypeInfo(
          label: cleanType,
          icon: cleanType.toLowerCase().contains('fire')
              ? AppAssets.fireNgLogo
              : AppAssets.guardNgLogo,
        );
      },
    );
  }

  void initForm({
    SiteMasterModel? site,
    bool isEdit = false,
    String? initialPanelType,
  }) {
    PanelTypeInfo? selectedPanel;

    if (site != null && site.panelType.trim().isNotEmpty) {
      selectedPanel = _resolvePanelTypeInfo(site.panelType);
    } else if (initialPanelType != null && initialPanelType.trim().isNotEmpty) {
      selectedPanel = _resolvePanelTypeInfo(initialPanelType);
    }

    emit(
      state.copyWith(
        selectedPanelType: selectedPanel,
        initialPanelType: initialPanelType,
      ),
    );

    if (isEdit && site != null) {
      _refreshSiteData(site);
    } else if (site != null) {
      _setSiteData(site);
    }
  }

  Future<void> _refreshSiteData(SiteMasterModel site) async {
    _setSiteData(site);
    if (site.id == null) return;
    try {
      final latestSite = await _repository.getById(site.id!);
      if (latestSite != null && !isClosed) {
        _setSiteData(latestSite);
      }
    } catch (e) {
      debugPrint("Error refreshing site data: $e");
    }
  }

  Future<void> _setSiteData(SiteMasterModel site) async {
    siteNameController.text = site.siteName;
    addressController.text = site.address;
    panelModelController.text = site.panelModel;
    simNumberController.text = site.simNumber;

    String pin = site.panelPin;
    if (pin.isEmpty && site.simNumber.isNotEmpty) {
      pin = await PasscodeService().getPasscode(site.simNumber) ?? '';
    }
    panelPinController.text = pin;

    timeZoneController.text = site.timeZone;
    businessHoursController.text = site.businessHours;
    contactPersonController.text = site.contactPersonDetails;
    panelUserId.text = formatUserId(site.panelUserID, site.panelType);

    final selectedPanel = _resolvePanelTypeInfo(site.panelType);

    latCtrl.text = site.latitude?.toString() ?? '';
    langCtrl.text = site.longitude?.toString() ?? '';

    emit(
      state.copyWith(
        selectedPanelType: selectedPanel,
        selectedSmsProtocol: site.smsProtocolType,
        numberOfZones: site.numberOfZone,
      ),
    );
  }

  void togglePinObscurity() {
    emit(state.copyWith(isPinObscured: !state.isPinObscured));
  }

  void setSelectedPanelType(PanelTypeInfo panelType) {
    if (isGsmPanel(panelType.label) && panelUserId.text.length > 1) {
      panelUserId.text =
          panelUserId.text.substring(panelUserId.text.length - 1);
    }
    emit(state.copyWith(selectedPanelType: panelType));
  }

  void setSelectedSmsProtocol(String protocol) {
    emit(state.copyWith(selectedSmsProtocol: protocol));
  }

  void setNumberOfZones(String? zones) {
    emit(state.copyWith(numberOfZones: zones));
  }

  SiteMasterModel buildSiteModel(SiteMasterModel? existingSite) {
    return SiteMasterModel(
      id: existingSite?.id,
      siteName: siteNameController.text.trim(),
      address: addressController.text.trim(),
      panelType: state.selectedPanelType?.label.trim() ?? '',
      panelModel: panelModelController.text.trim(),
      simNumber: simNumberController.text.trim(),
      smsProtocolType: state.selectedSmsProtocol,
      panelPin: panelPinController.text.trim(),
      timeZone: timeZoneController.text.trim(),
      businessHours: businessHoursController.text.trim(),
      contactPersonDetails: contactPersonController.text.trim(),
      panelUserID: formatUserId(
        panelUserId.text,
        state.selectedPanelType?.label ?? existingSite?.panelType,
      ),
      numberOfZone: state.numberOfZones ?? '',
      createdAt: existingSite?.createdAt ?? DateTime.now().toIso8601String(),
      latitude: double.tryParse(latCtrl.text.trim()) ?? 0.0,
      longitude: double.tryParse(langCtrl.text.trim()) ?? 0.0,
      isEnable: existingSite?.isEnable ?? 1,
    );
  }

  Future<SiteMasterModel?> checkDuplicateSim(
    String simNumber, {
    int? currentSiteId,
  }) async {
    final cleanSim = AppUtils.cleanPhoneNumber(simNumber);
    if (cleanSim.isEmpty) return null;

    final allSites = await _repository.getAll();

    for (final site in allSites) {
      if (currentSiteId != null && site.id == currentSiteId) {
        continue;
      }

      final existingSimClean = AppUtils.cleanPhoneNumber(site.simNumber);
      if (existingSimClean.isEmpty) continue;

      if (existingSimClean == cleanSim ||
          (cleanSim.length >= 10 && existingSimClean.endsWith(cleanSim)) ||
          (existingSimClean.length >= 10 &&
              cleanSim.endsWith(existingSimClean))) {
        return site;
      }
    }
    return null;
  }

  Future<void> saveDevice({
    required BuildContext context,
    required bool isEdit,
    SiteMasterModel? currentSite,
    required SyncTimeCubit syncCubit,
  }) async {
    if (state.isSaving) return;

    final String simNumber = simNumberController.text.trim();

    // 1. Duplicate SIM Check BEFORE emitting loading state to avoid UI flicker
    final duplicateSite = await checkDuplicateSim(
      simNumber,
      currentSiteId: currentSite?.id,
    );

    if (duplicateSite != null) {
      if (context.mounted) {
        await showAppConfirmationDialog(
          context: context,
          title: 'Duplicate Device Found',
          message:
              'The SIM/Mobile number ($simNumber) is already registered with the device "${duplicateSite.siteName}".\n\nDuplicate devices with the same mobile number cannot be created.',
          okText: 'Oky',
          showCancelButton: false,
          icon: Icons.phonelink_erase_rounded,
          primaryColor: Theme.of(context).colorScheme.error,
        );
      }
      return;
    }

    // 2. NOW emit loading state & proceed with save
    emit(
      state.copyWith(
        isSaving: true,
        status: AddDeviceStatus.loading,
        errorMessage: null,
      ),
    );

    try {
      final model = buildSiteModel(currentSite);
      final String currentProtocol =
          currentSite?.smsProtocolType ?? 'Caller ID';

      bool protocolChanged = false;

      if (isEdit &&
          state.selectedSmsProtocol != 'Select Protection Type' &&
          state.selectedSmsProtocol != currentProtocol) {
        protocolChanged = true;
      }

      if (protocolChanged) {
        String modeValue = '0';
        if (state.selectedSmsProtocol == 'Passcode') modeValue = '1';
        if (state.selectedSmsProtocol == 'ID-Passcode') modeValue = '2';

        syncCubit.startSync(simNumber, ConfigType.protectionMode);

        await sl<PanelCommandService>().changeProtectionMode(
          simNumber,
          modeValue,
          overridePin: panelPinController.text.trim(),
          overrideUserId: formatUserId(
            panelUserId.text,
            state.selectedPanelType?.label ?? currentSite?.panelType,
          ),
          overrideProtocol: isEdit
              ? currentProtocol
              : state.selectedSmsProtocol,
        );

        emit(state.copyWith(pendingUpdateModel: model));
      } else {
        if (isEdit) {
          await _repository.update(model);
        } else {
          await _repository.insert(model);
        }

        await SaveProtectionMode().saveProtectionMode(
          simNumber,
          state.selectedSmsProtocol,
        );

        await PasscodeService().savePasscode(
          simNumber,
          panelPinController.text.trim(),
        );

        emit(
          state.copyWith(
            isSaving: false,
            status: AddDeviceStatus.success,
            successMessage: isEdit
                ? 'Device updated successfully'
                : 'Device added successfully',
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> processPendingUpdate({required bool isEdit}) async {
    final modelToSave = state.pendingUpdateModel;
    if (modelToSave == null) return;

    try {
      if (isEdit) {
        await _repository.update(modelToSave);
      } else {
        await _repository.insert(modelToSave);
      }

      final simNumber = simNumberController.text.trim();
      await SaveProtectionMode().saveProtectionMode(
        simNumber,
        state.selectedSmsProtocol,
      );

      await PasscodeService().savePasscode(
        simNumber,
        panelPinController.text.trim(),
      );

      emit(
        state.copyWith(
          isSaving: false,
          pendingUpdateModel: null,
          status: AddDeviceStatus.success,
          successMessage: isEdit
              ? 'Device updated successfully'
              : 'Device added successfully',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> addSite(SiteMasterModel site) async {
    emit(state.copyWith(isSaving: true, status: AddDeviceStatus.loading));
    try {
      await _repository.insert(site);
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.success,
          successMessage: 'Device added successfully',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.error,
          errorMessage: 'Failed to add device: $e',
        ),
      );
    }
  }

  Future<void> updateSite(SiteMasterModel site) async {
    emit(state.copyWith(isSaving: true, status: AddDeviceStatus.loading));
    try {
      await _repository.update(site);
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.success,
          successMessage: 'Device updated successfully',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.error,
          errorMessage: 'Failed to update device: $e',
        ),
      );
    }
  }

  Future<void> deleteSite(int id) async {
    emit(state.copyWith(isSaving: true, status: AddDeviceStatus.loading));
    try {
      await _repository.delete(id);
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.success,
          successMessage: 'Device deleted successfully',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSaving: false,
          status: AddDeviceStatus.error,
          errorMessage: 'Failed to delete device: $e',
        ),
      );
    }
  }

  List<PanelTypeInfo> getPanelTypeOptions() {
    const fireGuard = PanelTypeInfo(
      label: "Fire Guard",
      icon: AppAssets.fireNgLogo,
    );
    const guardNgGsm = PanelTypeInfo(
      label: "Guard NG (GSM)",
      icon: AppAssets.guardNgLogo,
    );
    const guardNgIp = PanelTypeInfo(
      label: "Guard NG (IP)",
      icon: AppAssets.guardNgLogo,
    );

    final category =
        (state.initialPanelType ?? state.selectedPanelType?.label ?? '')
            .toLowerCase();

    final List<PanelTypeInfo> options = [];

    if (category.contains('fire')) {
      options.add(fireGuard);
    } else if (category.contains('guard')) {
      options.add(guardNgGsm);
      options.add(guardNgIp);
    } else {
      options.addAll([fireGuard, guardNgGsm, guardNgIp]);
    }

    if (state.selectedPanelType != null &&
        state.selectedPanelType!.label != "Select Device Type" &&
        !options.any((item) => item.label == state.selectedPanelType!.label)) {
      options.add(state.selectedPanelType!);
    }

    return options;
  }

  @override
  Future<void> close() {
    siteNameController.dispose();
    addressController.dispose();
    panelModelController.dispose();
    simNumberController.dispose();
    panelPinController.dispose();
    latCtrl.dispose();
    langCtrl.dispose();
    timeZoneController.dispose();
    businessHoursController.dispose();
    contactPersonController.dispose();
    panelUserId.dispose();
    return super.close();
  }
}
