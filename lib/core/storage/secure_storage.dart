import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final secureStorageProvider =
    Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage(
          // The data protection keychain needs an Apple signing team; the login keychain does not.
          mOptions: MacOsOptions(usesDataProtectionKeychain: false),
        ));
