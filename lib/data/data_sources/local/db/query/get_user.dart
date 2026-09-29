
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';

import '../database_helper.dart';

Future<UserModel?> loginUser(String input) async {
  final db = await AppDatabase.instance.database;

  final res = await db.query(
    'users',
    where: 'email = ? OR phone_no = ?',
    whereArgs: [input, input],
    limit: 1,
  );

  if (res.isEmpty) return null;

  return UserModel.fromMap(res.first);
}
