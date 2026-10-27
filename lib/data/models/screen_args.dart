import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/user_model.dart';

/// Common unified navigation arguments model for safe, type-managed screen data passing across the app.
class ScreenArgs extends Equatable {
  final SiteMasterModel? site;
  final String? siteName;
  final int? siteId;
  final int? panelId;
  final String? simNumber;
  final String? phoneNo;
  final String? deviceName;
  final String? panelPin;
  final String? initialPanelType;
  final int? zoneNumber;
  final bool isEdit;
  final UserModel? user;
  final VoidCallback? onSuccess;
  final VoidCallback? onAuthSuccess;
  final VoidCallback? onRegistered;
  final Map<String, dynamic>? extraData;

  const ScreenArgs({
    this.site,
    this.siteName,
    this.siteId,
    this.panelId,
    this.simNumber,
    this.phoneNo,
    this.deviceName,
    this.panelPin,
    this.initialPanelType,
    this.zoneNumber,
    this.isEdit = false,
    this.user,
    this.onSuccess,
    this.onAuthSuccess,
    this.onRegistered,
    this.extraData,
  });

  /// Factory constructor to safely parse any Object/Map/String/Callback passed in `GoRouterState.extra`.
  factory ScreenArgs.fromExtra(dynamic extra) {
    if (extra == null) {
      return const ScreenArgs();
    }

    if (extra is ScreenArgs) {
      return extra;
    }

    if (extra is SiteMasterModel) {
      return ScreenArgs(
        site: extra,
        siteName: extra.siteName,
        siteId: extra.id,
        simNumber: extra.simNumber,
        phoneNo: extra.simNumber,
        deviceName: extra.siteName,
        panelPin: extra.panelPin,
        zoneNumber: int.tryParse(extra.numberOfZone),
      );
    }

    if (extra is UserModel) {
      return ScreenArgs(user: extra);
    }

    if (extra is VoidCallback) {
      return ScreenArgs(
        onSuccess: extra,
        onAuthSuccess: extra,
        onRegistered: extra,
      );
    }

    if (extra is String) {
      return ScreenArgs(
        simNumber: extra,
        phoneNo: extra,
        siteName: extra,
        deviceName: extra,
      );
    }

    if (extra is Map) {
      final map = Map<String, dynamic>.from(extra);
      final rawSite = map['site'];
      final parsedSite = rawSite is SiteMasterModel ? rawSite : null;

      final rawUser = map['user'];
      final parsedUser = rawUser is UserModel ? rawUser : null;

      return ScreenArgs(
        site: parsedSite,
        siteName: map['siteName'] as String? ??
            parsedSite?.siteName ??
            map['deviceName'] as String?,
        siteId: map['siteId'] as int? ?? parsedSite?.id,
        panelId: map['panelId'] as int?,
        simNumber: map['simNumber'] as String? ??
            map['phoneNo'] as String? ??
            map['phone'] as String? ??
            map['mobileNo'] as String? ??
            parsedSite?.simNumber,
        phoneNo: map['phoneNo'] as String? ??
            map['simNumber'] as String? ??
            map['phone'] as String? ??
            map['mobileNo'] as String? ??
            parsedSite?.simNumber,
        deviceName: map['deviceName'] as String? ??
            map['siteName'] as String? ??
            parsedSite?.siteName,
        panelPin: map['panelPin'] as String? ?? parsedSite?.panelPin,
        initialPanelType:
            map['initialPanelType'] as String? ?? parsedSite?.panelType,
        zoneNumber: map['zoneNumber'] is int
            ? map['zoneNumber'] as int
            : int.tryParse(map['zoneNumber']?.toString() ?? '') ??
                int.tryParse(parsedSite?.numberOfZone ?? ''),
        isEdit: map['isEdit'] as bool? ?? false,
        user: parsedUser,
        onSuccess: map['onSuccess'] as VoidCallback?,
        onAuthSuccess:
            (map['onAuthSuccess'] ?? map['onSuccess']) as VoidCallback?,
        onRegistered: map['onRegistered'] as VoidCallback?,
        extraData: map,
      );
    }

    return const ScreenArgs();
  }

  /// Resolved site or fallback constructed from parameters
  SiteMasterModel get effectiveSite {
    if (site != null) return site!;
    return SiteMasterModel(
      id: siteId,
      siteName: effectiveSiteName,
      address: '',
      panelType: initialPanelType ?? 'DI-CQUR',
      panelModel: '16-Zone',
      panelUserID: '01',
      simNumber: effectiveSimNumber,
      smsProtocolType: 'None',
      panelPin: panelPin ?? '1234',
      timeZone: 'UTC+5:30',
      businessHours: '24/7',
      contactPersonDetails: '',
      numberOfZone: (zoneNumber ?? 16).toString(),
      createdAt: DateTime.now().toIso8601String(),
      isEnable: 1,
    );
  }

  String get effectiveSiteName {
    if (siteName != null && siteName!.isNotEmpty) return siteName!;
    if (site?.siteName != null && site!.siteName.isNotEmpty) return site!.siteName;
    if (deviceName != null && deviceName!.isNotEmpty) return deviceName!;
    return 'Unknown Device';
  }

  String get effectiveSimNumber {
    if (simNumber != null && simNumber!.isNotEmpty) return simNumber!;
    if (phoneNo != null && phoneNo!.isNotEmpty) return phoneNo!;
    if (site?.simNumber != null && site!.simNumber.isNotEmpty) return site!.simNumber;
    return '';
  }

  String get effectiveDeviceName => effectiveSiteName;

  int get effectiveSiteId => siteId ?? site?.id ?? 0;

  int get effectiveZoneNumber {
    if (zoneNumber != null) return zoneNumber!;
    if (site?.numberOfZone != null) {
      return int.tryParse(site!.numberOfZone) ?? 16;
    }
    return 16;
  }

  ScreenArgs copyWith({
    SiteMasterModel? site,
    String? siteName,
    int? siteId,
    int? panelId,
    String? simNumber,
    String? phoneNo,
    String? deviceName,
    String? panelPin,
    String? initialPanelType,
    int? zoneNumber,
    bool? isEdit,
    UserModel? user,
    VoidCallback? onSuccess,
    VoidCallback? onAuthSuccess,
    VoidCallback? onRegistered,
    Map<String, dynamic>? extraData,
  }) {
    return ScreenArgs(
      site: site ?? this.site,
      siteName: siteName ?? this.siteName,
      siteId: siteId ?? this.siteId,
      panelId: panelId ?? this.panelId,
      simNumber: simNumber ?? this.simNumber,
      phoneNo: phoneNo ?? this.phoneNo,
      deviceName: deviceName ?? this.deviceName,
      panelPin: panelPin ?? this.panelPin,
      initialPanelType: initialPanelType ?? this.initialPanelType,
      zoneNumber: zoneNumber ?? this.zoneNumber,
      isEdit: isEdit ?? this.isEdit,
      user: user ?? this.user,
      onSuccess: onSuccess ?? this.onSuccess,
      onAuthSuccess: onAuthSuccess ?? this.onAuthSuccess,
      onRegistered: onRegistered ?? this.onRegistered,
      extraData: extraData ?? this.extraData,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (site != null) 'site': site,
      if (siteName != null) 'siteName': siteName,
      if (siteId != null) 'siteId': siteId,
      if (panelId != null) 'panelId': panelId,
      if (simNumber != null) 'simNumber': simNumber,
      if (phoneNo != null) 'phoneNo': phoneNo,
      if (deviceName != null) 'deviceName': deviceName,
      if (panelPin != null) 'panelPin': panelPin,
      if (initialPanelType != null) 'initialPanelType': initialPanelType,
      if (zoneNumber != null) 'zoneNumber': zoneNumber,
      'isEdit': isEdit,
      if (user != null) 'user': user,
      if (onSuccess != null) 'onSuccess': onSuccess,
      if (onAuthSuccess != null) 'onAuthSuccess': onAuthSuccess,
      if (onRegistered != null) 'onRegistered': onRegistered,
      ...?extraData,
    };
  }

  @override
  List<Object?> get props => [
        site,
        siteName,
        siteId,
        panelId,
        simNumber,
        phoneNo,
        deviceName,
        panelPin,
        initialPanelType,
        zoneNumber,
        isEdit,
        user,
        extraData,
      ];
}
