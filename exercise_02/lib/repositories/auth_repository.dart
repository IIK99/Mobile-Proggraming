// Hasil pendaftaran akun
enum RegisterResult { berhasil, menungguAktivasi }

abstract class AuthRepository {
  Future<void> signIn({required String email, required String password});

  Future<RegisterResult> signUp({
    required String namaLengkap,
    required String username,
    required String email,
    required String password,
  });

  Future<void> signOut();
}
