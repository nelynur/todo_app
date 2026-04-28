// lib/database/database_helper.dart
//
// Kelas utama pengelola basis data SQLite untuk aplikasi To-Do List.
//
// Implementasi mencakup:
//   - BAB 3 Dasar : Pola Singleton, inisialisasi DB, CRUD tabel todos
//   - Soal 1      : Contoh query() vs rawQuery() dengan statistik
//   - Soal 3      : Skema dengan kolom 'deadline', migrasi _onUpgrade()
//   - Soal 4      : Filter status + pencarian LIKE pada judul
//   - Soal 5      : Tabel 'categories', CRUD kategori, JOIN query
//
// Versi database:
//   v1 → Skema awal (todos + categories)
//   v2 → Tambah kolom deadline (migrasi via ALTER TABLE)

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/todo.dart';
import '../models/category.dart';

class DatabaseHelper {
  // ───────────────────────────────────────────────────────────────────────────
  // POLA SINGLETON
  // Memastikan hanya ada satu instance DatabaseHelper dan satu koneksi DB
  // yang aktif sepanjang siklus hidup aplikasi.
  // ───────────────────────────────────────────────────────────────────────────

  /// Satu-satunya instance yang tersimpan sebagai variabel statis privat.
  static final DatabaseHelper _instance = DatabaseHelper._internal();

  /// Constructor privat — mencegah pembuatan instance dari luar kelas ini.
  DatabaseHelper._internal();

  /// Factory constructor — selalu mengembalikan instance yang sama.
  factory DatabaseHelper() => _instance;

  /// Objek database yang di-cache setelah pertama kali dibuka (lazy init).
  static Database? _database;

  // ───────────────────────────────────────────────────────────────────────────
  // INISIALISASI DATABASE
  // ───────────────────────────────────────────────────────────────────────────

  /// Getter 'database': membuka koneksi DB jika belum ada, lalu me-cache-nya.
  /// Pola lazy initialization ini memastikan DB hanya dibuka satu kali.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Menentukan lokasi file .db dan membuka koneksi dengan sqflite.
  Future<Database> _initDatabase() async {
    // getDatabasesPath() mengembalikan direktori penyimpanan internal aplikasi
    // yang tepat untuk masing-masing platform (Android / iOS).
    final databasesPath = await getDatabasesPath();

    // join() dari package 'path' menyusun jalur lintas platform dengan benar.
    final path = join(databasesPath, 'todo_app.db');

    return await openDatabase(
      path,
      version: 2,        // Versi 2: sudah termasuk kolom 'deadline' (Soal 3)
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      // Mengaktifkan dukungan foreign key di SQLite (nonaktif secara default)
      onOpen: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // CALLBACK onCreate — dipanggil saat file database belum pernah ada
  // ───────────────────────────────────────────────────────────────────────────
  Future<void> _onCreate(Database db, int version) async {
    // ── Tabel categories (Soal 5) ──────────────────────────────────────────
    await db.execute('''
      CREATE TABLE categories (
        id   INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT    NOT NULL
      )
    ''');

    // ── Tabel todos ────────────────────────────────────────────────────────
    // Soal 3 : kolom 'deadline' TEXT (nullable, format ISO 8601)
    // Soal 5 : kolom 'categoryId' INTEGER (foreign key ke categories, nullable)
    await db.execute('''
      CREATE TABLE todos (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        title       TEXT    NOT NULL,
        description TEXT,
        isDone      INTEGER NOT NULL DEFAULT 0,
        createdAt   TEXT    NOT NULL,
        deadline    TEXT,
        categoryId  INTEGER,
        FOREIGN KEY (categoryId) REFERENCES categories(id)
          ON DELETE SET NULL
      )
    ''');

    // Seed data: kategori default agar aplikasi langsung dapat digunakan
    await db.insert('categories', {'name': 'Pekerjaan'});
    await db.insert('categories', {'name': 'Pribadi'});
    await db.insert('categories', {'name': 'Belanja'});
    await db.insert('categories', {'name': 'Kesehatan'});
  }

  // ───────────────────────────────────────────────────────────────────────────
  // CALLBACK onUpgrade — dipanggil saat versi DB dinaikkan (Soal 3)
  // ───────────────────────────────────────────────────────────────────────────
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Migrasi v1 → v2: menambahkan kolom deadline ke tabel todos.
    // ALTER TABLE di SQLite hanya mendukung ADD COLUMN.
    // Baris lama secara otomatis mendapat nilai NULL pada kolom baru.
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE todos ADD COLUMN deadline TEXT',
      );
    }

    // Migrasi v2 → v3 dapat ditambahkan di sini:
    // if (oldVersion < 3) { ... }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // OPERASI CRUD — TABEL todos
  // ───────────────────────────────────────────────────────────────────────────

  // ── CREATE ─────────────────────────────────────────────────────────────────

  /// Menyimpan tugas baru ke tabel todos.
  /// Mengembalikan id baris yang baru disisipkan (ditetapkan oleh SQLite).
  Future<int> insertTodo(Todo todo) async {
    try {
      final db = await database;
      return await db.insert(
        'todos',
        todo.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on DatabaseException catch (e) {
      throw Exception('Gagal menyimpan tugas: ${e.toString()}');
    }
  }

  // ── READ (Soal 1: query() + Soal 4: filter + Soal 5: JOIN) ────────────────

  /// Mengambil seluruh tugas dengan dukungan filter status dan pencarian judul.
  ///
  /// Soal 4 — Filter & Pencarian:
  ///   [statusFilter] : null=semua, 0=belum selesai, 1=sudah selesai
  ///   [keyword]      : kata kunci pencarian pada kolom title (LIKE %keyword%)
  ///   [categoryId]   : filter berdasarkan kategori (null = semua)
  ///
  /// Soal 5 — JOIN:
  ///   Menyertakan nama kategori melalui LEFT JOIN dengan tabel categories.
  Future<List<Todo>> getAllTodos({
    int? statusFilter,
    String? keyword,
    int? categoryId,
  }) async {
    final db = await database;

    // Membangun klausa WHERE secara dinamis berdasarkan filter yang aktif.
    // Pendekatan ini lebih aman daripada string concatenation langsung.
    final List<String> conditions = [];
    final List<dynamic> args = [];

    if (statusFilter != null) {
      conditions.add('t.isDone = ?');
      args.add(statusFilter);
    }

    // Soal 4 — Pencarian LIKE: % di kiri dan kanan = mengandung keyword
    if (keyword != null && keyword.trim().isNotEmpty) {
      conditions.add('t.title LIKE ?');
      args.add('%${keyword.trim()}%');
    }

    // Soal 5 — Filter kategori
    if (categoryId != null) {
      conditions.add('t.categoryId = ?');
      args.add(categoryId);
    }

    final whereClause =
        conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    // Soal 5 — rawQuery() dengan LEFT JOIN untuk mendapatkan nama kategori.
    // Ini juga menjadi contoh jawaban Soal 1 (kapan rawQuery() digunakan):
    // query() tidak mendukung JOIN antar tabel, sehingga rawQuery() diperlukan.
    final List<Map<String, dynamic>> maps = await db.rawQuery(
      '''
      SELECT
        t.id,
        t.title,
        t.description,
        t.isDone,
        t.createdAt,
        t.deadline,
        t.categoryId,
        c.name AS categoryName
      FROM todos t
      LEFT JOIN categories c ON t.categoryId = c.id
      $whereClause
      ORDER BY t.createdAt DESC
      ''',
      args.isNotEmpty ? args : null,
    );

    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  /// Mengambil satu tugas berdasarkan id.
  /// Mengembalikan null jika tidak ditemukan.
  Future<Todo?> getTodoById(int id) async {
    final db = await database;
    // Contoh Soal 1: query() cocok untuk SELECT sederhana satu tabel
    // dengan kondisi WHERE tunggal — tidak memerlukan JOIN.
    final List<Map<String, dynamic>> maps = await db.query(
      'todos',
      where: 'id = ?',
      whereArgs: [id], // whereArgs dipisah untuk mencegah SQL injection
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Todo.fromMap(maps.first);
  }

  // ── UPDATE ─────────────────────────────────────────────────────────────────

  /// Memperbarui seluruh konten tugas (judul, deskripsi, deadline, kategori).
  /// Mengembalikan jumlah baris yang diperbarui (seharusnya 1).
  Future<int> updateTodo(Todo todo) async {
    final db = await database;
    return await db.update(
      'todos',
      todo.toMap(),
      where: 'id = ?',
      whereArgs: [todo.id],
    );
  }

  /// Mengubah status selesai/belum selesai tanpa memproses kolom lainnya.
  /// Lebih efisien daripada updateTodo() untuk operasi toggle checkbox.
  Future<int> toggleTodoStatus(int id, bool isDone) async {
    final db = await database;
    return await db.update(
      'todos',
      {'isDone': isDone ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── DELETE ─────────────────────────────────────────────────────────────────

  /// Menghapus satu tugas berdasarkan id.
  /// Mengembalikan jumlah baris yang dihapus.
  Future<int> deleteTodo(int id) async {
    final db = await database;
    return await db.delete(
      'todos',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Menghapus semua tugas yang sudah selesai (isDone = 1) sekaligus.
  Future<int> clearCompletedTodos() async {
    final db = await database;
    return await db.delete(
      'todos',
      where: 'isDone = ?',
      whereArgs: [1],
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // SOAL 1 — Demonstrasi query() vs rawQuery()
  // ───────────────────────────────────────────────────────────────────────────

  /// Contoh penggunaan query() — SELECT sederhana satu tabel.
  /// Digunakan saat tidak butuh JOIN atau agregasi.
  Future<List<Todo>> getTodosSelesai() async {
    final db = await database;
    // query() aman dari SQL injection dan lebih mudah dibaca untuk kasus sederhana
    final maps = await db.query(
      'todos',
      where: 'isDone = ?',
      whereArgs: [1],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Todo.fromMap(maps[i]));
  }

  /// Contoh penggunaan rawQuery() — GROUP BY + COUNT (tidak bisa dengan query()).
  /// Mengembalikan statistik jumlah tugas per status.
  Future<Map<String, int>> getStatistikTugas() async {
    final db = await database;
    // rawQuery() diperlukan karena query() tidak mendukung GROUP BY dan COUNT
    final result = await db.rawQuery('''
      SELECT isDone, COUNT(*) AS jumlah
      FROM todos
      GROUP BY isDone
    ''');

    int belumSelesai = 0;
    int sudahSelesai = 0;

    for (final row in result) {
      if (row['isDone'] == 0) {
        belumSelesai = row['jumlah'] as int;
      } else {
        sudahSelesai = row['jumlah'] as int;
      }
    }

    return {
      'total': belumSelesai + sudahSelesai,
      'belumSelesai': belumSelesai,
      'sudahSelesai': sudahSelesai,
    };
  }

  // ───────────────────────────────────────────────────────────────────────────
  // SOAL 5 — CRUD TABEL categories
  // ───────────────────────────────────────────────────────────────────────────

  /// Menyimpan kategori baru ke tabel categories.
  Future<int> insertCategory(Category category) async {
    final db = await database;
    return await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Mengambil semua kategori, diurutkan alfabetis.
  Future<List<Category>> getAllCategories() async {
    final db = await database;
    final maps = await db.query('categories', orderBy: 'name ASC');
    return List.generate(maps.length, (i) => Category.fromMap(maps[i]));
  }

  /// Memperbarui nama kategori.
  Future<int> updateCategory(Category category) async {
    final db = await database;
    return await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  /// Menghapus kategori. Berkat ON DELETE SET NULL di skema, semua tugas
  /// yang menggunakan kategori ini akan memiliki categoryId = NULL,
  /// bukan ikut terhapus.
  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // TRANSAKSI — Contoh operasi majemuk atomik (BAB 3 Subbab 3.8.2)
  // ───────────────────────────────────────────────────────────────────────────

  /// Menyimpan tugas baru sekaligus mencatat log aktivitas dalam satu transaksi.
  /// Jika salah satu operasi gagal, seluruh perubahan di-rollback otomatis.
  Future<void> insertTodoWithLog(Todo todo, String logMessage) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('todos', todo.toMap());
      // Tabel activity_logs diperlukan jika ingin mengaktifkan fitur ini
      // await txn.insert('activity_logs', {
      //   'message': logMessage,
      //   'createdAt': DateTime.now().toIso8601String(),
      // });
    });
  }

  // ───────────────────────────────────────────────────────────────────────────
  // MENUTUP KONEKSI (opsional, biasanya tidak diperlukan)
  // ───────────────────────────────────────────────────────────────────────────
  Future<void> closeDatabase() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
