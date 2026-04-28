// lib/screens/statistics_screen.dart
//
// Halaman Statistik Tugas — Demonstrasi jawaban Soal 1 (rawQuery).
//
// Menampilkan:
//   - Jumlah total, belum selesai, dan sudah selesai (dari rawQuery GROUP BY)
//   - Perbandingan visual query() vs rawQuery() dengan contoh kode
//   - Progress bar penyelesaian tugas

import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  Map<String, int> _stats = {'total': 0, 'belumSelesai': 0, 'sudahSelesai': 0};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    // Soal 1: getStatistikTugas() menggunakan rawQuery() dengan GROUP BY + COUNT
    final stats = await _dbHelper.getStatistikTugas();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _stats['total'] ?? 0;
    final selesai = _stats['sudahSelesai'] ?? 0;
    final belum = _stats['belumSelesai'] ?? 0;
    final progress = total > 0 ? selesai / total : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik Tugas'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Kartu statistik utama ─────────────────────────────
                  const Text(
                    'Ringkasan Tugas',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StatCard(
                        label: 'Total',
                        value: total,
                        color: Colors.blue,
                        icon: Icons.list_alt,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Selesai',
                        value: selesai,
                        color: Colors.green,
                        icon: Icons.check_circle,
                      ),
                      const SizedBox(width: 12),
                      _StatCard(
                        label: 'Pending',
                        value: belum,
                        color: Colors.orange,
                        icon: Icons.pending_actions,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Progress bar ──────────────────────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Progress Penyelesaian',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600)),
                              Text(
                                '${(progress * 100).toStringAsFixed(0)}%',
                                style: TextStyle(
                                  color: progress >= 1.0
                                      ? Colors.green
                                      : Colors.blue,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 14,
                              backgroundColor: Colors.grey.shade200,
                              color: progress >= 1.0
                                  ? Colors.green
                                  : Colors.blue,
                            ),
                          ),
                          if (total == 0)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Belum ada tugas. Tambahkan tugas baru!',
                                style: TextStyle(
                                    color: Colors.grey, fontSize: 13),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Penjelasan Soal 1: query() vs rawQuery() ──────────
                  const Text(
                    'Soal 1 — Demonstrasi query() vs rawQuery()',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  Card(
                    color: Colors.blue.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle,
                                  color: Colors.blue.shade700, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'query() — Digunakan di getTodoById()',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Cocok untuk SELECT sederhana satu tabel dengan kondisi WHERE. '
                            'Aman dari SQL injection secara bawaan melalui parameter whereArgs.',
                            style: TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: const Text(
                              'db.query(\n'
                              '  \'todos\',\n'
                              '  where: \'id = ?\',\n'
                              '  whereArgs: [id],\n'
                              '  limit: 1,\n'
                              ');',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Card(
                    color: Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.code,
                                  color: Colors.green.shade700, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'rawQuery() — Digunakan di getStatistikTugas()',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Diperlukan untuk GROUP BY, COUNT, JOIN, atau ekspresi SQL '
                            'kompleks yang tidak bisa diwakili oleh query().',
                            style: TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: const Text(
                              'db.rawQuery(\n'
                              '  \'SELECT isDone,\'\n'
                              '  \'COUNT(*) AS jumlah \'\n'
                              '  \'FROM todos \'\n'
                              '  \'GROUP BY isDone\',\n'
                              ');',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Hasil dari rawQuery() di atas menghasilkan statistik ini:\n'
                            '  • Belum selesai: $belum tugas\n'
                            '  • Sudah selesai: $selesai tugas\n'
                            '  • Total: $total tugas',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Widget kartu statistik kecil.
class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
