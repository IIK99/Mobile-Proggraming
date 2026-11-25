import '../models/todo.dart';

abstract class TodoRepository {
  Future<List<Todo>> getAll();
  Future<Todo> add({required String title, required String course});
  Future<void> update(Todo todo);
  Future<void> delete(int id);
}
