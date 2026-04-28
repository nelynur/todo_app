// lib/models/todo.dart
//
// Model data utama untuk tabel 'todos'.
//
// Perubahan dari versi dasar BAB 3:
//   - Soal 3 : Tambah properti 'deadline' (String?, format ISO 8601)
//   - Soal 5 : Tambah properti 'categoryId' (int?, foreign key ke categories)
//              dan 'categoryName' (String?, hasil JOIN — tidak disimpan ke DB)
//
// Catatan penting tipe data:
//   - id        → int?    : nullable karena belum ada saat INSERT (diisi SQLite)
//   - isDone    → bool    : disimpan sebagai INTEGER 0/1 di SQLite
//   - deadline  → String? : nullable karena tidak semua tugas punya deadline
//   - categoryId→ int?    : nullable karena kategori bersifat opsional
//   - categoryName → tidak masuk toMap() karena hanya dari hasil JOIN

class Todo {
  final int? id;
  final String title;
  final String description;
  final String createdAt;
  final bool isDone;

  // Soal 3: kolom deadline dalam format ISO 8601 (nullable — opsional)
  final String? deadline;

  // Soal 5: foreign key ke tabel categories (nullable — opsional)
  final int? categoryId;

  // Soal 5: nama kategori dari hasil JOIN, tidak disimpan ke tabel todos
  final String? categoryName;

  const Todo({
    this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    this.isDone = false,
    this.deadline,       // Soal 3
    this.categoryId,     // Soal 5
    this.categoryName,   // Soal 5 (hanya dari query JOIN)
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Konversi ke Map untuk operasi INSERT / UPDATE ke database.
  // 'categoryName' TIDAK disertakan karena bukan kolom di tabel todos.
  // ─────────────────────────────────────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'createdAt': createdAt,
      'isDone': isDone ? 1 : 0, // SQLite tidak punya tipe BOOLEAN
      'deadline': deadline,     // Soal 3: bisa null
      'categoryId': categoryId, // Soal 5: bisa null
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Factory constructor: mengonversi Map dari database menjadi objek Todo.
  // Mendukung hasil query biasa maupun hasil JOIN (yang menyertakan
  // kolom 'categoryName' dari tabel categories).
  // ─────────────────────────────────────────────────────────────────────────
  factory Todo.fromMap(Map<String, dynamic> map) {
    return Todo(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      createdAt: map['createdAt'] as String,
      isDone: map['isDone'] == 1,
      deadline: map['deadline'] as String?,       // Soal 3
      categoryId: map['categoryId'] as int?,       // Soal 5
      categoryName: map['categoryName'] as String?, // Soal 5 (dari JOIN)
    );
  }

  /// Membuat salinan objek Todo dengan nilai properti yang diperbarui.
  /// Berguna saat hanya satu atau dua field yang berubah (misal: toggle isDone).
  Todo copyWith({
    int? id,
    String? title,
    String? description,
    String? createdAt,
    bool? isDone,
    String? deadline,
    int? categoryId,
    String? categoryName,
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      isDone: isDone ?? this.isDone,
      deadline: deadline ?? this.deadline,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
    );
  }

  @override
  String toString() =>
      'Todo(id: $id, title: $title, isDone: $isDone, deadline: $deadline, categoryId: $categoryId)';
}
