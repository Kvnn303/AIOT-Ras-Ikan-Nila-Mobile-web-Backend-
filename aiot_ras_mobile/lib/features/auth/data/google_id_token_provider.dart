import 'package:flutter/material.dart';

/// Boundary around Google Sign-In so authentication flows can be tested with a fake.
abstract interface class GoogleIdTokenProvider {
  bool get isConfigured;

  bool get requiresRenderedButton;

  Stream<String> get idTokenEvents;

  Future<void> initialize();

  Future<String?> signIn();

  Future<void> signOut();

  Widget buildPlatformButton();
}
