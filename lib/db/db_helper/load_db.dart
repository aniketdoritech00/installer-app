import 'package:di_cqur/db/db_helper/helper.dart';
import 'package:sqflite/sqflite.dart';

class LoadDB {
  LoadDB._(); // private constructor

  static Database? _db;

  /// ✅ Get database instance (initialized once)
  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await AppDatabase.instance.database;
    return _db!;
  }
}
