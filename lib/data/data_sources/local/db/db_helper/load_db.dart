import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:sqflite/sqflite.dart';

class LoadDB {
  LoadDB._();

  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await AppDatabase.instance.database;
    return _db!;
  }
}
