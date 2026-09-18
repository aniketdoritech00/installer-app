part of 'zone_label_cubit.dart';

abstract class ZoneState {}

class ZoneInitial extends ZoneState {}

class ZoneLoading extends ZoneState {}

class ZoneLoaded extends ZoneState {
  final List<ZoneMasterModel> zones;
  final int? siteId;
  final bool isFromSms;

  ZoneLoaded(this.zones, {this.siteId, this.isFromSms = false});
}

class ZoneError extends ZoneState {
  final String message;

  ZoneError(this.message);
}

class ZoneLabelUpdated extends ZoneState {
  final String message;

  ZoneLabelUpdated(this.message);
}

// part of 'zone_label_cubit.dart';
// abstract class ZoneState {}
//
// class ZoneInitial extends ZoneState {}
//
// class ZoneLoading extends ZoneState {}
//
// class ZoneLoaded extends ZoneState {
//   final Map<int?, ZoneMasterModel> zoneMap;
//
//   ZoneLoaded(this.zoneMap);
// }
//
// class ZoneError extends ZoneState {
//   final String message;
//
//   ZoneError(this.message);
// }
