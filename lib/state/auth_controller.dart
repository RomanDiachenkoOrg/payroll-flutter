import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_user.dart';
import 'repository_providers.dart';

class AuthController extends Notifier<AppUser?> {
  @override
  AppUser? build() => null;

  /// Signs in and returns `null` on success or an error message.
  Future<String?> signIn(String email, String password) async {
    final user =
        await ref.read(userRepositoryProvider).authenticate(email, password);
    if (user == null) {
      return 'Invalid email or password.';
    }
    state = user;
    await ref.read(auditRepositoryProvider).log(
          userEmail: user.email,
          action: 'LOGIN',
          entity: 'User',
          entityId: user.id,
          details: 'Signed in',
        );
    return null;
  }

  void signOut() {
    state = null;
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AppUser?>(AuthController.new);

/// The signed in user. Only read this below the authenticated shell.
final currentUserProvider = Provider<AppUser>((ref) {
  final user = ref.watch(authControllerProvider);
  if (user == null) {
    throw StateError('No user is signed in');
  }
  return user;
});
