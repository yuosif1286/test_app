import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sales_uikit/helpers/app_logger_helper.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Verification ID and resend token for phone auth
  String? _verificationId;
  int? _resendToken; // Store resend token here
  PhoneAuthCredential? _phoneCredential;

  // Stream of user authentication state
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Phone Authentication Methods
  // ---------------------------------------------------------------------------

  /// Starts phone number verification process
  Future<void> verifyPhoneNumber(String phoneNumber) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-retrieval or instant verification
          _phoneCredential = credential;
          await signInWithPhoneCredential();
        },
        verificationFailed: (FirebaseAuthException e) {
          throw _getPhoneErrorMessage(e);
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken; // Store resend token
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 120),
        forceResendingToken: _resendToken, // Use stored token for resending
      );
    } on FirebaseAuthException catch (e) {
      throw _getPhoneErrorMessage(e);
    } catch (e) {
      AppLoggerHelper.error('this phone verified error is ' + e.toString());
    }
  }

  /// Completes phone authentication with SMS code
  Future<User?> signInWithPhoneCode(String smsCode) async {
    if (_verificationId == null) {
      throw 'Verification ID is missing. Start verification first.';
    }

    try {
      _phoneCredential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );

      return await signInWithPhoneCredential();
    } on FirebaseAuthException catch (e) {
      throw _getPhoneErrorMessage(e);
    }
  }

  /// Signs in with existing phone credential
  Future<User?> signInWithPhoneCredential() async {
    if (_phoneCredential == null) {
      throw 'Phone credential is missing';
    }

    try {
      UserCredential result =
          await _auth.signInWithCredential(_phoneCredential!);
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw _getPhoneErrorMessage(e);
    }
  }

  /// ReSends SMS verification code
  Future<void> resendSmsCode(String phoneNumber) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        forceResendingToken: _resendToken, // Use stored token
        verificationCompleted: (credential) {}, // Can be empty
        verificationFailed: (e) {}, // Can be empty
        codeSent: (verificationId, resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken; // Update resend token
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 120),
      );
    } on FirebaseAuthException catch (e) {
      throw _getPhoneErrorMessage(e);
    }
  }

  // Phone Authentication Error Handling
  // ---------------------------------------------------------------------------

  String _getPhoneErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-phone-number':
        return 'Invalid phone number format';
      case 'too-many-requests':
        return 'Too many requests. Try again later';
      case 'quota-exceeded':
        return 'SMS quota exceeded. Contact support';
      case 'session-expired':
        return 'Verification session expired. Start again';
      case 'invalid-verification-code':
        return 'Invalid verification code';
      case 'missing-verification-id':
        return 'Verification ID missing. Start verification first';
      case 'credential-already-in-use':
        return 'This phone number is already linked to another account';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'provider-already-linked':
        return 'Phone number already linked to this account';
      case 'captcha-check-failed':
        return 'Security check failed. Please try again';
      case 'app-not-authorized':
        return 'App not authorized to use Firebase Authentication';
      default:
        return 'Phone authentication failed: ${e.message}';
    }
  }

  // Existing Methods (Email/Google Auth)
  // ---------------------------------------------------------------------------

  // Email & Password Sign Up
  Future<User?> signUpWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Send verification email
      await result.user?.sendEmailVerification();
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw _getErrorMessage(e);
    }
  }

  // Email & Password Sign In
  Future<User?> signInWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw _getErrorMessage(e);
    }
  }

  // Google Sign-In
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential result = await _auth.signInWithCredential(credential);
      AppLoggerHelper.info(result.user.toString());
      return result.user;
    } catch (e) {
      rethrow;
    }
  }

  // Password Reset
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _getErrorMessage(e);
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
    await _googleSignIn.signOut();
  }

  // Helper to get user-friendly error messages
  String _getErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'user-not-found':
        return 'No account found for this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'This email is already registered';
      case 'weak-password':
        return 'Password is too weak (min 6 characters)';
      case 'operation-not-allowed':
        return 'Email/password authentication is not enabled';
      case 'too-many-requests':
        return 'Too many requests. Try again later';
      default:
        return 'Authentication failed: ${e.message}';
    }
  }
}
