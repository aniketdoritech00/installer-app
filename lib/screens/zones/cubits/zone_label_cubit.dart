import 'package:di_cqur/core/services/zone_loader_service.dart';
import 'package:di_cqur/data/models/settings_model/external_zone_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'zone_label_state.dart';

class ZoneCubit extends Cubit<ZoneState> {
  final ZoneService _zoneService = ZoneService();

  ZoneCubit() : super(ZoneInitial());

  Future<void> loadZones(
    int siteId, {
    bool isFromSms = false,
    bool silent = false,
  }) async {
    try {
      debugPrint(
        "loadZones() called: $siteId (isFromSms: $isFromSms, silent: $silent)",
      );
      if (state is! ZoneLoaded && !silent) {
        emit(ZoneLoading());
      }

      final zones = await ZoneLoaderService.loadZones(siteId);
      await _zoneService.syncExternalZonesFromAlerts(siteId);
      final externalZones = await _zoneService.getExternalZonesBySiteId(siteId);

      debugPrint("Loaded zones count: ${zones.length}");

      emit(
        ZoneLoaded(
          zones,
          externalZones: externalZones,
          siteId: siteId,
          isFromSms: isFromSms,
        ),
      );
    } catch (e) {
      debugPrint(" loadZones ERROR: $e");
      if (state is! ZoneLoaded) {
        emit(ZoneError("Failed to load zones"));
      }
    }
  }

  Future<void> toggleZone(int zoneId, bool value) async {
    if (state is! ZoneLoaded) return;

    final current = (state as ZoneLoaded).zones;
    final siteId = (state as ZoneLoaded).siteId;

    final index = current.indexWhere((z) => z.id == zoneId);
    if (index == -1) return;

    final updatedZone = current[index].copyWith(isActive: value);

    await _zoneService.upsertZone(updatedZone);

    current[index] = updatedZone;

    emit(
      ZoneLoaded(
        List.from(current),
        externalZones: (state as ZoneLoaded).externalZones,
        siteId: siteId,
      ),
    );
  }

  Future<void> enableAll() async {
    if (state is! ZoneLoaded) return;

    final zones = (state as ZoneLoaded).zones;
    final siteId = (state as ZoneLoaded).siteId;

    final updatedZones = zones.map((z) => z.copyWith(isActive: true)).toList();

    await _zoneService.upsertZones(updatedZones);

    emit(
      ZoneLoaded(
        updatedZones,
        externalZones: (state as ZoneLoaded).externalZones,
        siteId: siteId,
      ),
    );
  }

  Future<void> disableAll() async {
    if (state is! ZoneLoaded) return;

    final zones = (state as ZoneLoaded).zones;
    final siteId = (state as ZoneLoaded).siteId;

    final updatedZones = zones.map((z) => z.copyWith(isActive: false)).toList();

    await _zoneService.upsertZones(updatedZones);

    emit(
      ZoneLoaded(
        updatedZones,
        externalZones: (state as ZoneLoaded).externalZones,
        siteId: siteId,
      ),
    );
  }

  Future<void> updateLabel({required int zoneId, required String label}) async {
    if (state is! ZoneLoaded) return;

    final currentZones = (state as ZoneLoaded).zones;
    final siteId = (state as ZoneLoaded).siteId;

    try {
      debugPrint("✏️ updateLabel called");
      debugPrint("➡️ zoneId: $zoneId, label: $label");

      final index = currentZones.indexWhere((z) => z.id == zoneId);

      if (index == -1) {
        debugPrint("❌ Zone not found for id: $zoneId");
        return;
      }

      final updatedZone = currentZones[index].copyWith(zoneLabel: label);

      debugPrint("📤 Updating DB: ${updatedZone.toMap()}");

      await _zoneService.upsertZone(updatedZone);

      final updatedList = List<ZoneMasterModel>.from(currentZones);
      updatedList[index] = updatedZone;

      debugPrint("✅ UI state updated");

      emit(
        ZoneLoaded(
          updatedList,
          externalZones: (state as ZoneLoaded).externalZones,
          siteId: siteId,
        ),
      );
    } catch (e, stack) {
      debugPrint("❌ updateLabel ERROR: $e");
      debugPrint("👉 Stack: $stack");

      emit(ZoneError("Failed to update label"));
    }
  }

  Future<void> updateMessage({
    required int zoneId,
    required String message,
  }) async {
    if (state is! ZoneLoaded) return;

    final currentZones = (state as ZoneLoaded).zones;
    final siteId = (state as ZoneLoaded).siteId;

    try {
      debugPrint("✏️ updateLabel called");
      debugPrint("➡️ zoneId: $zoneId, label: $message");

      final index = currentZones.indexWhere((z) => z.id == zoneId);

      if (index == -1) {
        debugPrint("Zone not found for id: $zoneId");
        return;
      }

      final updatedZone = currentZones[index].copyWith(zoneMessage: message);

      debugPrint("Updating DB: ${updatedZone.toMap()}");

      await _zoneService.upsertZone(updatedZone);

      final updatedList = List<ZoneMasterModel>.from(currentZones);
      updatedList[index] = updatedZone;

      debugPrint("✅ UI state updated");

      emit(
        ZoneLoaded(
          updatedList,
          externalZones: (state as ZoneLoaded).externalZones,
          siteId: siteId,
        ),
      );
    } catch (e, stack) {
      debugPrint("❌ updateLabel ERROR: $e");
      debugPrint("👉 Stack: $stack");

      emit(ZoneError("Failed to update label"));
    }
  }

  void showMoreAlert(BuildContext context, String title, String msg) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor:
              Theme.of(context).dialogTheme.backgroundColor ??
              Theme.of(context).colorScheme.surface,

          title: Text(
            title,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),

          content: SingleChildScrollView(
            child: Text(
              msg.trim().isNotEmpty ? msg : "No System Message",
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 16,
              ),
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                "OK",
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ),
          ],
        );
      },
    );
  }
}
