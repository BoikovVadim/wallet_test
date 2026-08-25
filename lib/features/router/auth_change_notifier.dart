import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'package:wallet_test/features/auth/auth_repository.dart';

/// Слушает изменения auth-статуса и просит GoRouter пересчитать redirect.
class AuthChangeNotifier extends ChangeNotifier {
  AuthChangeNotifier({
    required IAuthRepository auth,
    required GoRouter router,
  }) : _router = router {
    _subscription = auth.onAuthChanged.listen((_) {
      _router.refresh();
      notifyListeners();
    });
  }

  final GoRouter _router;
  late final StreamSubscription<bool> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
