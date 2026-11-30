import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/constants/app_constants.dart';
import 'google_id_token_provider.dart';
import 'google_sign_in_button_stub.dart'
    if (dart.library.js_interop) 'google_sign_in_button_web.dart'
    as button_renderer;

class GoogleSignInIdTokenProvider implements GoogleIdTokenProvider {
  Future<void>? _initialization;

  @override
  bool get isConfigured => AppConstants.googleWebClientId.trim().isNotEmpty;

  @override
  bool get requiresRenderedButton => kIsWeb;

  @override
  Stream<String> get idTokenEvents => GoogleSignIn.instance.authenticationEvents
      .handleError((Object error, StackTrace stackTrace) {
        if (error is GoogleSignInException &&
            error.code == GoogleSignInExceptionCode.canceled) {
          return;
        }
        Error.throwWithStackTrace(error, stackTrace);
      })
      .where((event) => event is GoogleSignInAuthenticationEventSignIn)
      .map((event) {
        final signIn = event as GoogleSignInAuthenticationEventSignIn;
        return signIn.user.authentication.idToken;
      })
      .where((token) => token != null && token.isNotEmpty)
      .cast<String>();

  @override
  Future<void> initialize() {
    if (!isConfigured) return Future<void>.value();
    return _initialization ??= GoogleSignIn.instance.initialize(
      clientId: AppConstants.googleWebClientId.trim(),
    );
  }

  @override
  Future<String?> signIn() async {
    if (!isConfigured) return null;
    await initialize();
    if (requiresRenderedButton) return null;
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      return idToken == null || idToken.isEmpty ? null : idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    if (!isConfigured) return;
    await initialize();
    await GoogleSignIn.instance.signOut();
  }

  @override
  Widget buildPlatformButton() => button_renderer.buildGoogleSignInButton();
}
