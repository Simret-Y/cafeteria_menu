import 'package:cafeteria_app/features/auth/domain/app_user.dart';
import 'package:cafeteria_app/features/auth/domain/auth_repository.dart';
import 'package:cafeteria_app/features/auth/domain/repositories/user_repository.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/auth_form_providers.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/user_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUser extends Fake implements User {
  _FakeUser({
    required this.uid,
    this.email,
    this.displayName,
  });

  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;
}

class _FakeUserCredential extends Fake implements UserCredential {
  _FakeUserCredential(this.user);

  @override
  final User? user;
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.user,
    this.signInError,
    this.registerError,
  });

  final User? user;
  final Object? signInError;
  final Object? registerError;

  int signOutCalls = 0;
  String? lastRegisteredEmail;
  String? lastRegisteredDisplayName;

  @override
  Stream<User?> authStateChanges() => const Stream<User?>.empty();

  @override
  Future<UserCredential> signIn(String email, String password) async {
    if (signInError != null) throw signInError!;
    return _FakeUserCredential(user);
  }

  @override
  Future<UserCredential> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    if (registerError != null) throw registerError!;
    lastRegisteredEmail = email;
    lastRegisteredDisplayName = displayName;
    return _FakeUserCredential(user);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async =>
      'fake-firebase-id-token';
}

class _FakeUserRepository implements UserRepository {
  _FakeUserRepository({
    Map<String, AppUser>? users,
    this.throwOnGet = false,
    this.throwOnSave = false,
  }) : users = {...?users};

  final Map<String, AppUser> users;
  final bool throwOnGet;
  final bool throwOnSave;
  AppUser? lastSavedUser;

  @override
  Future<AppUser?> getUser(String id) async {
    if (throwOnGet) throw Exception('Firestore read failed');
    return users[id];
  }

  @override
  Future<void> saveUser(AppUser user) async {
    if (throwOnSave) throw Exception('Firestore write failed');
    lastSavedUser = user;
    users[user.id] = user;
  }

  @override
  Stream<AppUser?> watchUser(String id) => Stream.value(users[id]);
}

void main() {
  group('AuthNotifier login, registration, profile and role flows', () {
    test('signInWithEmailPassword resolves customer role from Firestore', () async {
      final authRepo = _FakeAuthRepository(
        user: _FakeUser(
          uid: 'uid-cust',
          email: 'sara@cafeteria.local',
          displayName: 'Sara Auth',
        ),
      );
      final userRepo = _FakeUserRepository(
        users: const {
          'uid-cust': AppUser(
            id: 'uid-cust',
            name: 'Sara Bekele',
            email: 'sara@cafeteria.local',
            role: 'customer',
          ),
        },
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          firestoreUserRepositoryProvider.overrideWithValue(userRepo),
        ],
      );
      addTearDown(container.dispose);

      final role = await container
          .read(authProvider.notifier)
          .signInWithEmailPassword(
            email: 'sara@cafeteria.local',
            password: 'password123',
          );

      expect(role, UserRole.customer);
      final state = container.read(authProvider);
      expect(state.isLoggedIn, isTrue);
      expect(state.userId, 'uid-cust');
      expect(state.email, 'sara@cafeteria.local');
      expect(state.displayName, 'Sara Bekele');
      expect(container.read(customerDisplayNameProvider), 'Sara Bekele');
    });

    test('signInWithEmailPassword resolves staff and manager roles from Firestore', () async {
      final staffContainer = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(
              user: _FakeUser(uid: 'uid-staff', email: 'staff@cafeteria.local'),
            ),
          ),
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(
              users: const {
                'uid-staff': AppUser(
                  id: 'uid-staff',
                  name: 'Staff Member',
                  email: 'staff@cafeteria.local',
                  role: 'staff',
                ),
              },
            ),
          ),
        ],
      );
      addTearDown(staffContainer.dispose);

      expect(
        await staffContainer.read(authProvider.notifier).signInWithEmailPassword(
          email: 'staff@cafeteria.local',
          password: 'password123',
        ),
        UserRole.staff,
      );

      final managerContainer = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(
              user: _FakeUser(uid: 'uid-mgr', email: 'mgr@cafeteria.local'),
            ),
          ),
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(
              users: const {
                'uid-mgr': AppUser(
                  id: 'uid-mgr',
                  name: 'Manager Member',
                  email: 'mgr@cafeteria.local',
                  role: 'manager',
                ),
              },
            ),
          ),
        ],
      );
      addTearDown(managerContainer.dispose);

      expect(
        await managerContainer
            .read(authProvider.notifier)
            .signInWithEmailPassword(
              email: 'mgr@cafeteria.local',
              password: 'password123',
            ),
        UserRole.manager,
      );
    });

    test('signInWithEmailPassword defaults to customer when profile read fails', () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(
              user: _FakeUser(
                uid: 'uid-fallback',
                email: 'john.doe@cafeteria.local',
              ),
            ),
          ),
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(throwOnGet: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      final role = await container
          .read(authProvider.notifier)
          .signInWithEmailPassword(
            email: 'john.doe@cafeteria.local',
            password: 'password123',
          );

      expect(role, UserRole.customer);
      expect(container.read(authProvider).displayName, 'John Doe');
    });

    test('signInWithEmailPassword maps FirebaseAuthException to AuthFailure', () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(
              signInError: FirebaseAuthException(code: 'invalid-credential'),
            ),
          ),
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        () => container.read(authProvider.notifier).signInWithEmailPassword(
          email: 'bad@cafeteria.local',
          password: 'wrong',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.code,
            'code',
            'invalid-credential',
          ),
        ),
      );
      expect(container.read(authProvider).isLoggedIn, isFalse);
    });

    test('registerWithEmailPassword saves Firestore profile with customer role', () async {
      final authRepo = _FakeAuthRepository(
        user: _FakeUser(uid: 'uid-new', email: 'meresiet@cafeteria.local'),
      );
      final userRepo = _FakeUserRepository();

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          firestoreUserRepositoryProvider.overrideWithValue(userRepo),
        ],
      );
      addTearDown(container.dispose);

      final role = await container
          .read(authProvider.notifier)
          .registerWithEmailPassword(
            name: '  Meresiet Zekiros  ',
            email: '  meresiet@cafeteria.local  ',
            password: 'password123',
          );

      expect(role, UserRole.customer);
      expect(authRepo.lastRegisteredEmail, 'meresiet@cafeteria.local');
      expect(authRepo.lastRegisteredDisplayName, 'Meresiet Zekiros');

      final saved = userRepo.lastSavedUser;
      expect(saved, isNotNull);
      expect(saved!.id, 'uid-new');
      expect(saved.name, 'Meresiet Zekiros');
      expect(saved.email, 'meresiet@cafeteria.local');
      expect(saved.role, 'customer');
      expect(container.read(customerDisplayNameProvider), 'Meresiet Zekiros');
    });

    test('registerWithEmailPassword stays signed in if Firestore write fails', () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(
              user: _FakeUser(uid: 'uid-new2', email: 'new@cafeteria.local'),
            ),
          ),
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(throwOnSave: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      final role = await container
          .read(authProvider.notifier)
          .registerWithEmailPassword(
            name: 'New Customer',
            email: 'new@cafeteria.local',
            password: 'password123',
          );

      expect(role, UserRole.customer);
      expect(container.read(authProvider).isLoggedIn, isTrue);
      expect(container.read(authProvider).userId, 'uid-new2');
    });

    test('registerWithEmailPassword maps email-already-in-use to AuthFailure', () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(
              registerError: FirebaseAuthException(code: 'email-already-in-use'),
            ),
          ),
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        () => container.read(authProvider.notifier).registerWithEmailPassword(
          name: 'Existing User',
          email: 'existing@cafeteria.local',
          password: 'password123',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.code,
            'code',
            'email-already-in-use',
          ),
        ),
      );
      expect(container.read(authProvider).isLoggedIn, isFalse);
    });

    test('signOutFirebase calls AuthRepository.signOut and clears state', () async {
      final authRepo = _FakeAuthRepository(
        user: _FakeUser(uid: 'uid-out', email: 'out@cafeteria.local'),
      );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).signInWithEmailPassword(
        email: 'out@cafeteria.local',
        password: 'password123',
      );
      expect(container.read(authProvider).isLoggedIn, isTrue);

      await container.read(authProvider.notifier).signOutFirebase();

      expect(authRepo.signOutCalls, 1);
      expect(container.read(authProvider).isLoggedIn, isFalse);
      expect(container.read(customerDisplayNameProvider), isNull);
    });
  });
}
