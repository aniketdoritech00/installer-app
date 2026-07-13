import 'package:bloc/bloc.dart';
import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:flutter/material.dart';
import '../../repository/site_repo.dart';
import '../../shared_preference/save_protection_mode.dart';

part 'site_state.dart';

class SiteCubit extends Cubit<SiteState> {
  final SiteRepository repo = SiteRepository();

  SiteCubit() : super(SiteInitial());

  Future<void> loadSites() async {
    emit(SiteLoading());
    try {
      final sites = await repo.getAll();
      emit(SiteLoaded(sites));
    } catch (e, s) {
      print("print stack of site get $s");
      emit(SiteError(e.toString()));
    }
  }

  Future<void> updateProtectionMode(String simNumber, String mode) async {
    try {
      // Save locally
      await SaveProtectionMode().saveProtectionMode(simNumber, mode);

      // Update database/API
      await SiteRepository().updateProtectionMode(simNumber, mode);

      // Refresh site list
      await loadSites();
    } catch (e) {
      emit(SiteError(e.toString()));
    }
  }

  Future<void> updateDeviceStatus(String simNumber, int isEnable) async {
    try {
      // Update database/API
      await SiteRepository().updateDeviceStatus(simNumber, isEnable);

      // Refresh site list
      await loadSites();
    } catch (e) {
      emit(SiteError(e.toString()));
    }
  }

  Future<void> loadSiteByPhone(String phone) async {
    //emit(SiteLoading());
    try {
      final sites = await repo.getByPhone(phone);

      emit(SiteByPhoneLoaded(sites));
    } catch (e) {
      emit(SiteError(e.toString()));
    }
  }

  Future<void> addSite(SiteMasterModel site) async {
    await repo.insert(site);
    loadSites();
  }

  Future<void> updateSite(SiteMasterModel site) async {
    debugPrint("updateSite() called");
    debugPrint("Site data: $site");

    try {
      debugPrint("Calling repo.update...");
      final id = await repo.update(site);
      debugPrint("repo.update completed successfully with $id");

      debugPrint("Calling loadSites...");
      if (id.isNotEmpty) {
        loadSites();
        debugPrint("loadSites called");
      }
    } catch (e, stackTrace) {
      debugPrint("Error in updateSite: $e");
      debugPrint("StackTrace: $stackTrace");
    }
  }
  //
  // Future<void> updateSite(SiteMasterModel site) async {
  //   await repo.update(site);
  //   loadSites();
  // }

  Future<void> deleteSite(int id) async {
    await repo.delete(id);
    loadSites();
  }
}
