import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_profile.dart';
import '../services/user_directory.dart';

/// Immutable snapshot of the authenticated Firebase user we care about.
@immutable
class AppUser {
  const AppUser({required this.uid, this.displayName, this.photoUrl});

  final String uid;
  final String? displayName;
  final String? photoUrl;

  factory AppUser.fromFirebaseUser(User user) {
    return AppUser(
      uid: user.uid,
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}

/// Holds the authentication state and exposes Google sign-in/out helpers.
class AuthStore extends ChangeNotifier {
  AuthStore() {
    _user = _auth.currentUser != null
        ? AppUser.fromFirebaseUser(_auth.currentUser!)
        : null;
    _authSubscription = _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;

  late final StreamSubscription<User?> _authSubscription;

  AppUser? _user;
  UserProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;

  AppUser? get user => _user;
  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _onAuthStateChanged(User? firebaseUser) {
    _user = firebaseUser != null
        ? AppUser.fromFirebaseUser(firebaseUser)
        : null;
    notifyListeners();
    _syncUserProfile();
  }

  Future<void> signInWithGoogle() async {
    if (_isLoading) return;
    _setError(null);
    _setLoading(true);
    try {
      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        await _auth.signInWithPopup(googleProvider);
      } else if (_supportsNativeGoogleSignIn) {
        final GoogleSignInAccount account = await GoogleSignIn.instance
            .authenticate();
        final String? idToken = account.authentication.idToken;
        if (idToken == null) {
          throw FirebaseAuthException(
            code: 'missing-token',
            message: 'Google 인증 토큰이 비어 있습니다.',
          );
        }
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        await _auth.signInWithCredential(credential);
      } else {
        _setError('이 플랫폼에서는 Google 로그인을 지원하지 않습니다.');
        return;
      }
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        _setError('로그인이 취소되었습니다.');
      } else {
        _setError(error.description ?? 'Google 로그인에 실패했습니다.');
      }
    } on FirebaseAuthException catch (error) {
      _setError(error.message ?? '인증에 실패했습니다.');
    } catch (_) {
      _setError('알 수 없는 오류가 발생했습니다. 잠시 후 다시 시도해주세요.');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    if (_isLoading) return;
    _setError(null);
    _setLoading(true);
    try {
      await _auth.signOut();
      if (_supportsNativeGoogleSignIn) {
        await GoogleSignIn.instance.signOut();
      }
    } on FirebaseAuthException catch (error) {
      _setError(error.message ?? '로그아웃에 실패했습니다.');
    } catch (_) {
      _setError('알 수 없는 오류가 발생했습니다. 잠시 후 다시 시도해주세요.');
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    if (_isLoading == value) return;
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? value) {
    if (_errorMessage == value) return;
    _errorMessage = value;
    notifyListeners();
  }

  Future<void> _syncUserProfile() async {
    final AppUser? currentUser = _user;
    if (currentUser == null) {
      if (_profile != null) {
        _profile = null;
        notifyListeners();
      }
      return;
    }
    try {
      final profile = await UserDirectory.ensureFor(currentUser);
      if (_profile == null ||
          _profile!.handle != profile.handle ||
          _profile!.displayName != profile.displayName ||
          _profile!.photoUrl != profile.photoUrl) {
        _profile = profile;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('Failed to sync user profile: $error');
    }
  }

  void updateProfile(UserProfile profile) {
    _profile = profile;
    notifyListeners();
  }

  bool get _supportsNativeGoogleSignIn {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}
