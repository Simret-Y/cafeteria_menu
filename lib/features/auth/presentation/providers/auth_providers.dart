import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/repositories/firebase_auth_repository.dart';
import '../../data/repositories/firestore_user_profile_repository.dart';
import '../../domain/auth_repository.dart';
import '../../domain/user_profile_repository.dart';

enum UserRole { customer, staff, manager }

/// Immutable Firebase authentication state and Firestore-backed role.
class AuthState {
  const AuthState({this.role, this.userId});

  final UserRole? role;
  final String? userId;

  bool get isLoggedIn => role != null;

  AuthState copyWith({UserRole? role, String? userId}) =>
      AuthState(role: role ?? this.role, userId: userId ?? this.userId);
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

final authRepositoryProvider = Provider<AuthRepository>(
  (_) => FirebaseAuthRepository(),
);

final userProfileRepositoryProvider = Provider<UserProfileRepository>(
  (_) => FirestoreUserProfileRepository(),
);

final firebaseAuthStateProvider = StreamProvider<AuthenticatedIdentity?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<UserRole> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final identity = await ref
          .read(authRepositoryProvider)
          .signIn(email, password);
      final roleName = await ref
          .read(userProfileRepositoryProvider)
          .getRole(identity.uid);
      final role = _roleFromProfile(roleName);
      if (role == null) {
        throw const AuthFailure(
          'Your account does not have a valid assigned role.',
        );
      }

      state = AuthState(role: role, userId: identity.uid);
      return role;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_authErrorMessage(error.code));
    } on FirebaseException {
      throw const AuthFailure('Could not load your account profile.');
    }
  }

  Future<UserRole> registerCustomer({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final identity = await ref
          .read(authRepositoryProvider)
          .register(email, password, displayName: name);
      await ref
          .read(userProfileRepositoryProvider)
          .createCustomerProfile(
            uid: identity.uid,
            name: name.trim(),
            email: identity.email,
          );
      state = AuthState(role: UserRole.customer, userId: identity.uid);
      return UserRole.customer;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_authErrorMessage(error.code));
    } on FirebaseException {
      throw const AuthFailure(
        'Your account was created, but its profile could not be saved.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
      state = const AuthState();
    } on FirebaseAuthException {
      throw const AuthFailure('Could not sign out. Please try again.');
    }
  }

  static UserRole? _roleFromProfile(String? role) {
    return switch (role) {
      'customer' => UserRole.customer,
      'staff' => UserRole.staff,
      'manager' => UserRole.manager,
      _ => null,
    };
  }

  static String _authErrorMessage(String code) {
    return switch (code) {
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'The email or password is incorrect.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Choose a stronger password.',
      'invalid-email' => 'Enter a valid email address.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
