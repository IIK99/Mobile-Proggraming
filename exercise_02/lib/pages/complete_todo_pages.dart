import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/todo.dart';
import '../viewmodels/todo_viewmodel.dart';

class CompletedTodoPage extends StatefulWidget {
  const CompletedTodoPage({super.key});

  @override
  State<CompletedTodoPage> createState() => _CompletedTodoPageState();
}

class _CompletedTodoPageState extends State<CompletedTodoPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<TodoViewModel>().searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _batalkanSelesai(Todo todo) async {
    final error = await context.read<TodoViewModel>().toggleStatus(todo);
    if (!mounted) return;
    _showSnackBar(
      error ?? 'Tugas dikembalikan ke daftar aktif',
      isError: error != null,
    );
  }

  Future<void> _hapus(int id) async {
    final error = await context.read<TodoViewModel>().hapus(id);
    if (!mounted) return;
    _showSnackBar(error ?? 'Tugas berhasil dihapus', isError: error != null);
  }

  void _showSnackBar(String message, {bool isError = false}) {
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tugas Selesai',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang',
                    onPressed: vm.isLoading ? null : vm.loadData,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),

            // Kolom Pencarian
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _searchController,
                onChanged: vm.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Cari tugas selesai atau mata kuliah...',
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
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Total selesai: ${vm.completedTodos.length} tugas'),
              ),
            ),
            const Divider(height: 12),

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

    final list = vm.completedTodos;
    if (list.isEmpty) {
      return Center(
        child: Text(
          vm.searchQuery.isNotEmpty
              ? 'Tugas selesai tidak ditemukan'
              : 'Belum ada tugas yang selesai',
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
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: Text(
                todo.title,
                style: const TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: Colors.black54,
                ),
              ),
              subtitle: Text(todo.course),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _batalkanSelesai(todo),
                    icon: const Icon(Icons.undo, size: 18),
                    label: const Text('Batal'),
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
