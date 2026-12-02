import 'package:flutter/foundation.dart';

import '../models/todo.dart';
import '../repositories/repository_exception.dart';
import '../repositories/todo_repository.dart';
import 'safe_notifier.dart';

class TodoViewModel extends ChangeNotifier with SafeNotifier {
  final TodoRepository repository;
  TodoViewModel(this.repository);

  List<Todo> _todos = [];
  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;
  String _searchQuery = '';

  List<Todo> get todos => List.unmodifiable(_todos);
  String get searchQuery => _searchQuery;

  // Daftar tugas belum selesai (sesuai kata kunci pencarian)
  List<Todo> get activeTodos =>
      List.unmodifiable(_todos.where((t) => !t.isDone && _cocokPencarian(t)));

  // Daftar tugas sudah selesai (sesuai kata kunci pencarian)
  List<Todo> get completedTodos =>
      List.unmodifiable(_todos.where((t) => t.isDone && _cocokPencarian(t)));

  int get jumlahSelesai => _todos.where((t) => t.isDone).length;

  bool _cocokPencarian(Todo todo) {
    if (_searchQuery.isEmpty) return true;
    final q = _searchQuery.toLowerCase();
    return todo.title.toLowerCase().contains(q) ||
        todo.course.toLowerCase().contains(q);
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim();
    notifyListeners();
  }

  String _pesan(Object e) =>
      e is RepositoryException ? e.message : 'Terjadi kesalahan $e';

  void _ganti(Todo todo) {
    final index = _todos.indexWhere((t) => t.id == todo.id);
    if (index != -1) {
      _todos[index] = todo;
      notifyListeners();
    }
  }

  // ===================== READ =====================
  Future<void> loadData() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      _todos = await repository.getAll();
    } catch (e) {
      errorMessage = _pesan(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ===================== CREATE =====================
  Future<String?> tambah(String title, String course) async {
    isSubmitting = true;
    notifyListeners();

    try {
      final baru = await repository.add(title: title, course: course);
      _todos.insert(0, baru);
      return null;
    } catch (e) {
      return _pesan(e);
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  // ===================== UPDATE STATUS =====================
  Future<String?> toggleStatus(Todo todo) async {
    try {
      final updated = todo.copyWith(isDone: !todo.isDone);
      await repository.update(updated);
      _ganti(updated);
      return null;
    } catch (e) {
      return _pesan(e);
    }
  }

  // ===================== UPDATE DATA =====================
  Future<String?> ubah(Todo todo, String title, String course) async {
    try {
      final updated = todo.copyWith(title: title.trim(), course: course.trim());
      await repository.update(updated);
      _ganti(updated);
      return null;
    } catch (e) {
      return _pesan(e);
    }
  }

  // ===================== DELETE =====================
  Future<String?> hapus(int id) async {
    try {
      await repository.delete(id);
      _todos.removeWhere((t) => t.id == id);
      notifyListeners();
      return null;
    } catch (e) {
      return _pesan(e);
    }
  }
}
