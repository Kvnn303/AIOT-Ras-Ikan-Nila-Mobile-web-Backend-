import 'package:flutter/widgets.dart';

// google_sign_in_web is supplied transitively by google_sign_in.
// ignore: depend_on_referenced_packages
import 'package:google_sign_in_web/web_only.dart';

Widget buildGoogleSignInButton() => renderButton(
  configuration: GSIButtonConfiguration(
    text: GSIButtonText.signinWith,
    theme: GSIButtonTheme.outline,
    size: GSIButtonSize.large,
    shape: GSIButtonShape.rectangular,
    locale: 'id',
  ),
);
