// lib/screens/todo_list_screen.dart
//
// Halaman utama aplikasi yang menampilkan daftar seluruh tugas.
//
// Fitur yang diimplementasikan:
//   - BAB 3 Dasar : Tampilkan daftar, toggle status, hapus, navigasi ke form
//   - Soal 4      : Filter berdasarkan status + pencarian judul (LIKE)
//   - Soal 5      : Filter berdasarkan kategori + tampilkan chip nama kategori
//   - Soal 1      : Tampilkan statistik dari rawQuery() (COUNT + GROUP BY)

import 'package:flutter/material.dart';
import '../models/todo.dart';
import '../models/category.dart';
import '../database/database_helper.dart';
import 'todo_form_screen.dart';
import 'statistics_screen.dart';
import 'category_screen.dart';

class TodoListScreen extends StatefulWidget {
  const TodoListScreen({super.key});

  @override
  State<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Todo> _todos = [];
  List<Category> _categories = [];
  bool _isLoading = true;

  // ── State filter dan pencarian (Soal 4 & 5) ──────────────────────────────
  int? _statusFilter;         // null=semua, 0=belum selesai, 1=sudah selesai
  int? _selectedCategoryId;   // null=semua kategori (Soal 5)
  String _keyword = '';       // kata kunci pencarian judul (Soal 4)
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Memuat tugas dan kategori dari database secara bersamaan.
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    // Memuat dua sumber data paralel agar lebih efisien
    final results = await Future.wait([
      _dbHelper.getAllTodos(
        statusFilter: _statusFilter,
        keyword: _keyword.isNotEmpty ? _keyword : null,
        categoryId: _selectedCategoryId,
      ),
      _dbHelper.getAllCategories(),
    ]);

    if (mounted) {
      setState(() {
        _todos = results[0] as List<Todo>;
        _categories = results[1] as List<Category>;
        _isLoading = false;
      });
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Aksi-aksi pengguna
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _toggleTodo(Todo todo) async {
    await _dbHelper.toggleTodoStatus(todo.id!, !todo.isDone);
    _loadData();
  }

  Future<void> _deleteTodo(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tugas'),
        content: const Text('Tugas ini akan dihapus secara permanen. Yakin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.deleteTodo(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tugas berhasil dihapus')),
        );
      }
      _loadData();
    }
  }

  Future<void> _clearCompleted() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tugas Selesai'),
        content: const Text('Semua tugas yang sudah selesai akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus Semua', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final count = await _dbHelper.clearCompletedTodos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count tugas selesai berhasil dihapus')),
        );
      }
      _loadData();
    }
  }

  Future<void> _navigateToAddForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TodoFormScreen()),
    );
    _loadData(); // Refresh setelah kembali dari form
  }

  Future<void> _navigateToEditForm(Todo todo) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TodoFormScreen(todo: todo)),
    );
    _loadData(); // Refresh setelah kembali dari form
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helper: format tanggal ISO 8601 ke tampilan yang ramah pengguna
  // ─────────────────────────────────────────────────────────────────────────
  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return isoDate;
    }
  }

  /// Menentukan warna deadline: merah jika sudah lewat, oranye jika 2 hari lagi,
  /// hijau jika masih aman.
  Color _deadlineColor(String? deadline) {
    if (deadline == null) return Colors.grey;
    final d = DateTime.tryParse(deadline);
    if (d == null) return Colors.grey;
    final diff = d.difference(DateTime.now()).inDays;
    if (diff < 0) return Colors.red;
    if (diff <= 2) return Colors.orange;
    return Colors.green.shade700;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Widget pembangun
  // ─────────────────────────────────────────────────────────────────────────

  /// Baris filter chip status tugas (Soal 4).
  Widget _buildStatusFilter() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          _filterChip(label: 'Semua', value: null, current: _statusFilter),
          const SizedBox(width: 8),
          _filterChip(
              label: 'Belum Selesai', value: 0, current: _statusFilter),
          const SizedBox(width: 8),
          _filterChip(
              label: 'Sudah Selesai', value: 1, current: _statusFilter),
        ],
      ),
    );
  }

  FilterChip _filterChip({
    required String label,
    required int? value,
    required int? current,
  }) {
    return FilterChip(
      label: Text(label),
      selected: current == value,
      onSelected: (_) {
        setState(() => _statusFilter = value);
        _loadData();
      },
    );
  }

  /// Dropdown filter berdasarkan kategori (Soal 5).
  Widget _buildCategoryFilter() {
    if (_categories.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: DropdownButtonFormField<int?>(
        value: _selectedCategoryId,
        isDense: true,
        decoration: const InputDecoration(
          labelText: 'Filter Kategori',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.label_outline, size: 20),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        items: [
          const DropdownMenuItem<int?>(
            value: null,
            child: Text('Semua Kategori'),
          ),
          ..._categories.map((cat) => DropdownMenuItem<int?>(
                value: cat.id,
                child: Text(cat.name),
              )),
        ],
        onChanged: (value) {
          setState(() => _selectedCategoryId = value);
          _loadData();
        },
      ),
    );
  }

  /// Kartu satu item tugas dalam daftar.
  Widget _buildTodoCard(Todo todo) {
    final hasDeadline = todo.deadline != null;
    final hasCategory = todo.categoryName != null;
    final hasDesc = todo.description.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        // ── Checkbox status ───────────────────────────────────────────────
        leading: Checkbox(
          value: todo.isDone,
          onChanged: (_) => _toggleTodo(todo),
        ),

        // ── Judul ─────────────────────────────────────────────────────────
        title: Text(
          todo.title,
          style: TextStyle(
            decoration: todo.isDone ? TextDecoration.lineThrough : null,
            color: todo.isDone ? Colors.grey : null,
            fontWeight: FontWeight.w600,
          ),
        ),

        // ── Subtitle: deskripsi + deadline + kategori ─────────────────────
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasDesc) ...[
              const SizedBox(height: 2),
              Text(
                todo.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: todo.isDone ? Colors.grey : null),
              ),
            ],

            const SizedBox(height: 6),

            // Baris bawah: tanggal dibuat + deadline + chip kategori
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Tanggal dibuat
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.access_time, size: 11, color: Colors.grey),
                    const SizedBox(width: 3),
                    Text(
                      _formatDate(todo.createdAt),
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),

                // Soal 3: deadline badge
                if (hasDeadline && !todo.isDone)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _deadlineColor(todo.deadline).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: _deadlineColor(todo.deadline), width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.flag,
                            size: 11, color: _deadlineColor(todo.deadline)),
                        const SizedBox(width: 3),
                        Text(
                          _formatDate(todo.deadline!),
                          style: TextStyle(
                            fontSize: 11,
                            color: _deadlineColor(todo.deadline),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Soal 5: chip nama kategori
                if (hasCategory)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: Colors.blue.shade200, width: 0.8),
                    ),
                    child: Text(
                      todo.categoryName!,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        isThreeLine: hasDesc || hasDeadline || hasCategory,

        // ── Tombol edit & hapus ───────────────────────────────────────────
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              tooltip: 'Edit tugas',
              onPressed: () => _navigateToEditForm(todo),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  size: 20, color: Colors.redAccent),
              tooltip: 'Hapus tugas',
              onPressed: () => _deleteTodo(todo.id!),
            ),
          ],
        ),
      ),
    );
  }

  /// Tampilan saat daftar kosong (tidak ada tugas atau tidak ada hasil filter).
  Widget _buildEmptyState() {
    final isFiltered = _statusFilter != null ||
        _selectedCategoryId != null ||
        _keyword.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isFiltered ? Icons.search_off : Icons.check_circle_outline,
            size: 72,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            isFiltered
                ? 'Tidak ada tugas yang sesuai\ndengan filter yang dipilih.'
                : 'Belum ada tugas.\nTekan + untuk menambahkan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
          ),
          if (isFiltered) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _statusFilter = null;
                  _selectedCategoryId = null;
                  _keyword = '';
                  _searchController.clear();
                });
                _loadData();
              },
              icon: const Icon(Icons.clear_all),
              label: const Text('Reset Semua Filter'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('To-Do List'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          // Navigasi ke halaman statistik (Soal 1: rawQuery demonstrasi)
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Statistik',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StatisticsScreen()),
            ),
          ),
          // Navigasi ke halaman manajemen kategori (Soal 5)
          IconButton(
            icon: const Icon(Icons.label_outline),
            tooltip: 'Kelola Kategori',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CategoryScreen()),
              );
              _loadData(); // Refresh jika kategori berubah
            },
          ),
          // Hapus semua tugas selesai
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Hapus semua yang selesai',
            onPressed: _clearCompleted,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Soal 4: Search bar ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari judul tugas...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _keyword.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _keyword = '');
                          _loadData();
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (value) {
                setState(() => _keyword = value);
                _loadData();
              },
            ),
          ),

          // ── Soal 4: Filter chip status ──────────────────────────────────
          _buildStatusFilter(),

          // ── Soal 5: Filter dropdown kategori ───────────────────────────
          _buildCategoryFilter(),

          const SizedBox(height: 4),
          const Divider(height: 1),

          // ── Jumlah tugas yang ditampilkan ───────────────────────────────
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Text(
                    '${_todos.length} tugas',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

          // ── Daftar tugas ────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _todos.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: ListView.builder(
                          itemCount: _todos.length,
                          // ListView.builder merender item secara lazy —
                          // hanya item yang terlihat di layar yang dibangun.
                          itemBuilder: (context, index) =>
                              _buildTodoCard(_todos[index]),
                        ),
                      ),
          ),
        ],
      ),

      // ── Tombol tambah tugas ─────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }
}
