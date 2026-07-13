import '../db_helper/helper.dart';
import '../db_model/device_status_model.dart';

Future<DeviceStatus?> getLatestStatus(int userId) async {
  final db = await AppDatabase.instance.database;


  final res = await db.query(
    'device_status',
    where: 'user_id = ?',
    whereArgs: [userId],
    orderBy: 'id DESC',
    limit: 1,
  );

  if (res.isEmpty) return null;
  return DeviceStatus.fromMap(res.first);
}
