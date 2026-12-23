import 'package:cafeteria_app/core/router/app_router.dart';
import 'package:cafeteria_app/features/auth/domain/app_user.dart';
import 'package:cafeteria_app/features/auth/domain/repositories/user_repository.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/auth_form_providers.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:cafeteria_app/features/auth/presentation/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUserRepository implements UserRepository {
  _FakeUserRepository({this.users = const {}, this.shouldThrow = false});

  final Map<String, AppUser> users;
  final bool shouldThrow;

  @override
  Future<AppUser?> getUser(String id) async {
    if (shouldThrow) throw Exception('Firestore unavailable');
    return users[id];
  }

  @override
  Future<void> saveUser(AppUser user) async {}

  @override
  Stream<AppUser?> watchUser(String id) => Stream.value(users[id]);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthNotifier session restoration', () {
    test('restores Firestore role and display name for authenticated user', () async {
      final container = ProviderContainer(
        overrides: [
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(
              users: const {
                'uid-staff': AppUser(
                  id: 'uid-staff',
                  name: 'Abebe Bekele',
                  email: 'abebe@cafeteria.local',
                  role: 'staff',
                ),
              },
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authProvider.notifier)
          .restoreSessionForUser(
            uid: 'uid-staff',
            email: 'abebe@cafeteria.local',
          );

      final state = container.read(authProvider);
      expect(state.isLoggedIn, isTrue);
      expect(state.userId, 'uid-staff');
      expect(state.role, UserRole.staff);
      expect(state.displayName, 'Abebe Bekele');
      expect(container.read(customerDisplayNameProvider), 'Abebe Bekele');
    });

    test('defaults to customer role when Firestore profile is missing', () async {
      final container = ProviderContainer(
        overrides: [
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authProvider.notifier)
          .restoreSessionForUser(
            uid: 'uid-new',
            email: 'meresiet.zekiros@cafeteria.local',
          );

      final state = container.read(authProvider);
      expect(state.role, UserRole.customer);
      expect(state.displayName, 'Meresiet Zekiros');
    });

    test('falls back safely to customer when Firestore read fails', () async {
      final container = ProviderContainer(
        overrides: [
          firestoreUserRepositoryProvider.overrideWithValue(
            _FakeUserRepository(shouldThrow: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authProvider.notifier)
          .restoreSessionForUser(
            uid: 'uid-err',
            email: 'user@cafeteria.local',
            displayName: 'Test User',
          );

      final state = container.read(authProvider);
      expect(state.role, UserRole.customer);
      expect(state.displayName, 'Test User');
    });

    testWidgets('GoRouter redirects /login to role home after session restore', (
      WidgetTester tester,
    ) async {
      final fakeUserRepo = _FakeUserRepository(
        users: const {
          'uid-manager': AppUser(
            id: 'uid-manager',
            name: 'Manager One',
            email: 'manager@cafeteria.local',
            role: 'manager',
          ),
        },
      );
      final container = ProviderContainer(
        overrides: [
          firestoreUserRepositoryProvider.overrideWithValue(fakeUserRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) => MaterialApp.router(
              routerConfig: ref.watch(appRouterProvider),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cafeteria App'), findsOneWidget);

      await container
          .read(authProvider.notifier)
          .restoreSessionForUser(
            uid: 'uid-manager',
            email: 'manager@cafeteria.local',
          );
      await tester.pumpAndSettle();

      expect(find.text('Manager Dashboard'), findsWidgets);
    });
  });
}
