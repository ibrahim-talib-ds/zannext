// ZanNext — API User Stream
//
// Replaces zanNextFirebaseUserStream(). Watches auth state and
// emits BaseAuthUser updates to every listening screen.
//
// Uses a simple StreamController — no Firebase, no Firestore.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../base_auth_user_provider.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';
import '../../repositories/user_repository.dart';
import '../../models/user.dart';
import 'api_user_provider.dart';

final _controller = StreamController<BaseAuthUser>.broadcast();

/// Broadcast stream that screens can listen to for auth state changes.
Stream<BaseAuthUser> get apiUserStream => _controller.stream;

/// Emit an update to all listeners.
void emitAuthUpdate(BaseAuthUser user) {
  _controller.add(user);
}

/// Called once at app startup — checks if there's a stored session.
Future<void> restoreSession() async {
  try {
    final accessToken = await ApiClient.getAccessToken().timeout(
      const Duration(seconds: 8),
    );
    if (accessToken == null || accessToken.isEmpty) {
      currentUser = ZanNextApiUser();
      emitAuthUpdate(currentUser!);
      return;
    }

    final userJson = await AuthService.me().timeout(
      const Duration(seconds: 12),
    );
    final user = User.fromJson(userJson);
    final authUser = ZanNextApiUser.fromUser(user, accessToken: accessToken);
    currentUser = authUser;
    emitAuthUpdate(authUser);
  } on ApiException catch (error) {
    // Clear credentials only when the server rejects them. Preserve a valid
    // session across transient server/network failures.
    if (error.statusCode == 401 || error.statusCode == 403) {
      try {
        await ApiClient.clearTokens().timeout(const Duration(seconds: 3));
      } catch (clearError) {
        debugPrint('Could not clear rejected session: $clearError');
      }
    }
    currentUser = ZanNextApiUser();
    emitAuthUpdate(currentUser!);
  } catch (error) {
    // Storage/network failures must still release the startup splash, without
    // destroying credentials that may work on the next attempt.
    debugPrint('Could not restore saved session: $error');
    currentUser = ZanNextApiUser();
    emitAuthUpdate(currentUser!);
  }
}
