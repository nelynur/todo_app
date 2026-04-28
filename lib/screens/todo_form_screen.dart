// lib/screens/todo_form_screen.dart
//
// Halaman formulir untuk menambah tugas baru dan menyunting tugas yang sudah ada.
//
// Fitur tambahan dari latihan:
//   - Soal 3 : Input field 'deadline' dengan date picker
//   - Soal 5 : Dropdown pilih kategori

import 'package:flutter/material.dart';
import '../models/todo.dart';
import '../models/category.dart';
import '../database/database_helper.dart';

class TodoFormScreen extends StatefulWidget {
  /// Jika [todo] null → mode tambah. Jika berisi data → mode edit.
  final Todo? todo;

  const TodoFormScreen({super.key, this.todo});

  @override
  State<TodoFormScreen> createState() => _TodoFormScreenState();
}

class _TodoFormScreenState extends State<TodoFormScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  bool _isSaving = false;

  // Soal 3: state untuk deadline
  DateTime? _selectedDeadline;

  // Soal 5: state untuk kategori
  List<Category> _categories = [];
  int? _selectedCategoryId;

  /// true jika halaman ini dalam mode penyuntingan (bukan tambah baru).
  bool get _isEditMode => widget.todo != null;

  @override
  void initState() {
    super.initState();
    _loadCategories();

    // Jika mode edit, isi semua field dengan data tugas yang sudah ada
    if (_isEditMode) {
      final todo = widget.todo!;
      _titleController.text = todo.title;
      _descController.text = todo.description;
      _selectedCategoryId = todo.categoryId;

      // Soal 3: parse deadline dari string ISO 8601 ke DateTime
      if (todo.deadline != null) {
        _selectedDeadline = DateTime.tryParse(todo.deadline!);
      }
    }
  }

  @override
  void dispose() {
    // Wajib dipanggil untuk membebaskan resource dan mencegah memory leak
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  /// Memuat daftar kategori dari database untuk ditampilkan di dropdown.
  Future<void> _loadCategories() async {
    final categories = await _dbHelper.getAllCategories();
    if (mounted) {
      setState(() => _categories = categories);
    }
  }

  /// Menampilkan date picker dan menyimpan tanggal yang dipilih.
  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      helpText: 'Pilih Batas Waktu',
      confirmText: 'Pilih',
      cancelText: 'Batal',
    );
    if (picked != null) {
      setState(() => _selectedDeadline = picked);
    }
  }

  /// Format DateTime menjadi string yang ramah pengguna untuk ditampilkan di UI.
  String _formatDeadlineDisplay(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Menyimpan tugas ke database setelah validasi form berhasil.
  Future<void> _saveTodo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      if (_isEditMode) {
        // ── Mode Edit: perbarui tugas yang sudah ada ──────────────────────
        final updatedTodo = Todo(
          id: widget.todo!.id,
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          isDone: widget.todo!.isDone,
          createdAt: widget.todo!.createdAt,
          deadline: _selectedDeadline?.toIso8601String(),   // Soal 3
          categoryId: _selectedCategoryId,                   // Soal 5
        );
        await _dbHelper.updateTodo(updatedTodo);
      } else {
        // ── Mode Tambah: buat tugas baru ──────────────────────────────────
        final newTodo = Todo(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          createdAt: DateTime.now().toIso8601String(),
          deadline: _selectedDeadline?.toIso8601String(),   // Soal 3
          categoryId: _selectedCategoryId,                   // Soal 5
        );
        await _dbHelper.insertTodo(newTodo);
      }

      // Kembali ke halaman sebelumnya setelah berhasil menyimpan.
      // Pengecekan 'mounted' wajib sebelum operasi UI pasca async.
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan tugas: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Tugas' : 'Tambah Tugas'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Field Judul ─────────────────────────────────────────────
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Judul Tugas *',
                  hintText: 'Masukkan judul tugas',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul tugas tidak boleh kosong';
                  }
                  if (value.trim().length < 3) {
                    return 'Judul minimal 3 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ── Field Deskripsi ─────────────────────────────────────────
              TextFormField(
                controller: _descController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                  hintText: 'Masukkan deskripsi tugas',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),

              // ── Soal 5: Dropdown Kategori ───────────────────────────────
              DropdownButtonFormField<int?>(
                value: _selectedCategoryId,
                decoration: const InputDecoration(
                  labelText: 'Kategori (opsional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.label_outline),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Tanpa Kategori'),
                  ),
                  ..._categories.map((cat) => DropdownMenuItem<int?>(
                        value: cat.id,
                        child: Text(cat.name),
                      )),
                ],
                onChanged: (value) {
                  setState(() => _selectedCategoryId = value);
                },
              ),
              const SizedBox(height: 16),

              // ── Soal 3: Deadline Picker ─────────────────────────────────
              InkWell(
                onTap: _pickDeadline,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Batas Waktu / Deadline (opsional)',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.calendar_today),
                    suffixIcon: _selectedDeadline != null
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: 'Hapus deadline',
                            onPressed: () {
                              setState(() => _selectedDeadline = null);
                            },
                          )
                        : null,
                  ),
                  child: Text(
                    _selectedDeadline != null
                        ? _formatDeadlineDisplay(_selectedDeadline!)
                        : 'Ketuk untuk memilih tanggal',
                    style: TextStyle(
                      color: _selectedDeadline != null
                          ? null
                          : Theme.of(context).hintColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ── Tombol Simpan ───────────────────────────────────────────
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveTodo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(_isEditMode ? Icons.save : Icons.add_task),
                  label: Text(
                    _isSaving
                        ? 'Menyimpan...'
                        : (_isEditMode ? 'Simpan Perubahan' : 'Tambah Tugas'),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
