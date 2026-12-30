import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/billing/data/billing_repository.dart';
import 'package:aqvionai/features/billing/model/billing.dart';

final billingProvider = FutureProvider.autoDispose<Billing>(
    (ref) => ref.watch(billingRepositoryProvider).billing());
