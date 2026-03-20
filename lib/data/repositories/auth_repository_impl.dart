import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';
// Note: Google Sign In requires 'google_sign_in' package, we will add basic stub for now if not fully supported without Dev Mode on Windows.
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  final FirebaseMessaging _firebaseMessaging;

  AuthRepositoryImpl({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
    FirebaseMessaging? firebaseMessaging,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(scopes: ['email']),
        _firebaseMessaging = firebaseMessaging ?? FirebaseMessaging.instance;

  @override
  Stream<AppUser?> get currentUserState {
    return _firebaseAuth.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      try {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          return UserModel.fromFirestore(doc);
        } else {
          // If the user exists in Auth but not Firestore (e.g., just signed up),
          // return a basic user model or handle creation elsewhere.
          return UserModel(
            uid: user.uid,
            name: user.displayName ?? '',
            phone: user.phoneNumber,
            photoUrl: user.photoURL,
            status: 'online',
            fcmTokens: [],
            roles: const AppRoles(),
            sportProfiles: const SportProfiles(),
            createdAt: DateTime.now(),
          );
        }
      } catch (e) {
        return null; // Return null on error, could be handled better
      }
    });
  }

  @override
  Future<AppUser> signInWithEmailPassword(String email, String password) async {
    final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _getUserFromFirestoreOrCreateEmpty(userCredential.user!);
  }

  @override
  Future<AppUser> signUpWithEmailPassword(String email, String password, String name) async {
    final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    // Update display name
    await userCredential.user!.updateDisplayName(name);

    final newUser = UserModel(
      uid: userCredential.user!.uid,
      email: email,
      name: name,
      status: 'online',
      fcmTokens: [],
      roles: const AppRoles(),
      sportProfiles: const SportProfiles(),
      createdAt: DateTime.now(),
    );

    // Save to Firestore
    await _saveUserToFirestore(newUser);

    return newUser;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception("Google Sign In aborted");
      }

      final googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      
      // Check if this is a new user
      final doc = await _firestore.collection('users').doc(userCredential.user!.uid).get();
      if (!doc.exists) {
        final newUser = UserModel(
          uid: userCredential.user!.uid,
          email: userCredential.user!.email,
          name: userCredential.user!.displayName ?? 'Unknown',
          photoUrl: userCredential.user!.photoURL,
          phone: userCredential.user!.phoneNumber,
          status: 'online',
          fcmTokens: [],
          roles: const AppRoles(),
          sportProfiles: const SportProfiles(),
          createdAt: DateTime.now(),
        );
        await _saveUserToFirestore(newUser);
        return newUser;
      } else {
        return UserModel.fromFirestore(doc);
      }
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _firebaseAuth.signOut();
  }

  Future<void> _saveUserToFirestore(UserModel user) async {
    await _firestore.collection('users').doc(user.uid).set(user.toFirestore());
  }
  
  Future<AppUser> _getUserFromFirestoreOrCreateEmpty(User firebaseUser) async {
      final doc = await _firestore.collection('users').doc(firebaseUser.uid).get();
      if (doc.exists) {
        final existingUser = UserModel.fromFirestore(doc);
        await _updateFcmToken(existingUser);
        return existingUser;
      } else {
        final newUser = UserModel(
          uid: firebaseUser.uid,
          email: firebaseUser.email,
          name: firebaseUser.displayName ?? '',
          phone: firebaseUser.phoneNumber,
          photoUrl: firebaseUser.photoURL,
          status: 'online',
          fcmTokens: [],
          roles: const AppRoles(),
          sportProfiles: const SportProfiles(),
          createdAt: DateTime.now(),
        );
        await _saveUserToFirestore(newUser);
        await _updateFcmToken(newUser);
        return newUser;
      }
  }

  Future<void> _updateFcmToken(UserModel user) async {
     try {
        final token = await _firebaseMessaging.getToken();
        if (token != null && !user.fcmTokens.contains(token)) {
           final tokens = List<String>.from(user.fcmTokens)..add(token);
           await _firestore.collection('users').doc(user.uid).update({
              'fcm_tokens': tokens,
           });
        }
     } catch (e) {
        print("Error getting FCM token: $e");
     }
  }
}
