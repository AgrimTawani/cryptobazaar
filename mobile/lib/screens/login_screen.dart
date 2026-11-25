import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';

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
      backgroundColor: CB.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/icon.png', width: 40, height: 40),
              ),
              const SizedBox(width: 12),
              Text('CRYPTOBAZAAR', style: CB.display(28, color: Colors.white)),
            ]),
            const Spacer(),
            Text("INDIA'S GATED\nP2P STABLECOIN\nEXCHANGE", style: CB.display(56, color: Colors.white)),
            const SizedBox(height: 16),
            const Text(
              'Trade USDT and USDC with INR. Every member is verified, and every trade is protected by smart contract escrow.',
              style: TextStyle(color: Color(0xFFBBBBBB), fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 36),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: CB.lime,
                foregroundColor: CB.black,
              ),
              onPressed: _busy ? null : _google,
              icon: _busy
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.g_mobiledata_rounded, size: 30),
              label: Text(_busy ? 'Waiting for Google…' : 'Continue with Google'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 13)),
            ],
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF555555)),
              ),
              onPressed: widget.onBrowse,
              child: const Text('Browse live listings'),
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () => openWeb(context, '/terms'),
                child: const Text('By continuing you agree to the Terms',
                    style: TextStyle(color: Color(0xFF888888), fontSize: 12.5)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
