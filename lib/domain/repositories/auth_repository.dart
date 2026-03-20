import '../entities/app_user.dart';

abstract class AuthRepository {
  /// Stream of the current authenticated user inside the app.
  Stream<AppUser?> get currentUserState;

  /// Sign in with Email and Password
  Future<AppUser> signInWithEmailPassword(String email, String password);

  /// Sign up with Email and Password
  Future<AppUser> signUpWithEmailPassword(String email, String password, String name);

  /// Sign in with Google
  Future<AppUser> signInWithGoogle();

  /// Sign out
  Future<void> signOut();
}
