import 'package:equatable/equatable.dart';
import 'package:di_cqur/data/models/create_site_model.dart';

class SiteSettingsState extends Equatable {
  final SiteMasterModel? site;
  final bool isSilentModeOn;
  final bool isSilentModeLoading;
  final bool isLoading;
  final String? errorMessage;

  const SiteSettingsState({
    this.site,
    this.isSilentModeOn = false,
    this.isSilentModeLoading = false,
    this.isLoading = false,
    this.errorMessage,
  });

  SiteSettingsState copyWith({
    SiteMasterModel? site,
    bool? isSilentModeOn,
    bool? isSilentModeLoading,
    bool? isLoading,
    String? errorMessage,
  }) {
    return SiteSettingsState(
      site: site ?? this.site,
      isSilentModeOn: isSilentModeOn ?? this.isSilentModeOn,
      isSilentModeLoading: isSilentModeLoading ?? this.isSilentModeLoading,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        site,
        isSilentModeOn,
        isSilentModeLoading,
        isLoading,
        errorMessage,
      ];
}
