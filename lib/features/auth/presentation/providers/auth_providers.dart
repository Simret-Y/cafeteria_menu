import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { customer, staff, manager }

class AuthState {
  const AuthState({this.uid, this.email, this.role});

  final String? uid;
  final String? email;
  final UserRole? role;

  bool get isLoggedIn => role != null;

  AuthState copyWith({String? uid, String? email, UserRole? role}) => AuthState(
    uid: uid ?? this.uid,
    email: email ?? this.email,
    role: role ?? this.role,
  );
}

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
    try {
      await _auth.signOut();
    } catch (_) {
      // Keep the provider logged out even if Firebase sign-out itself fails.
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
