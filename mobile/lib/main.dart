import 'package:app_links/app_links.dart';
import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api_client.dart';
import 'app_scope.dart';
import 'config.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/marketplace_screen.dart';
import 'theme.dart';
import 'update_check.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: CB.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const CryptoBazaarApp());
}

class CryptoBazaarApp extends StatelessWidget {
  const CryptoBazaarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ClerkAuth(
      config: ClerkAuthConfig(
        publishableKey: AppConfig.clerkPublishableKey,
        // Google refuses OAuth inside embedded WebViews, so sign-in runs in the
        // system browser and Clerk redirects back via this deep link.
        redirectionGenerator: (_, _) => Uri.parse(AppConfig.oauthRedirectUri),
        deepLinkStream: AppLinks().uriLinkStream,
      ),
      child: MaterialApp(
        title: 'CryptoBazaar',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // The brand is light-only; ignore the phone's dark mode.
        themeMode: ThemeMode.light,
        home: const ClerkErrorListener(child: UpdatePrompt(child: AuthGate())),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _guest = false;
  ApiClient? _signedInApi;
  ApiClient? _guestApi;

  @override
  Widget build(BuildContext context) {
    return ClerkAuthBuilder(
      signedInBuilder: (context, auth) {
        _signedInApi ??= ApiClient(tokenProvider: () => _token(auth));
        return AppScope(
          api: _signedInApi!,
          isGuest: false,
          onSignInRequested: () {},
          child: const HomeShell(),
        );
      },
      signedOutBuilder: (context, auth) {
        _signedInApi = null;
        if (!_guest) {
          return LoginScreen(onBrowse: () => setState(() => _guest = true));
        }
        _guestApi ??= ApiClient(tokenProvider: () async => null);
        return AppScope(
          api: _guestApi!,
          isGuest: true,
          onSignInRequested: () => setState(() => _guest = false),
          child: const MarketplaceScreen(standalone: true),
        );
      },
    );
  }

  static Future<String?> _token(ClerkAuthState auth) async {
    if (!auth.isSignedIn) return null;
    try {
      final clerk.SessionToken t = await auth.sessionToken();
      return t.jwt;
    } catch (_) {
      return null;
    }
  }
}
