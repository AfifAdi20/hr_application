import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/employee_model.dart';

// Conditional import for desktop support
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as sqflite_ffi;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static bool _initialized = false;

  DatabaseHelper._init() {
    _initDatabaseFactory();
  }

  // Initialize database factory for desktop platforms
  static void _initDatabaseFactory() {
    if (!_initialized) {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        // Initialize FFI
        sqflite_ffi.sqfliteFfiInit();
        // Change the default factory - use the global databaseFactory from sqflite
        // This must be done before any database operations
        databaseFactory = sqflite_ffi.databaseFactoryFfi;
      }
      _initialized = true;
    }
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('employees.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    String dbPath;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      // For desktop, use a more accessible path
      final directory = await getDatabasesPath();
      dbPath = join(directory, filePath);
    } else {
      // For mobile platforms
      final directory = await getDatabasesPath();
      dbPath = join(directory, filePath);
    }

    return await openDatabase(dbPath, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textTypeNullable = 'TEXT';

    await db.execute('''
      CREATE TABLE employees (
        id $idType,
        name $textType,
        email $textType,
        phone $textType,
        password $textType,
        position $textTypeNullable,
        department $textTypeNullable,
        created_at $textType
      )
    ''');
  }

  // Insert employee
  Future<int> insertEmployee(Employee employee) async {
    final db = await database;
    return await db.insert('employees', employee.toMap());
  }

  // Get all employees
  Future<List<Employee>> getAllEmployees() async {
    final db = await database;
    final result = await db.query('employees', orderBy: 'created_at DESC');
    return result.map((map) => Employee.fromMap(map)).toList();
  }

  // Get employee by email
  Future<Employee?> getEmployeeByEmail(String email) async {
    final db = await database;
    final result = await db.query(
      'employees',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (result.isEmpty) return null;
    return Employee.fromMap(result.first);
  }

  // Get employee by id
  Future<Employee?> getEmployeeById(int id) async {
    final db = await database;
    final result = await db.query(
      'employees',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) return null;
    return Employee.fromMap(result.first);
  }

  // Verify login credentials
  Future<Employee?> verifyLogin(String email, String password) async {
    final db = await database;
    final result = await db.query(
      'employees',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );

    if (result.isEmpty) return null;
    return Employee.fromMap(result.first);
  }

  // Update employee
  Future<int> updateEmployee(Employee employee) async {
    final db = await database;
    return await db.update(
      'employees',
      employee.toMap(),
      where: 'id = ?',
      whereArgs: [employee.id],
    );
  }

  // Delete employee
  Future<int> deleteEmployee(int id) async {
    final db = await database;
    return await db.delete('employees', where: 'id = ?', whereArgs: [id]);
  }

  // Check if email exists
  Future<bool> emailExists(String email) async {
    final db = await database;
    final result = await db.query(
      'employees',
      where: 'email = ?',
      whereArgs: [email],
    );
    return result.isNotEmpty;
  }

  // Close database
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
