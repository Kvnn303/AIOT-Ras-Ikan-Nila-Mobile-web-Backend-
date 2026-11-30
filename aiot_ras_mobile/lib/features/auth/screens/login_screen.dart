import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/screens/main_nav_screen.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../theme/app_theme.dart';
import '../data/google_id_token_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialMessage});

  final String? initialMessage;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'petugas@ras.local');
  final _passwordController = TextEditingController(text: 'password');
  bool _obscurePassword = true;
  bool _googleReady = false;
  bool _googleBusy = false;
  String? _googleError;
  StreamSubscription<String>? _googleEvents;

  @override
  void initState() {
    super.initState();
    final google = ref.read(googleIdTokenProviderProvider);
    if (google.isConfigured) {
      _googleEvents = google.idTokenEvents.listen(
        (idToken) => unawaited(_submitGoogleToken(idToken)),
        onError: (Object _) {
          if (mounted) {
            setState(() => _googleError = AppStrings.googleLoginError);
          }
        },
      );
      unawaited(_initializeGoogle(google));
    }
  }

  Future<void> _initializeGoogle(GoogleIdTokenProvider google) async {
    try {
      await google.initialize();
      if (mounted) setState(() => _googleReady = true);
    } catch (_) {
      if (mounted) setState(() => _googleError = AppStrings.googleLoginError);
    }
  }

  @override
  void dispose() {
    unawaited(_googleEvents?.cancel());
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_googleError != null) setState(() => _googleError = null);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final ok = await ref.read(authProvider.notifier).login(email, password);
    if (ok && mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const MainNavScreen()),
        (_) => false,
      );
    }
  }

  Future<void> _startGoogleSignIn() async {
    if (_googleBusy || !_googleReady) return;
    setState(() {
      _googleBusy = true;
      _googleError = null;
    });
    try {
      final idToken = await ref.read(googleIdTokenProviderProvider).signIn();
      if (idToken != null) {
        await _submitGoogleToken(idToken, alreadyBusy: true);
      }
    } catch (_) {
      if (mounted) setState(() => _googleError = AppStrings.googleLoginError);
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _submitGoogleToken(
    String idToken, {
    bool alreadyBusy = false,
  }) async {
    if (_googleBusy && !alreadyBusy) return;
    if (!alreadyBusy) {
      setState(() {
        _googleBusy = true;
        _googleError = null;
      });
    }
    final ok = await ref.read(authProvider.notifier).loginWithGoogle(idToken);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const MainNavScreen()),
        (_) => false,
      );
    } else {
      final error = ref.read(authProvider).error;
      setState(() {
        _googleError = error ?? AppStrings.googleLoginError;
        _googleBusy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);
    final displayError =
        _googleError ?? authState.error ?? widget.initialMessage;
    final google = ref.watch(googleIdTokenProviderProvider);
    final emailError = authState.fieldErrors?['email']?.firstOrNull;
    final passwordError = authState.fieldErrors?['password']?.firstOrNull;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo & Header
                      const Center(child: AppLogo(size: AppLogoSize.large)),
                      const SizedBox(height: 16),
                      Text(
                        AppStrings.loginTitle,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppStrings.loginDesc,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),

                      // Pesan Galat dari Server atau Layar Pembuka
                      if (displayError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusChip,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  displayError,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Email Field
                      TextFormField(
                        key: const Key('email_field'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: AppStrings.emailLabel,
                          hintText: AppStrings.emailHint,
                          errorText: emailError,
                          prefixIcon: const Icon(Icons.email_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusButton,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return AppStrings.emailRequired;
                          }
                          if (!value.contains('@') || !value.contains('.')) {
                            return AppStrings.emailInvalid;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Password Field
                      TextFormField(
                        key: const Key('password_field'),
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: AppStrings.passwordLabel,
                          hintText: AppStrings.passwordHint,
                          errorText: passwordError,
                          prefixIcon: const Icon(Icons.lock_outlined),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusButton,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return AppStrings.passwordRequired;
                          }
                          if (value.length < 6) {
                            return AppStrings.passwordMinLength;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Tombol Masuk
                      FilledButton(
                        key: const Key('login_button'),
                        onPressed: authState.isLoading ? null : _submit,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusButton,
                            ),
                          ),
                        ),
                        child: authState.isLoading
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.tokens.primaryContrast,
                                ),
                              )
                            : const Text(
                                AppStrings.loginButton,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                      if (google.isConfigured) ...[
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                AppStrings.googleLoginSeparator,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (google.requiresRenderedButton)
                          SizedBox(
                            key: const Key('google_login_button'),
                            height: 44,
                            child: !_googleReady
                                ? const Center(
                                    child: SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  )
                                : Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      IgnorePointer(
                                        ignoring:
                                            _googleBusy || authState.isLoading,
                                        child: Opacity(
                                          opacity:
                                              _googleBusy || authState.isLoading
                                              ? 0.55
                                              : 1,
                                          child: google.buildPlatformButton(),
                                        ),
                                      ),
                                      if (_googleBusy || authState.isLoading)
                                        const Center(
                                          child: SizedBox.square(
                                            dimension: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                          )
                        else
                          OutlinedButton.icon(
                            key: const Key('google_login_button'),
                            onPressed: !_googleReady ||
                                    _googleBusy ||
                                    authState.isLoading
                                ? null
                                : _startGoogleSignIn,
                            icon: _googleBusy || authState.isLoading
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.g_mobiledata, size: 24),
                            label: const Text(AppStrings.googleLoginButton),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusButton,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
