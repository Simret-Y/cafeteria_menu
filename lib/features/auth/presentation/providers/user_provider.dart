import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/firestore_user_repository.dart';
import '../../domain/models/app_user.dart';
import '../../domain/repositories/user_repository.dart';

final firestoreUserRepositoryProvider =
    Provider<UserRepository>((_) => FirestoreUserRepository());

final userByIdProvider =
    StreamProvider.family<AppUser?, String>((ref, id) {
  return ref.watch(firestoreUserRepositoryProvider).watchUser(id);
});
