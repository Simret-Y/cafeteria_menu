// ignore_for_file: subtype_of_sealed_class, must_be_immutable

import 'dart:async';

import 'package:cafeteria_app/features/auth/domain/app_user.dart';
import 'package:cafeteria_app/features/auth/domain/auth_repository.dart';
import 'package:cafeteria_app/features/auth/data/repositories/firestore_user_repository.dart';
import 'package:cafeteria_app/features/cart/domain/entities/cart_item.dart';
import 'package:cafeteria_app/features/menu/data/repositories/firestore_menu_repository.dart';
import 'package:cafeteria_app/features/menu/domain/entities/menu_item.dart';
import 'package:cafeteria_app/features/orders/data/repositories/firestore_order_repository.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order.dart';
import 'package:cafeteria_app/features/orders/domain/entities/order_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

// ── Minimal in-memory Firestore test doubles (zero external dependencies) ────

class _FakeDocSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocSnapshot(this._id, this._data);

  final String _id;
  final Map<String, dynamic>? _data;

  @override
  String get id => _id;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() =>
      _data == null ? null : Map<String, dynamic>.from(_data);
}

class _FakeQueryDocSnapshot extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _FakeQueryDocSnapshot(this._id, this._data);

  final String _id;
  final Map<String, dynamic> _data;

  @override
  String get id => _id;

  @override
  bool get exists => true;

  @override
  Map<String, dynamic> data() => Map<String, dynamic>.from(_data);
}

class _FakeQuerySnapshot extends Fake
    implements QuerySnapshot<Map<String, dynamic>> {
  _FakeQuerySnapshot(this._docs);

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _docs;

  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => _docs;
}

class _FakeDocRef extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocRef(this.colRef, this._id);

  final _FakeCollection colRef;
  final String _id;

  @override
  String get id => _id;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    colRef.throwIfConfigured();
    return _FakeDocSnapshot(_id, colRef.store[_id]);
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    colRef.throwIfConfigured();
    final existing = colRef.store[_id];
    if (options?.merge == true && existing != null) {
      colRef.store[_id] = {...existing, ...data};
    } else {
      colRef.store[_id] = Map<String, dynamic>.from(data);
    }
    colRef.lastSetOptions = options;
    colRef.emit();
  }

  @override
  Future<void> update(Map<Object, Object?> data) async {
    colRef.throwIfConfigured();
    final existing = colRef.store[_id];
    if (existing == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'Document $_id not found',
      );
    }
    final updated = Map<String, dynamic>.from(existing);
    data.forEach((key, value) {
      updated[key.toString()] = value;
    });
    colRef.store[_id] = updated;
    colRef.emit();
  }

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    final error = colRef.streamError;
    if (error != null) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>>.error(error);
    }
    return Stream<DocumentSnapshot<Map<String, dynamic>>>.multi((controller) {
      controller.add(_FakeDocSnapshot(_id, colRef.store[_id]));
      final sub = colRef.changes.listen(
        (_) => controller.add(_FakeDocSnapshot(_id, colRef.store[_id])),
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }
}

class _FakeCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  final Map<String, Map<String, dynamic>> store = {};
  final StreamController<void> _changeController =
      StreamController<void>.broadcast();
  Object? nextError;
  Object? streamError;
  SetOptions? lastSetOptions;
  int _counter = 0;

  Stream<void> get changes => _changeController.stream;

  void throwIfConfigured() {
    final error = nextError;
    if (error != null) {
      throw error;
    }
  }

  void emit() {
    if (!_changeController.isClosed) {
      _changeController.add(null);
    }
  }

  Future<void> dispose() => _changeController.close();

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    return _FakeDocRef(this, path ?? 'doc-${++_counter}');
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    throwIfConfigured();
    return _buildQuerySnapshot();
  }

  @override
  Future<DocumentReference<Map<String, dynamic>>> add(
    Map<String, dynamic> data,
  ) async {
    throwIfConfigured();
    final id = 'auto-${++_counter}';
    store[id] = Map<String, dynamic>.from(data);
    emit();
    return _FakeDocRef(this, id);
  }

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    final error = streamError;
    if (error != null) {
      return Stream<QuerySnapshot<Map<String, dynamic>>>.error(error);
    }
    return Stream<QuerySnapshot<Map<String, dynamic>>>.multi((controller) {
      controller.add(_buildQuerySnapshot());
      final sub = changes.listen(
        (_) => controller.add(_buildQuerySnapshot()),
        onError: controller.addError,
      );
      controller.onCancel = sub.cancel;
    });
  }

  _FakeQuerySnapshot _buildQuerySnapshot() {
    return _FakeQuerySnapshot([
      for (final entry in store.entries)
        _FakeQueryDocSnapshot(entry.key, entry.value),
    ]);
  }
}

class _FakeTransaction extends Fake implements Transaction {
  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) {
    return documentReference.get();
  }

  @override
  Transaction update(
    DocumentReference<Object?> documentReference,
    Map<Object, Object?> data,
  ) {
    final ref = documentReference as _FakeDocRef;
    final existing = ref.colRef.store[ref.id];
    if (existing == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'Document ${ref.id} not found',
      );
    }
    final updated = Map<String, dynamic>.from(existing);
    data.forEach((key, value) {
      updated[key.toString()] = value;
    });
    ref.colRef.store[ref.id] = updated;
    ref.colRef.emit();
    return this;
  }
}

class _FakeFirestore extends Fake implements FirebaseFirestore {
  final Map<String, _FakeCollection> collections = {};
  Object? transactionError;

  _FakeCollection col(String name) =>
      collections.putIfAbsent(name, _FakeCollection.new);

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return col(collectionPath);
  }

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final error = transactionError;
    if (error != null) throw error;
    return transactionHandler(_FakeTransaction());
  }

  Future<void> dispose() async {
    for (final c in collections.values) {
      await c.dispose();
    }
  }
}

// ── Minimal FirebaseAuth test doubles ───────────────────────────────────────

class _FakeUser extends Fake implements User {
  _FakeUser({required this.uidValue, this.tokenValue = 'fake-jwt-token'});

  final String uidValue;
  final String? tokenValue;
  String? updatedDisplayName;
  bool? lastForceRefresh;
  Object? tokenError;

  @override
  String get uid => uidValue;

  @override
  Future<void> updateDisplayName(String? displayName) async {
    updatedDisplayName = displayName;
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    lastForceRefresh = forceRefresh;
    if (tokenError != null) throw tokenError!;
    return tokenValue;
  }
}

class _FakeUserCredential extends Fake implements UserCredential {
  _FakeUserCredential(this._user);

  final User? _user;

  @override
  User? get user => _user;
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  final StreamController<User?> _authController =
      StreamController<User?>.broadcast();
  User? activeUser;
  Object? signInError;
  Object? registerError;
  Object? signOutError;
  Object? streamError;
  String? lastSignInEmail;
  String? lastRegisterEmail;
  bool signOutCalled = false;

  void emitUser(User? user) {
    activeUser = user;
    _authController.add(user);
  }

  Future<void> dispose() => _authController.close();

  @override
  User? get currentUser => activeUser;

  @override
  Stream<User?> authStateChanges() {
    if (streamError != null) return Stream<User?>.error(streamError!);
    return _authController.stream;
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    lastSignInEmail = email;
    if (signInError != null) throw signInError!;
    final user = activeUser ?? _FakeUser(uidValue: 'uid-sign-in');
    activeUser = user;
    return _FakeUserCredential(user);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    lastRegisterEmail = email;
    if (registerError != null) throw registerError!;
    final user = activeUser ?? _FakeUser(uidValue: 'uid-register');
    activeUser = user;
    return _FakeUserCredential(user);
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    if (signOutError != null) throw signOutError!;
    activeUser = null;
  }
}

// ── Tests ───────────────────────────────────────────────────────────────────

void main() {
  group('FirestoreUserRepository', () {
    late _FakeFirestore firestore;
    late FirestoreUserRepository repo;

    setUp(() {
      firestore = _FakeFirestore();
      repo = FirestoreUserRepository(firestore: firestore);
    });

    tearDown(() => firestore.dispose());

    test('getUser returns AppUser when document exists', () async {
      firestore.col('users').store['u1'] = {
        'name': 'Tinsae',
        'email': 'tinsae@example.com',
        'role': 'customer',
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 1)),
      };

      final user = await repo.getUser('u1');
      expect(user, isNotNull);
      expect(user!.id, 'u1');
      expect(user.name, 'Tinsae');
      expect(user.email, 'tinsae@example.com');
      expect(user.role, 'customer');
      expect(user.createdAt, isNotNull);
    });

    test('getUser returns null when document is missing', () async {
      expect(await repo.getUser('missing'), isNull);
    });

    test('getUser propagates Firestore failure', () async {
      firestore.col('users').nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await expectLater(
        () => repo.getUser('u1'),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );
    });

    test('saveUser merges profile fields into users/{id}', () async {
      const user = AppUser(
        id: 'u1',
        name: 'Tinsae A.',
        email: 'tinsae@example.com',
        role: 'customer',
      );

      await repo.saveUser(user);

      final saved = firestore.col('users').store['u1']!;
      expect(saved['displayName'], 'Tinsae A.');
      expect(saved['email'], 'tinsae@example.com');
      expect(saved['role'], 'customer');
      expect(saved['createdAt'], isA<DateTime>());
      expect(saved['updatedAt'], isA<DateTime>());
      expect(firestore.col('users').lastSetOptions?.merge, isTrue);
    });

    test('saveUser propagates Firestore write failure', () async {
      firestore.col('users').nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );

      await expectLater(
        () => repo.saveUser(
          const AppUser(id: 'u1', name: 'Test', email: 't@example.com'),
        ),
        throwsA(isA<FirebaseException>()),
      );
    });

    test('watchUser emits updates and null for missing doc', () async {
      final events = <AppUser?>[];
      final sub = repo.watchUser('u1').listen(events.add);

      await pumpEventQueue();
      expect(events.last, isNull);

      firestore.col('users').store['u1'] = {
        'name': 'Live User',
        'email': 'live@example.com',
        'role': 'staff',
      };
      firestore.col('users').emit();
      await pumpEventQueue();

      expect(events.last?.name, 'Live User');
      expect(events.last?.role, 'staff');
      await sub.cancel();
    });

    test('watchUser propagates stream errors', () async {
      firestore.col('users').streamError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await expectLater(
        repo.watchUser('u1'),
        emitsError(isA<FirebaseException>()),
      );
    });
  });

  group('FirestoreMenuRepository', () {
    late _FakeFirestore firestore;
    late FirestoreMenuRepository repo;

    setUp(() {
      firestore = _FakeFirestore();
      repo = FirestoreMenuRepository(firestore: firestore);
      firestore.col('menuItems').store.addAll({
        'm1': {
          'name': 'Shiro Wot',
          'description': 'Rich chickpea stew',
          'price': 120,
          'category': 'Meals',
          'isAvailable': true,
          'preparationTime': 12,
        },
        'm2': {
          'name': 'Mango Juice',
          'description': 'Fresh seasonal juice',
          'price': 80,
          'category': 'Drinks',
          'isAvailable': false,
        },
      });
    });

    tearDown(() => firestore.dispose());

    test('fetchMenuItems maps Firestore docs with defaults', () async {
      final items = await repo.fetchMenuItems();
      expect(items, hasLength(2));
      final shiro = items.firstWhere((i) => i.id == 'm1');
      final mango = items.firstWhere((i) => i.id == 'm2');
      expect(shiro.prepTimeMinutes, 12);
      expect(shiro.price, 120.0);
      expect(mango.prepTimeMinutes, 10);
      expect(mango.isAvailable, isFalse);
    });

    test('fetchMenuItems propagates Firestore failure', () async {
      firestore.col('menuItems').nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );

      await expectLater(
        () => repo.fetchMenuItems(),
        throwsA(isA<FirebaseException>()),
      );
    });

    test('watchAvailableItems filters out unavailable items', () async {
      final available = await repo.watchAvailableItems().first;
      expect(available.map((i) => i.id), ['m1']);
    });

    test('watchAllItems emits all items and propagates stream errors', () async {
      final all = await repo.watchAllItems().first;
      expect(all, hasLength(2));

      firestore.col('menuItems').streamError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      await expectLater(
        repo.watchAllItems(),
        emitsError(isA<FirebaseException>()),
      );
    });

    test('updateAvailability updates item availability flag', () async {
      await repo.updateAvailability('m2', true);
      expect(firestore.col('menuItems').store['m2']!['isAvailable'], isTrue);
    });

    test('updateAvailability fails for missing item or network error', () async {
      await expectLater(
        () => repo.updateAvailability('unknown', false),
        throwsA(isA<FirebaseException>()),
      );

      firestore.col('menuItems').nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      await expectLater(
        () => repo.updateAvailability('m1', false),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  group('FirestoreOrderRepository', () {
    late _FakeFirestore firestore;
    late FirestoreOrderRepository repo;

    setUp(() {
      firestore = _FakeFirestore();
      repo = FirestoreOrderRepository(firestore: firestore);
    });

    tearDown(() => firestore.dispose());

    test('createOrder persists and returns saved order', () async {
      const meal = MenuItem(
        id: 'm1',
        name: 'Burger',
        description: 'Beef burger',
        price: 250,
        category: 'Meals',
        isAvailable: true,
        prepTimeMinutes: 15,
      );
      final order = Order(
        id: 'temp',
        customerName: 'Tinsae',
        items: const [CartItem(menuItem: meal, quantity: 2)],
        totalPrice: 500,
        estimatedWaitMinutes: 15,
        createdAt: DateTime.utc(2026, 12, 30, 10),
        userId: 'u1',
        pickupToken: 'PK123',
      );

      final saved = await repo.createOrder(order);
      expect(saved.id, isNotEmpty);
      expect(saved.customerName, 'Tinsae');
      expect(saved.totalPrice, 500);
      expect(saved.items.single.quantity, 2);
      expect(saved.status, OrderStatus.pending);
    });

    test('createOrder propagates Firestore failure', () async {
      firestore.col('orders').nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );

      final order = Order(
        id: 'o1',
        customerName: 'Tinsae',
        items: const [],
        totalPrice: 0,
        estimatedWaitMinutes: 10,
        createdAt: DateTime.utc(2026, 12, 30),
      );

      await expectLater(
        () => repo.createOrder(order),
        throwsA(isA<FirebaseException>()),
      );
    });

    test('watchAllOrders sorts newest first and watchOrder returns null when missing', () async {
      firestore.col('orders').store.addAll({
        'old': {
          'customerName': 'First',
          'status': 'pending',
          'totalAmount': 100,
          'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 30, 9)),
        },
        'new': {
          'customerName': 'Second',
          'status': 'accepted',
          'totalAmount': 200,
          'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 30, 11)),
        },
      });

      final all = await repo.watchAllOrders().first;
      expect(all.map((o) => o.id), ['new', 'old']);
      expect(await repo.watchOrder('does-not-exist').first, isNull);
      expect((await repo.watchOrder('new').first)?.status, OrderStatus.accepted);
    });

    test('watchAllOrders and watchOrder propagate stream errors', () async {
      firestore.col('orders').streamError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await expectLater(
        repo.watchAllOrders(),
        emitsError(isA<FirebaseException>()),
      );
      await expectLater(
        repo.watchOrder('o1'),
        emitsError(isA<FirebaseException>()),
      );
    });

    test('updateStatus applies valid transition and allows idempotent status', () async {
      firestore.col('orders').store['o1'] = {
        'customerName': 'Tinsae',
        'status': 'pending',
        'totalAmount': 150,
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 30, 10)),
      };

      final same = await repo.updateStatus('o1', OrderStatus.pending);
      expect(same.status, OrderStatus.pending);

      final updated = await repo.updateStatus('o1', OrderStatus.accepted);
      expect(updated.status, OrderStatus.accepted);
    });

    test('updateStatus throws ArgumentError when order does not exist', () async {
      await expectLater(
        () => repo.updateStatus('missing', OrderStatus.accepted),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('updateStatus throws StateError on invalid status transition', () async {
      firestore.col('orders').store['o1'] = {
        'customerName': 'Tinsae',
        'status': 'pending',
        'totalAmount': 150,
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 30, 10)),
      };

      await expectLater(
        () => repo.updateStatus('o1', OrderStatus.completed),
        throwsA(isA<StateError>()),
      );
    });

    test('updateStatus propagates Firestore transaction failure', () async {
      firestore.transactionError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'aborted',
      );

      await expectLater(
        () => repo.updateStatus('o1', OrderStatus.accepted),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  group('FirebaseAuthRepository', () {
    late _FakeFirebaseAuth auth;
    late FirebaseAuthRepository repo;

    setUp(() {
      auth = _FakeFirebaseAuth();
      repo = FirebaseAuthRepository(auth: auth);
    });

    tearDown(() => auth.dispose());

    test('signIn trims email and returns credential', () async {
      final cred = await repo.signIn('  tinsae@example.com  ', 'secret123');
      expect(auth.lastSignInEmail, 'tinsae@example.com');
      expect(cred.user?.uid, 'uid-sign-in');
    });

    test('signIn propagates FirebaseAuthException', () async {
      auth.signInError = FirebaseAuthException(code: 'wrong-password');

      await expectLater(
        () => repo.signIn('tinsae@example.com', 'bad'),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => e.code,
            'code',
            'wrong-password',
          ),
        ),
      );
    });

    test('register trims email and updates displayName when provided', () async {
      final fakeUser = _FakeUser(uidValue: 'u-new');
      auth.activeUser = fakeUser;

      await repo.register(
        '  new@example.com  ',
        'pass1234',
        displayName: '  New User  ',
      );

      expect(auth.lastRegisterEmail, 'new@example.com');
      expect(fakeUser.updatedDisplayName, 'New User');
    });

    test('register skips updateDisplayName when blank', () async {
      final fakeUser = _FakeUser(uidValue: 'u-blank');
      auth.activeUser = fakeUser;

      await repo.register('new@example.com', 'pass1234', displayName: '   ');
      expect(fakeUser.updatedDisplayName, isNull);
    });

    test('register propagates FirebaseAuthException', () async {
      auth.registerError = FirebaseAuthException(code: 'email-already-in-use');

      await expectLater(
        () => repo.register('dup@example.com', 'pass1234'),
        throwsA(
          isA<FirebaseAuthException>().having(
            (e) => e.code,
            'code',
            'email-already-in-use',
          ),
        ),
      );
    });

    test('signOut delegates and propagates failures', () async {
      auth.activeUser = _FakeUser(uidValue: 'u1');
      await repo.signOut();
      expect(auth.signOutCalled, isTrue);
      expect(auth.activeUser, isNull);

      auth.signOutError = FirebaseAuthException(code: 'network-request-failed');
      await expectLater(
        () => repo.signOut(),
        throwsA(isA<FirebaseAuthException>()),
      );
    });

    test('getIdToken returns null signed out, token signed in, and propagates errors', () async {
      expect(await repo.getIdToken(), isNull);

      final fakeUser = _FakeUser(uidValue: 'u1', tokenValue: 'jwt-123');
      auth.activeUser = fakeUser;
      expect(await repo.getIdToken(forceRefresh: true), 'jwt-123');
      expect(fakeUser.lastForceRefresh, isTrue);

      fakeUser.tokenError = FirebaseAuthException(code: 'user-token-expired');
      await expectLater(
        () => repo.getIdToken(),
        throwsA(isA<FirebaseAuthException>()),
      );
    });

    test('authStateChanges forwards user events and stream errors', () async {
      final events = <User?>[];
      final sub = repo.authStateChanges().listen(events.add);

      final user = _FakeUser(uidValue: 'u-stream');
      auth.emitUser(user);
      auth.emitUser(null);
      await pumpEventQueue();
      expect(events, [user, isNull]);
      await sub.cancel();

      auth.streamError = FirebaseAuthException(code: 'internal-error');
      await expectLater(
        repo.authStateChanges(),
        emitsError(isA<FirebaseAuthException>()),
      );
    });
  });
}
