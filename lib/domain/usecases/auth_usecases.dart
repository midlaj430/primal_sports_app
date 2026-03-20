import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthUseCases {
  final AuthRepository _repository;

  AuthUseCases(this._repository);

  Stream<AppUser?> get authStateChanges => _repository.currentUserState;

  Future<AppUser> signInWithEmailPassword(String email, String password) {
    return _repository.signInWithEmailPassword(email, password);
  }

  Future<AppUser> signUpWithEmailPassword(String email, String password, String name) {
    return _repository.signUpWithEmailPassword(email, password, name);
  }

  Future<AppUser> signInWithGoogle() {
    return _repository.signInWithGoogle();
  }

  Future<void> signOut() {
    return _repository.signOut();
  }
}
