import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'repository_exception.dart';

class AuthRepositoryImpl implements AuthRepository {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      throw RepositoryException(e.message);
    } catch (_) {
      throw const RepositoryException(
        'Gagal terhubung ke server. Periksa koneksi internet.',
      );
    }
  }

  @override
  Future<RegisterResult> signUp({
    required String namaLengkap,
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': namaLengkap.trim(), 'username': username.trim()},
      );

      if (response.user == null) {
        throw const RepositoryException('Registrasi gagal.');
      }

      if (response.session != null) {
        await _client.auth.signOut();
        return RegisterResult.berhasil;
      }

      // Akun dibuat tetapi belum memiliki sesi login.
      return RegisterResult.menungguAktivasi;
    } on RepositoryException {
      rethrow;
    } on AuthException catch (e) {
      throw RepositoryException(e.message);
    } catch (_) {
      throw const RepositoryException(
        'Registrasi gagal. Periksa koneksi internet dan konfigurasi Supabase.',
      );
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
