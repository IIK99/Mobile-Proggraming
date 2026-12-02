import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/todo.dart';
import '../viewmodels/todo_viewmodel.dart';

class TodoPage extends StatelessWidget {
  const TodoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _TodoView();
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
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<TodoViewModel>().searchQuery;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    _searchController.dispose();
    super.dispose();
  }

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

  Future<void> _selesaikan(Todo todo) async {
    final error = await context.read<TodoViewModel>().toggleStatus(todo);
    if (!mounted) return;
    if (error == null) {
      _showSnackBar('Tugas dipindahkan ke tab Selesai');
    } else {
      _showSnackBar(error, isError: true);
    }
  }

  Future<void> _ubah(Todo todo, String title, String course) async {
    final error = await context.read<TodoViewModel>().ubah(todo, title, course);
    _showSnackBar(error ?? 'Tugas berhasil diperbarui', isError: error != null);
  }

  Future<void> _hapus(int id) async {
    final error = await context.read<TodoViewModel>().hapus(id);
    _showSnackBar(error ?? 'Tugas berhasil dihapus', isError: error != null);
  }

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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TodoViewModel>();

    // Sinkronkan controller search jika diubah dari tab sebelah
    if (_searchController.text != vm.searchQuery) {
      _searchController.value = TextEditingValue(
        text: vm.searchQuery,
        selection: TextSelection.collapsed(offset: vm.searchQuery.length),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          children: [
            // Form tambah tugas
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'To-Do Mahasiswa',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Muat ulang',
                          onPressed: vm.isLoading ? null : vm.loadData,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Tugas',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 3) {
                          return 'Nama tugas minimal 3 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _courseController,
                      decoration: const InputDecoration(
                        labelText: 'Mata Kuliah',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Mata kuliah wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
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

            // Kolom Pencarian
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _searchController,
                onChanged: vm.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Cari tugas atau mata kuliah...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: const OutlineInputBorder(),
                  suffixIcon: vm.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            vm.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Belum selesai: ${vm.activeTodos.length}'),
                  Text(
                    'Total selesai: ${vm.jumlahSelesai} dari ${vm.todos.length}',
                    style: const TextStyle(color: Colors.blueGrey),
                  ),
                ],
              ),
            ),
            const Divider(height: 12),

            // Daftar tugas aktif
            Expanded(child: _buildList(vm)),
          ],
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

    final list = vm.activeTodos;
    if (list.isEmpty) {
      return Center(
        child: Text(
          vm.searchQuery.isNotEmpty
              ? 'Tugas tidak ditemukan'
              : 'Belum ada tugas aktif',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: vm.loadData,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final todo = list[index];
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: ListTile(
              title: Text(
                todo.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(todo.course),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _selesaikan(todo),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Selesai'),
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _showEditDialog(todo),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _hapus(todo.id),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
