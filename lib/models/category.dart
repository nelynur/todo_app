// lib/models/category.dart
//
// Model data untuk tabel 'categories'.
// Diimplementasikan untuk fitur kategorisasi tugas (Soal Latihan 5).
//
// Setiap instance Category merepresentasikan satu baris pada tabel categories.
// Metode toMap() dan fromMap() menjembatani konversi antara objek Dart
// dan format Map<String, dynamic> yang digunakan oleh sqflite.

class Category {
  final int? id;
  final String name;

  const Category({
    this.id,
    required this.name,
  });

  /// Mengonversi objek Category menjadi Map untuk disimpan ke database.
  /// Kolom 'id' sengaja disertakan agar bisa digunakan saat UPDATE;
  /// saat INSERT, sqflite akan mengabaikan nilai null pada kolom AUTOINCREMENT.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
    };
  }

  /// Factory constructor: mengonversi Map dari database menjadi objek Category.
  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as int?,
      name: map['name'] as String,
    );
  }

  @override
  String toString() => 'Category(id: $id, name: $name)';
}
