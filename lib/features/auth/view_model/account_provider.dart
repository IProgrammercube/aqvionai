import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/data/auth_repository.dart';
import 'package:aqvionai/features/auth/model/registration.dart';

/// The signed-in user with their plan. Fetched again after each login, as it is
/// discarded with the last screen that shows it.
final accountProvider = FutureProvider.autoDispose<Account>(
    (ref) => ref.watch(authRepositoryProvider).account());
