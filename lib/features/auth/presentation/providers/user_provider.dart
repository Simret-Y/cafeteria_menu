import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_user.dart';
import 'auth_providers.dart';

final userByIdProvider =
    StreamProvider.family<AppUser?, String>((ref, id) {
  return ref.watch(firestoreUserRepositoryProvider).watchUser(id);
});
