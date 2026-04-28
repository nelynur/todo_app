# To-Do List SQLite — BAB 3 Flutter Data Persistence

Proyek aplikasi To-Do List lengkap yang mengimplementasikan seluruh materi
BAB 3 beserta jawaban semua soal latihan (Soal 1–5).

---

## Struktur Proyek

```
lib/
├── main.dart                     Titik masuk aplikasi
├── models/
│   ├── todo.dart                 Model data tugas (+ deadline Soal 3, + categoryId Soal 5)
│   └── category.dart             Model data kategori (Soal 5)
├── database/
│   └── database_helper.dart      Singleton DB + seluruh operasi CRUD
└── screens/
    ├── todo_list_screen.dart     Halaman utama (+ filter Soal 4, + kategori Soal 5)
    ├── todo_form_screen.dart     Form tambah/edit (+ deadline Soal 3, + dropdown Soal 5)
    ├── statistics_screen.dart    Statistik tugas — demo Soal 1 (rawQuery)
    └── category_screen.dart      Manajemen kategori — Soal 5
```

---

## Cara Menjalankan

```bash
# 1. Install dependencies
flutter pub get

# 2. Jalankan di emulator/device
flutter run
```

---

## Soal Latihan yang Diimplementasikan

### Soal 1 — query() vs rawQuery()
- **File:** `database_helper.dart` → `getTodoById()` & `getStatistikTugas()`
- **File:** `statistics_screen.dart` → tampilkan statistik hasil rawQuery
- `query()` digunakan untuk SELECT sederhana (satu tabel, WHERE tunggal)
- `rawQuery()` digunakan untuk GROUP BY + COUNT yang tidak bisa pakai query()

### Soal 2 — Pemilihan Mekanisme Penyimpanan
- Preferensi bahasa → **SharedPreferences** (data tunggal, sederhana)
- Riwayat transaksi → **SQLite** (data kompleks, butuh query SQL)

### Soal 3 — Kolom deadline
- **File:** `todo.dart` → properti `deadline` (String?, nullable)
- **File:** `database_helper.dart` → skema `_onCreate()` + migrasi `_onUpgrade()`
- **File:** `todo_form_screen.dart` → date picker untuk memilih deadline
- **File:** `todo_list_screen.dart` → badge deadline dengan warna status

### Soal 4 — Filter & Pencarian
- **File:** `database_helper.dart` → parameter `statusFilter`, `keyword`, `categoryId`
- **File:** `todo_list_screen.dart` → SearchBar + FilterChip status + DropdownButton kategori
- Pencarian menggunakan klausa `LIKE '%keyword%'` melalui whereArgs

### Soal 5 — Kategorisasi dengan Relasi Dua Tabel
- **File:** `category.dart` → model Category
- **File:** `database_helper.dart` → tabel categories + CRUD + LEFT JOIN query
- **File:** `category_screen.dart` → halaman manajemen kategori (tambah/edit/hapus)
- **File:** `todo_form_screen.dart` → dropdown pilih kategori saat input tugas
- **File:** `todo_list_screen.dart` → chip nama kategori + filter per kategori

---

## Versi Database

| Versi | Perubahan |
|-------|-----------|
| v1    | Skema awal: tabel `todos` + tabel `categories` + seed data kategori default |
| v2    | Tambah kolom `deadline TEXT` (Soal 3) via `ALTER TABLE` di `_onUpgrade()` |

---

## Fitur Aplikasi

- Tambah, edit, hapus tugas
- Tandai tugas selesai/belum (checkbox)
- Hapus semua tugas selesai sekaligus
- Batas waktu (deadline) dengan warna status (merah/oranye/hijau)
- Kategori tugas dengan relasi tabel
- Filter berdasarkan status (semua/belum/selesai)
- Filter berdasarkan kategori
- Pencarian judul tugas
- Halaman statistik (total, selesai, pending, progress bar)
- Manajemen kategori (tambah, edit, hapus)
- Pull-to-refresh daftar tugas

---

## Keamanan (SQL Injection Prevention)

Seluruh kode menggunakan `whereArgs` terpisah dari klausa WHERE:

```dart
// AMAN — nilai dipisah dari struktur SQL
db.query('todos', where: 'id = ?', whereArgs: [id]);

// TIDAK AMAN — jangan lakukan ini
db.rawQuery("SELECT * FROM todos WHERE title = '$userInput'");
```
