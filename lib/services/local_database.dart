import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = kIsWeb ? 'blog_post_mod13.db' : p.join(await getDatabasesPath(), 'blog_post_mod13.db');
    _database = await openDatabase(dbPath, version: 1, onCreate: (db, version) async {
      await db.execute('CREATE TABLE session (id INTEGER PRIMARY KEY CHECK(id = 1), token TEXT, user_json TEXT)');
      await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)');
      await db.execute('CREATE TABLE posts (id INTEGER PRIMARY KEY, data TEXT NOT NULL)');
    });
    return _database!;
  }

  Future<void> saveSession(String token, String userJson) async {
    final db = await database;
    await db.insert('session', {'id': 1, 'token': token, 'user_json': userJson}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<Map<String,Object?>?> getSession() async {
    final rows = await (await database).query('session', where: 'id = 1', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }
  Future<void> clearSession() async => (await database).delete('session');
  Future<void> setSetting(String key, String value) async => (await database).insert('settings', {'key':key,'value':value}, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<String?> getSetting(String key) async {
    final rows=await (await database).query('settings',where:'key = ?',whereArgs:[key],limit:1);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }
  Future<void> cachePosts(List<Map<String,dynamic>> posts) async {
    final db=await database;
    await db.transaction((txn) async {
      await txn.delete('posts');
      final batch=txn.batch();
      for (final post in posts) {
        batch.insert(
          'posts',
          {'id': post['id'], 'data': _encode(post)},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult:true);
    });
  }
  Future<List<Map<String,dynamic>>> getCachedPosts() async {
    final rows=await (await database).query('posts',orderBy:'id DESC');
    return rows.map((r)=>_decode(r['data'] as String)).toList();
  }
  String _encode(Map<String,dynamic> value) => jsonEncode(value);
  Map<String,dynamic> _decode(String value) => Map<String,dynamic>.from(jsonDecode(value) as Map);
}
