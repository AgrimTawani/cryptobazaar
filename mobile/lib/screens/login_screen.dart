import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';

const _chip = TextStyle(
  fontWeight: FontWeight.w800,
  fontSize: 12,
  letterSpacing: 1,
  color: CB.black,
);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ClerkAuth.of(context, listen: false);
    try {
      await auth.ssoSignIn(
        context,
        clerk.Strategy.oauthGoogle,
        onError: (e) {
          if (mounted) setState(() => _error = e.message);
        },
      );
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CB.white,
      body: SafeArea(
        child: LayoutBuilder(
          // Scrolls on short screens / large font sizes instead of clipping.
          builder: (context, c) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        const BrandMark(size: 30),
                        const Spacer(),
                        const SizedBox(height: 32),
                        _hero(),
                        const SizedBox(height: 28),
                        _features(),
                        const Spacer(),
                        const SizedBox(height: 32),
                        _actions(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero() => Column(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: CB.lime,
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('INR', style: _chip),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.swap_horiz_rounded, size: 16, color: CB.black),
            ),
            Text('USDT · USDC', style: _chip),
          ],
        ),
      ),
      const SizedBox(height: 18),
      // Headline scales with the screen so it never crowds small phones.
      Text(
        "India's gated\nP2P stablecoin\nexchange".toUpperCase(),
        textAlign: TextAlign.center,
        style: CB.display(
          ((MediaQuery.sizeOf(context).width - 48).clamp(0.0, 420.0) * 0.135)
              .clamp(34.0, 52.0),
        ),
      ),
      const SizedBox(height: 14),
      const Text(
        'Every member is verified, and every trade is protected by smart-contract escrow.',
        textAlign: TextAlign.center,
        style: TextStyle(color: CB.sub, fontSize: 15, height: 1.55),
      ),
    ],
  );

  Widget _features() {
    Widget item(IconData icon, String text) => Expanded(
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: CB.black,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: CB.lime, size: 21),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: CB.ink,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        item(Icons.verified_user_outlined, 'Verified\nmembers'),
        item(Icons.lock_outline_rounded, 'Escrow\nprotected'),
        item(Icons.bolt_rounded, 'Fast INR\nsettlement'),
      ],
    );
  }

  Widget _actions() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        onPressed: _busy ? null : _google,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_busy)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: CB.muted,
                ),
              )
            else
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: CB.white,
                  shape: BoxShape.circle,
                ),
                child: const Text(
                  'G',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: CB.black,
                  ),
                ),
              ),
            const SizedBox(width: 10),
            Text(_busy ? 'Waiting for Google…' : 'Continue with Google'),
          ],
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 10),
        Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CB.red, fontSize: 13),
        ),
      ],
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: widget.onBrowse,
        child: const Text('Browse live listings'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => openWeb(context, '/terms'),
        child: const Text(
          'By continuing you agree to the Terms',
          style: TextStyle(
            color: CB.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}
