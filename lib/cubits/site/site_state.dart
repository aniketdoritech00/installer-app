part of 'site_cubit.dart';


abstract class SiteState {}

class SiteInitial extends SiteState {}

class SiteLoading extends SiteState {}

class SiteLoaded extends SiteState {
  final List<SiteMasterModel> sites;
  SiteLoaded(this.sites);
}

class SiteByPhoneLoaded extends SiteState {
  final SiteMasterModel? site;
  SiteByPhoneLoaded(this.site);
}
class SiteError extends SiteState {
  final String message;
  SiteError(this.message);
}
