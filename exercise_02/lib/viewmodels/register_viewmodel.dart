import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';
import '../repositories/repository_exception.dart';
import 'safe_notifier.dart';

class RegisterViewModel extends ChangeNotifier with SafeNotifier {
  final AuthRepository repository;
  RegisterViewModel(this.repository);

  bool isLoading = false;
  String? errorMessage;

  // Mengembalikan hasil pendaftaran, atau null jika gagal
  // (pesan errornya ada di errorMessage).
  Future<RegisterResult?> register({
    required String namaLengkap,
    required String username,
    required String email,
    required String password,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      return await repository.signUp(
        namaLengkap: namaLengkap,
        username: username,
        email: email,
        password: password,
      );
    } on RepositoryException catch (e) {
      errorMessage = e.message;
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
