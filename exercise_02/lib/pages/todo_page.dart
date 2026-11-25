import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/todo.dart';
import '../repositories/todo_repository_impl.dart';
import '../viewmodels/todo_viewmodel.dart';

// Pembungkus memasang Provider untuk halaman ini
class TodoPage extends StatelessWidget {
  const TodoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TodoViewModel(TodoRepositoryImpl())..loadData(),
      child: const _TodoView(),
    );
  }
}

class _TodoView extends StatefulWidget {
  const _TodoView();

  @override
  State<_TodoView> createState() => _TodoViewState();
}

class _TodoViewState extends State<_TodoView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _courseController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  // ===================== Aksi (meneruskan ke ViewModel)
  Future<void> _tambah() async {
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<TodoViewModel>();
    final error = await vm.tambah(
      _titleController.text,
      _courseController.text,
    );

    if (!mounted) return;

    if (error == null) {
      _titleController.clear();
      _courseController.clear();
      _formKey.currentState?.reset();
      _showSnackBar('Tugas berhasil ditambahkan');
    } else {
      _showSnackBar(error, isError: true);
    }
  }

  Future<void> _toggle(Todo todo) async {
    final error = await context.read<TodoViewModel>().toggleStatus(todo);
    if (error != null) _showSnackBar(error, isError: true);
  }

  Future<void> _ubah(Todo todo, String title, String course) async {
    final error = await context.read<TodoViewModel>().ubah(todo, title, course);
    _showSnackBar(error ?? 'Tugas berhasil diperbarui', isError: error != null);
  }

  Future<void> _hapus(int id) async {
    final error = await context.read<TodoViewModel>().hapus(id);
    _showSnackBar(error ?? 'Tugas berhasil dihapus', isError: error != null);
  }

  // ===================== Dialog Edit
  Future<void> _showEditDialog(Todo todo) async {
    final titleCtrl = TextEditingController(text: todo.title);
    final courseCtrl = TextEditingController(text: todo.course);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Tugas'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Judul Tugas',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: courseCtrl,
                decoration: const InputDecoration(
                  labelText: 'Mata Kuliah',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().length < 3 ||
                    courseCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(dialogContext);
                _ubah(todo, titleCtrl.text, courseCtrl.text);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  // ===================== UI
  @override
  Widget build(BuildContext context) {
    // watch: layar digambar ulang setiap ViewModel memanggil notifyListeners()
    final vm = context.watch<TodoViewModel>();

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: vm.isLoading ? null : vm.loadData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              // Form tambah tugas
              Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const Text(
                        'To-Do Mahasiswa',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Tugas',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().length < 3) {
                            return 'Nama tugas minimal 3 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _courseController,
                        decoration: const InputDecoration(
                          labelText: 'Mata Kuliah',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Mata kuliah wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: vm.isSubmitting ? null : _tambah,
                          icon: const Icon(Icons.add),
                          label: Text(
                            vm.isSubmitting ? 'Menyimpan...' : 'Tambah Tugas',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Ringkasan (dihitung oleh ViewModel)
              Text('Selesai ${vm.jumlahSelesai} dari ${vm.todos.length} tugas'),
              const Divider(height: 24),
              // Daftar tugas
              Expanded(child: _buildList(vm)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(TodoViewModel vm) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(vm.errorMessage!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: vm.loadData,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (vm.todos.isEmpty) {
      return const Center(child: Text('Belum ada tugas'));
    }

    return RefreshIndicator(
      onRefresh: vm.loadData,
      child: ListView.builder(
        itemCount: vm.todos.length,
        itemBuilder: (context, index) {
          final todo = vm.todos[index];
          return ListTile(
            leading: Checkbox(
              value: todo.isDone,
              onChanged: (_) => _toggle(todo),
            ),
            title: Text(
              todo.title,
              style: TextStyle(
                decoration: todo.isDone ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Text(todo.course),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit),
                  onPressed: () => _showEditDialog(todo),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _hapus(todo.id),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
