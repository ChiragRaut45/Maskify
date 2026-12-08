import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:maskify/models/user_model.dart';
import 'package:maskify/core/utils/character_generator.dart';
import 'package:maskify/core/services/firestore_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  late final FirebaseAuth _firebaseAuth;
  late final FirestoreService _firestoreService;

  AuthService._internal() {
    _firebaseAuth = FirebaseAuth.instance;
    _firestoreService = FirestoreService();
  }

  factory AuthService() {
    return _instance;
  }

  /// Get singleton instance
  static AuthService get instance => _instance;

  /// Sign in with Google and create/update user
  Future<User?> signInWithGoogle() async {
    try {
      // Initialize Google Sign In
      final GoogleSignIn googleSignIn = GoogleSignIn();
      
      // Check if already signed in and sign out first
      await googleSignIn.signOut();
      
      // Trigger Google Sign In (native flow on mobile, popup on web)
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        throw Exception('Google Sign In was cancelled');
      }

      // Get authentication credentials
      final GoogleSignInAuthentication googleAuth = 
          await googleUser.authentication;

      // Create Firebase credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with credential
      final UserCredential userCredential = 
          await _firebaseAuth.signInWithCredential(credential);

      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'account-exists-with-different-credential') {
        throw Exception('This email is already registered with a different method');
      } else if (e.code == 'invalid-credential') {
        throw Exception('Invalid credentials. Please try again.');
      } else {
        throw Exception('Google Sign In failed: ${e.message}');
      }
    } catch (e) {
      throw Exception('Google Sign In error: $e');
    }
  }

  /// Sign in with Email and Password (for future use)
  Future<User?> signInWithEmail(String email, String password) async {
    try {
      final UserCredential userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Login failed: unable to load user');
      }

      await user.reload();
      final refreshedUser = _firebaseAuth.currentUser;
      if (refreshedUser == null) {
        throw Exception('Login failed: unable to refresh user');
      }

      if (!refreshedUser.emailVerified) {
        await _firebaseAuth.signOut();
        throw Exception('Please verify your email before signing in.');
      }

      return refreshedUser;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('No user found with this email');
      } else if (e.code == 'wrong-password') {
        throw Exception('Wrong password');
      } else {
        throw Exception('Login failed: ${e.message}');
      }
    } catch (e) {
      throw Exception('Login error: $e');
    }
  }

  /// Create new account with Email and Password (for future use)
  Future<User?> signUpWithEmail(String email, String password) async {
    try {
      final UserCredential userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Signup failed: unable to create user');
      }

      await user.sendEmailVerification();
      await _firebaseAuth.signOut();
      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        throw Exception('Password too weak. Use at least 6 characters.');
      } else if (e.code == 'email-already-in-use') {
        throw Exception('Email already registered');
      } else {
        throw Exception('Signup failed: ${e.message}');
      }
    } catch (e) {
      throw Exception('Signup error: $e');
    }
  }

  /// Resend verification email for an existing email/password account.
  Future<void> resendVerificationEmail(String email, String password) async {
    try {
      final UserCredential userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Unable to load the account for verification');
      }

      await user.reload();
      final refreshedUser = _firebaseAuth.currentUser;
      if (refreshedUser == null) {
        throw Exception('Unable to refresh account state');
      }

      if (refreshedUser.emailVerified) {
        await _firebaseAuth.signOut();
        throw Exception('This email is already verified. You can sign in normally.');
      }

      await refreshedUser.sendEmailVerification();
      await _firebaseAuth.signOut();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('No account found for this email');
      } else if (e.code == 'wrong-password') {
        throw Exception('Wrong password');
      } else {
        throw Exception('Verification resend failed: ${e.message}');
      }
    } catch (e) {
      throw Exception('Verification resend error: $e');
    }
  }

  /// Sign in anonymously and create a character
  Future<UserModel> createAnonymousCharacter({
    String? username,
    String? avatar,
  }) async {
    try {
      // Sign in anonymously
      final userCredential = await _firebaseAuth.signInAnonymously();
      final userId = userCredential.user!.uid;

      // Generate or use provided username
      final characterUsername = username ?? CharacterGenerator.generateUsername();

      // Create UserModel
      final userModel = UserModel(
        userId: userId,
        username: characterUsername,
        avatar: avatar ?? 'ghost',
        level: 1,
        tags: [],
        createdAt: DateTime.now(),
      );

      // Save to Firestore
      await _firestoreService.createUser(userModel);

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw Exception('Auth error: ${e.message}');
    } catch (e) {
      throw Exception('Error creating character: $e');
    }
  }

  /// Get current user if logged in
  Future<UserModel?> getCurrentUser() async {
    try {
      final firebaseUser = _firebaseAuth.currentUser;
      if (firebaseUser != null) {
        return await _firestoreService.getUser(firebaseUser.uid);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting current user: $e');
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      throw Exception('Error signing out: $e');
    }
  }

  /// Check if user is authenticated
  bool get isAuthenticated => _firebaseAuth.currentUser != null;

  /// Get current user ID
  String? get currentUserId => _firebaseAuth.currentUser?.uid;

  /// Stream of auth state changes
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();
}