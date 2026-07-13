import 'package:di_cqur/db/add_user.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'package:flutter/material.dart';

// import your files
// import 'user_model.dart';
// import 'db_helper.dart';
// import 'user_list_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // sample insert (optional – for testing)
  final user = UserModel(
    name: 'Ayush',
    email: 'ayush@gmail.com',
  );

  await insertUser(user);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'User Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const UserListPage(),
    );
  }
}

class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  Future<List<UserModel>> fetchUsers() async {
    return await getUsers(); // your existing method
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Final Users'),
      ),
      body: FutureBuilder<List<UserModel>>(
        future: fetchUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          final users = snapshot.data ?? [];

          if (users.isEmpty) {
            return const Center(child: Text('No users found'));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(user.name),
                  subtitle: Text(user.email),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddUserPage()),
          );

          if (result == true) {
            setState(() {}); // refresh users
          }
        },
        child: const Icon(Icons.add),
      ),

    );

  }
}

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  factory DatabaseHelper() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'app.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        email TEXT
      )
    ''');
  }
}

class UserModel {
  int? id;
  String name;
  String email;

  UserModel({
    this.id,
    required this.name,
    required this.email,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      email: map['email'],
    );
  }
}


Future<int> insertUser(UserModel user) async {
  final db = await DatabaseHelper().database;
  return await db.insert('users', user.toMap());
}
Future<List<UserModel>> getUsers() async {
  final db = await DatabaseHelper().database;
  final List<Map<String, dynamic>> result =
  await db.query('users');

  return result.map((e) => UserModel.fromMap(e)).toList();
}

// Future<int> updateUser(UserModel user) async {
//   final db = await DatabaseHelper().database;
//   return await db.update(
//     'users',
//     user.toMap(),
//     where: 'id = ?',
//     whereArgs: [user.id],
//   );
// }
// , Future<int> deleteUser(int id) async {
//   final db = await DatabaseHelper().database;
//   return await db.delete(
//     'users',
//     where: 'id = ?',
//     whereArgs: [id],
//   );
// }

