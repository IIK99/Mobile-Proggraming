import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/todo.dart';
import 'repository_exception.dart';
import 'todo_repository.dart';

class TodoRepositoryImpl implements TodoRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Map<String, String> get _headers {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) {
      throw const RepositoryException(
        'Sesi login tidak ditemukan. Silakan login ulang.',
      );
    }
    return SupabaseConfig.getHeader(token);
  }

  // Membungkus request agar error koneksi menjadi pesan yang jelas
  Future<http.Response> _kirim(Future<http.Response> Function() request) async {
    try {
      return await request();
    } on SocketException {
      throw const RepositoryException('Tidak ada koneksi internet.');
    }
  }

  bool _sukses(int code) => code == 200 || code == 204;

  // ===================== READ (GET) =====================
  @override
  Future<List<Todo>> getAll() async {
    final response = await _kirim(
      () => http.get(
        Uri.parse(
          '${SupabaseConfig.todoEndpoint}?select=*&order=created_at.desc',
        ),
        headers: _headers,
      ),
    );

    if (response.statusCode != 200) {
      throw RepositoryException(
        'Gagal memuat data (Kode ${response.statusCode})',
      );
    }

    final List<dynamic> data = jsonDecode(response.body);
    return data
        .map((item) => Todo.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  // ===================== CREATE (POST) =====================
  @override
  Future<Todo> add({required String title, required String course}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const RepositoryException(
        'Sesi login tidak ditemukan. Silakan login ulang.',
      );
    }

    final response = await _kirim(
      () => http.post(
        Uri.parse(SupabaseConfig.todoEndpoint),
        headers: _headers,
        body: jsonEncode({
          'title': title.trim(),
          'course': course.trim(),
          'is_done': false,
          'user_id': user.id, // Harus sama dengan auth.uid() agar lolos RLS
        }),
      ),
    );

    if (response.statusCode != 201) {
      throw RepositoryException(
        'Gagal menambah tugas (Kode ${response.statusCode})',
      );
    }

    final List<dynamic> created = jsonDecode(response.body);
    return Todo.fromJson(Map<String, dynamic>.from(created.first as Map));
  }

  // ===================== UPDATE (PATCH) =====================
  @override
  Future<void> update(Todo todo) async {
    final response = await _kirim(
      () => http.patch(
        Uri.parse('${SupabaseConfig.todoEndpoint}?id=eq.${todo.id}'),
        headers: _headers,
        body: jsonEncode({
          'title': todo.title,
          'course': todo.course,
          'is_done': todo.isDone,
        }),
      ),
    );

    if (!_sukses(response.statusCode)) {
      throw RepositoryException(
        'Gagal menyimpan perubahan (Kode ${response.statusCode})',
      );
    }
  }

  // ===================== DELETE =====================
  @override
  Future<void> delete(int id) async {
    final response = await _kirim(
      () => http.delete(
        Uri.parse('${SupabaseConfig.todoEndpoint}?id=eq.$id'),
        headers: _headers,
      ),
    );

    if (!_sukses(response.statusCode)) {
      throw RepositoryException(
        'Gagal menghapus tugas (Kode ${response.statusCode})',
      );
    }
  }
}
