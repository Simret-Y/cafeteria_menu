import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/auth_repository.dart';

import '../../domain/app_user.dart';
import '../../domain/auth_repository.dart';
import '../utils/auth_error_mapper.dart';
import '../utils/user_role_mapper.dart';
import 'auth_form_providers.dart';
import 'user_provider.dart';

/// User-facing exception thrown by real Firebase Auth actions.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Supported application roles.
enum UserRole { customer, staff, manager }

/// Immutable authentication state used by routing and navigation.
class AuthState {
  const AuthState({
    this.role,
    this.userId,
    this.email,
    this.displayName,
  });

  /// The active user's role, or null when logged out.
  final UserRole? role;
  final String? userId;
  final String? email;
  final String? displayName;

  bool get isLoggedIn => role != null;

  AuthState copyWith({
    UserRole? role,
    String? userId,
    String? email,
    String? displayName,
  }) => AuthState(
    role: role ?? this.role,
    userId: userId ?? this.userId,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
  );
}

/// Provides the active [AuthRepository] implementation (Firebase Auth).
final authRepositoryProvider = Provider<AuthRepository>(
  (_) => FirebaseAuthRepository(),
);

/// Emits live Firebase Authentication state changes.
final firebaseAuthStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Manages authenticated user state, Firebase session restoration, Firestore
/// profile sync, and prototype demo role shortcuts.
class AuthNotifier extends Notifier<AuthState> {
  StreamSubscription<User?>? _authSubscription;
  bool _isSessionActionInFlight = false;
  bool _hasExplicitLocalSession = false;

  @override
  AuthState build() {
    _authSubscription?.cancel();
    _authSubscription = null;
    _isSessionActionInFlight = false;
    _hasExplicitLocalSession = false;

    if (Firebase.apps.isNotEmpty) {
      _subscribeToAuthChanges();
    }

    ref.onDispose(() {
      _authSubscription?.cancel();
      _authSubscription = null;
    });

    return const AuthState();
  }

  void _subscribeToAuthChanges() {
    try {
      final stream = ref.read(authRepositoryProvider).authStateChanges();
      _authSubscription = stream.listen(
        (user) {
          unawaited(_handleAuthStateChange(user));
        },
        onError: (_) {
          // Keep current state safely on transient auth stream errors.
        },
      );
    } catch (_) {
      // Tests or environments without an active FirebaseAuth instance skip
      // live session listening safely.
    }
  }

  Future<void> _handleAuthStateChange(User? user) async {
    if (!ref.mounted || _isSessionActionInFlight) return;

    if (user == null) {
      if (_hasExplicitLocalSession) return;
      if (state.isLoggedIn) {
        ref.read(customerDisplayNameProvider.notifier).clear();
        state = const AuthState();
      }
      return;
    }

    if (state.userId == user.uid && state.isLoggedIn) return;

    await restoreSessionForUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
    );
  }

  /// Restores [AuthState] and customer display name from Firestore for an
  /// already-authenticated Firebase user.
  Future<void> restoreSessionForUser({
    required String uid,
    String? email,
    String? displayName,
  }) async {
    if (!ref.mounted || _isSessionActionInFlight) return;

    AppUser? profile;
    try {
      profile = await ref.read(firestoreUserRepositoryProvider).getUser(uid);
    } catch (_) {
      // Default to customer if Firestore profile read fails transiently.
    }

    if (!ref.mounted || _isSessionActionInFlight) return;

    final resolvedRole = UserRoleMapper.fromString(profile?.role);
    final resolvedEmail = email ?? profile?.email ?? '';
    final resolvedName = _resolveName(
      profile?.name,
      displayName,
      resolvedEmail,
    );

    if (resolvedName != null) {
      ref.read(customerDisplayNameProvider.notifier).setName(resolvedName);
    } else if (resolvedEmail.isNotEmpty) {
      ref.read(customerDisplayNameProvider.notifier).setFromEmail(resolvedEmail);
    }

    _hasExplicitLocalSession = false;
    state = AuthState(
      role: resolvedRole,
      userId: uid,
      email: resolvedEmail.isEmpty ? null : resolvedEmail,
      displayName: resolvedName,
    );
  }

  /// Signs in with Firebase Email/Password and resolves the user's role from
  /// Firestore `users/{uid}` (defaulting to [UserRole.customer] if absent).
  Future<UserRole> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    _isSessionActionInFlight = true;
    try {
      final credential = await ref
          .read(authRepositoryProvider)
          .signIn(email, password);
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Could not retrieve your user session.');
      }

      AppUser? profile;
      try {
        profile = await ref
            .read(firestoreUserRepositoryProvider)
            .getUser(user.uid);
      } catch (_) {
        // If Firestore profile read fails transiently, default to customer.
      }

      final resolvedRole = UserRoleMapper.fromString(profile?.role);
      final resolvedName = _resolveName(
        profile?.name,
        user.displayName,
        email,
      );

      if (resolvedName != null) {
        ref.read(customerDisplayNameProvider.notifier).setName(resolvedName);
      } else {
        ref.read(customerDisplayNameProvider.notifier).setFromEmail(email);
      }

      _hasExplicitLocalSession = false;
      state = AuthState(
        role: resolvedRole,
        userId: user.uid,
        email: user.email ?? email.trim(),
        displayName: resolvedName,
      );
      return resolvedRole;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        AuthErrorMapper.messageForCode(e.code),
        code: e.code,
      );
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthErrorMapper.genericMessage);
    } finally {
      _isSessionActionInFlight = false;
    }
  }

  /// Registers a new customer account with Firebase Auth and creates their
  /// Firestore profile document with default role `'customer'`.
  Future<UserRole> registerWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    _isSessionActionInFlight = true;
    try {
      final credential = await ref
          .read(authRepositoryProvider)
          .register(trimmedEmail, password, displayName: trimmedName);
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Could not create your user session.');
      }

      final profile = AppUser(
        id: user.uid,
        name: trimmedName,
        email: user.email ?? trimmedEmail,
        role: UserRoleMapper.toRoleString(UserRole.customer),
      );
      try {
        await ref.read(firestoreUserRepositoryProvider).saveUser(profile);
      } catch (_) {
        // Keep the created Firebase account signed in even if profile write
        // fails transiently.
      }

      _hasExplicitLocalSession = false;
      ref.read(customerDisplayNameProvider.notifier).setName(trimmedName);
      state = AuthState(
        role: UserRole.customer,
        userId: user.uid,
        email: profile.email,
        displayName: trimmedName,
      );
      return UserRole.customer;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        AuthErrorMapper.messageForCode(e.code),
        code: e.code,
      );
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthErrorMapper.genericMessage);
    } finally {
      _isSessionActionInFlight = false;
    }
  }

  /// Signs out from Firebase Auth (when signed in) and clears local state.
  Future<void> signOutFirebase() async {
    _isSessionActionInFlight = true;
    try {
      if (state.userId != null) {
        try {
          await ref.read(authRepositoryProvider).signOut();
        } catch (_) {
          // Always clear local UI session so the user returns to /login.
        }
      }
      _hasExplicitLocalSession = false;
      ref.read(customerDisplayNameProvider.notifier).clear();
      state = const AuthState();
    } finally {
      _isSessionActionInFlight = false;
    }
  }

  /// Prototype demo sign-in shortcut (no Firebase session).
  void signIn(UserRole role) {
    _hasExplicitLocalSession = true;
    state = AuthState(role: role);
  }

  /// Synchronous local sign-out helper.
  void signOut() {
    _hasExplicitLocalSession = false;
    state = const AuthState();
  }

  static String? _resolveName(
    String? profileName,
    String? firebaseDisplayName,
    String email,
  ) {
    if (profileName != null && profileName.trim().isNotEmpty) {
      return profileName.trim();
    }
    if (firebaseDisplayName != null && firebaseDisplayName.trim().isNotEmpty) {
      return firebaseDisplayName.trim();
    }
    final localPart = email.trim().split('@').first;
    final words = localPart
        .split(RegExp(r'[._-]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .toList();
    return words.isEmpty ? null : words.join(' ');
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (_) => FirebaseAuthRepository(),
);

final firebaseAuthStateProvider = StreamProvider(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);
