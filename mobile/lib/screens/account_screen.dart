import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart' hide StepState;

import '../api/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _steps = [
  ('01', 'Identity verification', 'Government ID and liveness check', '/onboarding/kyc'),
  ('02', 'Bank statement', 'Upload a recent statement for review', '/onboarding/bank-statement'),
  ('03', 'Questionnaire', 'A short compliance questionnaire', '/onboarding/questionnaire'),
  ('04', 'Link wallet', 'Connect and screen your trading wallet', '/onboarding/wallet'),
];

/// Profile, verification progress (mirrors /onboarding) and stats (mirrors /dashboard).
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.status, required this.onRefresh});
  final OnboardingStatus? status;
  final Future<void> Function() onRefresh;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  DashboardStats? _stats;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stats == null) _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final s = await AppScope.of(context).api.dashboardStats();
      if (mounted) setState(() => _stats = s);
    } catch (_) {}
  }

  Future<void> _refresh() => Future.wait([widget.onRefresh(), _loadStats()]);

  @override
  Widget build(BuildContext context) {
    final auth = ClerkAuth.of(context);
    final user = auth.user;
    final name = [user?.firstName, user?.lastName].whereType<String>().join(' ');
    final email = user?.email ?? '';
    final s = widget.status;

    return Scaffold(
      appBar: AppBar(title: const Text('ACCOUNT')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            UserAvatar(name: name.isEmpty ? email : name, url: user?.imageUrl, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name.isEmpty ? 'Member' : name,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                Text(email, style: const TextStyle(color: CB.muted)),
                const SizedBox(height: 6),
                if (s != null)
                  s.isVerified
                      ? Tag('VERIFIED MEMBER${s.memberNumber != null ? ' #${s.memberNumber}' : ''}', dark: true)
                      : const Tag('VERIFICATION PENDING'),
              ]),
            ),
          ]),
          const SizedBox(height: 24),
          if (s != null && !s.isVerified) ...[
            Text('COMPLETE YOUR VERIFICATION', style: CB.display(28)),
            const SizedBox(height: 6),
            const Text('All 4 steps must be completed before you can trade. Steps unlock sequentially.',
                style: TextStyle(color: CB.sub, height: 1.5)),
            const SizedBox(height: 14),
            for (var i = 0; i < _steps.length; i++) _stepTile(i, s.steps[i]),
            if (s.steps.every((x) => x == StepState.done))
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('All steps submitted. Compliance is reviewing your application.',
                    style: TextStyle(color: CB.purple, fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 24),
          ],
          if (_stats != null) ...[
            const SectionLabel('Your trading'),
            Row(children: [
              Expanded(child: _stat('Trades', '${_stats!.totalTrades}')),
              const SizedBox(width: 10),
              Expanded(child: _stat('Volume', inr(_stats!.totalVolumeInr, whole: true))),
              const SizedBox(width: 10),
              Expanded(
                child: _stat('Rating',
                    _stats!.avgSellerRating == null ? '—' : _stats!.avgSellerRating!.toStringAsFixed(1)),
              ),
            ]),
            const SizedBox(height: 24),
          ],
          if (s != null && (s.walletAddress != null || s.upiId != null || s.bankAccount != null)) ...[
            const SectionLabel('Linked details'),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(children: [
                  if (s.walletAddress != null)
                    KeyValue('Wallet${s.walletChain != null ? ' (${chainLabels[s.walletChain] ?? s.walletChain})' : ''}',
                        '${s.walletAddress!.substring(0, 6)}…${s.walletAddress!.substring(s.walletAddress!.length - 4)}'),
                  if (s.upiId != null) KeyValue('UPI ID', s.upiId!),
                  if (s.bankAccount != null) KeyValue('Bank account', '••••${s.bankAccount!.length > 4 ? s.bankAccount!.substring(s.bankAccount!.length - 4) : s.bankAccount!}'),
                  if (s.ifscCode != null) KeyValue('IFSC', s.ifscCode!),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => openWeb(context, '/dashboard'),
              child: const Text('Edit payment details on the web'),
            ),
            const SizedBox(height: 16),
          ],
          OutlinedButton.icon(
            onPressed: () => auth.signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => openWeb(context, '/terms'),
              child: const Text('Terms', style: TextStyle(color: CB.muted)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _stat(String k, String v) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: CB.surface, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k.toUpperCase(), style: const TextStyle(fontSize: 10.5, letterSpacing: 1.5, color: CB.faint)),
          const SizedBox(height: 4),
          FittedBox(child: Text(v, style: CB.display(26))),
        ]),
      );

  Widget _stepTile(int i, StepState st) {
    final (n, title, sub, path) = _steps[i];
    final locked = st == StepState.locked;
    final done = st == StepState.done;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: locked ? 0.45 : 1,
        child: Card(
          child: ListTile(
            onTap: st == StepState.active
                ? () async {
                    await openWeb(context, path);
                  }
                : null,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: done ? CB.lime : (locked ? CB.surface : CB.black),
              foregroundColor: done || locked ? CB.black : Colors.white,
              child: done
                  ? const Icon(Icons.check_rounded)
                  : Text(n, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(sub, style: const TextStyle(fontSize: 12.5, color: CB.muted)),
            trailing: locked
                ? const Icon(Icons.lock_outline_rounded, color: CB.faint)
                : done
                    ? null
                    : const Icon(Icons.open_in_new_rounded, size: 18),
          ),
        ),
      ),
    );
  }
}
