import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/auth/data/auth_repository.dart';
import 'package:aqvionai/features/auth/model/registration.dart';

/// The user's account. Throws an ApiException if the plan has ended. Needed only where the
/// backend isn't asked for a key, as it refuses that by itself.
final planCheckProvider = Provider<Future<Account> Function()>((ref) => () async {
      final account = await ref.read(authRepositoryProvider).account();
      if (!account.active) {
        throw const ApiException(
            'Your free trial has ended. Upgrade to connect to servers again.');
      }
      return account;
    });
