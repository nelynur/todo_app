// lib/main.dart
//
// Entry point aplikasi To-Do List — BAB 3 Data Persistence dengan SQLite.
//
// Struktur proyek:
//   lib/
//   ├── main.dart                       ← titik masuk aplikasi
//   ├── models/
//   │   ├── todo.dart                   ← model data tugas
//   │   └── category.dart               ← model data kategori (Soal 5)
//   ├── database/
//   │   └── database_helper.dart        ← singleton DB + seluruh CRUD
//   └── screens/
//       ├── todo_list_screen.dart       ← halaman utama daftar tugas
//       ├── todo_form_screen.dart       ← formulir tambah / edit tugas
//       ├── statistics_screen.dart      ← statistik tugas (Soal 1)
//       └── category_screen.dart        ← manajemen kategori (Soal 5)

import 'package:flutter/material.dart';
import 'screens/todo_list_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'To-Do List SQLite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
          cardTheme: CardThemeData(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        inputDecorationTheme: InputDecorationTheme(
          border: const OutlineInputBorder(),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
      ),
      home: const TodoListScreen(),
    );
  }
}
