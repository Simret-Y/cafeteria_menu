import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/auth_repository.dart';
import '../../domain/app_user.dart';
import '../../domain/repositories/user_repository.dart';
import '../../data/repositories/firestore_user_repository.dart';
import 'auth_form_providers.dart';

enum UserRole { customer, staff, manager }

class AuthState {
  const AuthState({
    this.uid,
    this.email,
    this.role,
    this.userId,
    this.displayName,
  });

  final String? uid;
  final String? email;
  final UserRole? role;
  final String? userId;
  final String? displayName;

  bool get isLoggedIn => role != null;

  AuthState copyWith({
    String? uid,
    String? email,
    UserRole? role,
    String? userId,
    String? displayName,
  }) => AuthState(
        uid: uid ?? this.uid,
        email: email ?? this.email,
        role: role ?? this.role,
        userId: userId ?? this.userId,
        displayName: displayName ?? this.displayName,
      );
}

class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

final authRepositoryProvider =
    Provider<AuthRepository>((_) => FirebaseAuthRepository());

final firestoreUserRepositoryProvider =
    Provider<UserRepository>((_) => FirestoreUserRepository());

class AuthNotifier extends Notifier<AuthState> {
  FirebaseAuth get _auth {
    try {
      return FirebaseAuth.instance;
    } on FirebaseException {
      rethrow;
    }
  }

  @override
  AuthState build() {
    try {
      final subscription = _auth.authStateChanges().listen(_handleAuthChanged);
      ref.onDispose(subscription.cancel);
    } on FirebaseException {
      return const AuthState();
    } catch (_) {
      return const AuthState();
    }
    return const AuthState();
  }

  Future<bool> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        await _clearAuthentication();
        return false;
      }
      return await _handleAuthChanged(user);
    } on FirebaseAuthException {
      await _clearAuthentication();
      return false;
    } on FirebaseException {
      await _clearAuthentication();
      return false;
    } catch (_) {
      await _clearAuthentication();
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    User? createdUser;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) return false;
      createdUser = user;
      await user.updateDisplayName(name.trim());
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'displayName': name.trim(),
        'email': email.trim(),
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return await _handleAuthChanged(user);
    } on FirebaseAuthException {
      await _handlePartialRegistration(createdUser);
      return false;
    } on FirebaseException {
      await _handlePartialRegistration(createdUser);
      return false;
    } catch (_) {
      await _handlePartialRegistration(createdUser);
      return false;
    }
  }

  Future<void> signOut() async {
    await _clearAuthentication();
  }

  Future<void> signOutFirebase() async {
    await _clearAuthentication();
  }

  Future<UserRole> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await ref
          .read(authRepositoryProvider)
          .signIn(email.trim(), password);
      final user = credential.user;
      if (user == null) throw const AuthFailure('Authentication failed.');

      AppUser? profile;
      try {
        profile =
            await ref.read(firestoreUserRepositoryProvider).getUser(user.uid);
      } catch (_) {
        // A missing/unavailable profile should not block a valid customer login
        // when no role document is present. Staff/manager access remains
        // denied unless an explicit role is returned.
        profile = null;
      }
      final roleName = profile?.role ?? 'customer';
      final role = switch (roleName) {
        'customer' => UserRole.customer,
        'staff' => UserRole.staff,
        'manager' => UserRole.manager,
        _ => null,
      };
      if (role == null) {
        await signOutFirebase();
        throw const AuthFailure(
          'Your account does not have a valid assigned role.',
        );
      }

      final displayName =
          profile?.name.trim().isNotEmpty == true
              ? profile!.name.trim()
              : (user.displayName?.trim().isNotEmpty == true
                  ? user.displayName!.trim()
                  : _displayNameFromEmail(user.email ?? email));
      state = AuthState(
        uid: user.uid,
        userId: user.uid,
        email: user.email,
        displayName: displayName,
        role: role,
      );
      ref.read(customerDisplayNameProvider.notifier).setName(displayName);
      return role;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(
        _authErrorMessage(error.code),
        code: error.code,
      );
    } on FirebaseException {
      throw const AuthFailure(
        'Could not load your account profile.',
        code: 'profile-unavailable',
      );
    } on AuthFailure {
      rethrow;
    }
  }

  Future<UserRole> registerWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    UserCredential credential;
    try {
      credential = await ref
          .read(authRepositoryProvider)
          .register(email.trim(), password, displayName: name.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(
        _authErrorMessage(error.code),
        code: error.code,
      );
    }
    final user = credential.user;
    if (user == null) throw const AuthFailure('Registration failed.');

    try {
      await ref.read(firestoreUserRepositoryProvider).saveUser(
            AppUser(
              id: user.uid,
              name: name.trim(),
              email: (user.email ?? email).trim(),
              role: 'customer',
            ),
          );
    } catch (_) {
      // Firebase Auth succeeded; preserve the customer session even if the
      // profile write is temporarily unavailable.
    }
    state = AuthState(
      uid: user.uid,
      userId: user.uid,
      email: (user.email ?? email).trim(),
      displayName: name.trim(),
      role: UserRole.customer,
    );
    ref.read(customerDisplayNameProvider.notifier).setName(name.trim());
    return UserRole.customer;
  }

  Future<bool> restoreSessionForUser({
    required String uid,
    required String email,
    String? displayName,
  }) async {
    AppUser? profile;
    try {
      profile =
          await ref.read(firestoreUserRepositoryProvider).getUser(uid);
    } catch (_) {
      profile = null;
    }
    final role = switch (profile?.role) {
      'customer' => UserRole.customer,
      'staff' => UserRole.staff,
      'manager' => UserRole.manager,
      null => UserRole.customer,
      _ => null,
    };
    if (role == null) {
      await signOutFirebase();
      return false;
    }
    final resolvedName =
        profile?.name.trim().isNotEmpty == true
            ? profile!.name.trim()
            : (displayName?.trim().isNotEmpty == true
                ? displayName!.trim()
                : _displayNameFromEmail(email));
    state = AuthState(
      uid: uid,
      userId: uid,
      email: email,
      displayName: resolvedName,
      role: role,
    );
    ref.read(customerDisplayNameProvider.notifier).setName(resolvedName);
    return true;
  }

  static String _authErrorMessage(String code) => switch (code) {
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'The email or password is incorrect.',
        'email-already-in-use' =>
          'An account already exists for this email.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-email' => 'Enter a valid email address.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        _ => 'Authentication failed. Please try again.',
      };

  static String _displayNameFromEmail(String email) {
    final localPart = email.trim().split('@').first;
    final words = localPart
        .split(RegExp(r'[._-]+'))
        .where((part) => part.isNotEmpty)
        .map((part) =>
            '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
        .toList();
    return words.isEmpty ? 'Customer' : words.join(' ');
  }

  Future<bool> _handleAuthChanged(User? user) async {
    if (user == null) {
      state = const AuthState();
      return false;
    }
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        await _clearAuthentication();
        return false;
      }

      final roleName = data['role'];
      final displayName = data['displayName'];
      final profileEmail = data['email'];
      if (roleName is! String ||
          displayName is! String ||
          displayName.trim().isEmpty ||
          profileEmail is! String ||
          profileEmail.trim().isEmpty) {
        await _clearAuthentication();
        return false;
      }

      final role = switch (roleName) {
        'customer' => UserRole.customer,
        'staff' => UserRole.staff,
        'manager' => UserRole.manager,
        _ => null,
      };
      if (role == null) {
        await _clearAuthentication();
        return false;
      }

      state = AuthState(uid: user.uid, email: user.email, role: role);
      return true;
    } on FirebaseException {
      await _clearAuthentication();
      return false;
    } catch (_) {
      await _clearAuthentication();
      return false;
    }
  }

  Future<void> _handlePartialRegistration(User? createdUser) async {
    if (createdUser == null) {
      await _clearAuthentication();
      return;
    }
    await _clearAuthentication();
  }

  Future<void> _clearAuthentication() async {
    state = const AuthState();
    ref.read(customerDisplayNameProvider.notifier).clear();
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (_) {
      // Keep the provider logged out even if Firebase sign-out itself fails.
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
