import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart' hide StepState;

import '../api/models.dart';
import '../app_scope.dart';
import '../config.dart';
import '../theme.dart';
import '../update_check.dart';
import '../widgets/common.dart';

const _steps = [
  (
    'Identity verification',
    'Government ID and liveness check',
    '/onboarding/kyc',
  ),
  (
    'Bank statement',
    'Upload a recent statement for review',
    '/onboarding/bank-statement',
  ),
  (
    'Questionnaire',
    'A short compliance questionnaire',
    '/onboarding/questionnaire',
  ),
  (
    'Link wallet',
    'Connect and screen your trading wallet',
    '/onboarding/wallet',
  ),
];

/// Profile, verification progress (mirrors /onboarding) and stats (mirrors /dashboard).
class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.status,
    required this.onRefresh,
  });
  final OnboardingStatus? status;
  final Future<void> Function() onRefresh;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  DashboardStats? _stats;
  bool _checking = false;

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

  Future<void> _checkUpdate() async {
    setState(() => _checking = true);
    final u = await checkForUpdate();
    if (!mounted) return;
    setState(() => _checking = false);
    if (u != null) {
      await showUpdateDialog(context, u);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You're on the latest version")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ClerkAuth.of(context);
    final user = auth.user;
    final name = [
      user?.firstName,
      user?.lastName,
    ].whereType<String>().join(' ');
    final email = user?.email ?? '';
    final s = widget.status;

    return Scaffold(
      appBar: AppBar(title: const Text('ACCOUNT')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            ContentWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _profile(name, email, user?.imageUrl, s),
                  const SizedBox(height: 20),
                  if (s != null && !s.isVerified) ...[
                    _verification(s),
                    const SizedBox(height: 20),
                  ],
                  if (_stats != null) ...[
                    _statsRow(_stats!),
                    const SizedBox(height: 20),
                  ],
                  if (s != null &&
                      (s.walletAddress != null ||
                          s.upiId != null ||
                          s.bankAccount != null)) ...[
                    _linked(s),
                    const SizedBox(height: 20),
                  ],
                  _appInfo(),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CB.red,
                      side: const BorderSide(color: CB.red, width: 1.2),
                    ),
                    onPressed: () => auth.signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign out'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => openWeb(context, '/terms'),
                    child: const Text(
                      'Terms of service',
                      style: TextStyle(color: CB.muted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profile(
    String name,
    String email,
    String? image,
    OnboardingStatus? s,
  ) => Column(
    children: [
      UserAvatar(name: name.isEmpty ? email : name, url: image, size: 76),
      const SizedBox(height: 12),
      Text(
        name.isEmpty ? 'MEMBER' : name.toUpperCase(),
        textAlign: TextAlign.center,
        style: CB.display(30),
      ),
      if (email.isNotEmpty)
        Text(
          email,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CB.muted),
        ),
      const SizedBox(height: 10),
      if (s != null)
        s.isVerified
            ? Tag(
                'VERIFIED MEMBER${s.memberNumber != null ? ' #${s.memberNumber}' : ''}',
                lime: true,
              )
            : const Tag('VERIFICATION PENDING', dark: true),
    ],
  );

  Widget _verification(OnboardingStatus s) {
    final done = s.steps.where((x) => x == StepState.done).length;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'COMPLETE YOUR VERIFICATION',
            textAlign: TextAlign.center,
            style: CB.display(26),
          ),
          const SizedBox(height: 6),
          const Text(
            'Finish all 4 steps to start trading. Each step unlocks the next.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CB.sub, height: 1.45),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: done / _steps.length,
                    minHeight: 8,
                    color: CB.black,
                    backgroundColor: CB.surface,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$done of ${_steps.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: CB.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _steps.length; i++) _stepTile(i, s.steps[i]),
          if (done == _steps.length)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'All steps submitted. Compliance is reviewing your application.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CB.purple, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stepTile(int i, StepState st) {
    final (title, sub, path) = _steps[i];
    final locked = st == StepState.locked;
    final done = st == StepState.done;
    final active = st == StepState.active;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: active ? CB.limeSoft : CB.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CB.radiusSm),
          side: BorderSide(color: active ? CB.limeDark : CB.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active ? () => openWeb(context, path) : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? CB.lime : (active ? CB.black : CB.surface),
                    shape: BoxShape.circle,
                  ),
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: CB.black,
                        )
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: active ? CB.white : CB.faint,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: locked ? CB.faint : CB.ink,
                        ),
                      ),
                      Text(
                        sub,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: locked ? CB.faint : CB.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (locked)
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: CB.faint,
                  ),
                if (active)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: CB.black,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Start',
                      style: TextStyle(
                        color: CB.lime,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statsRow(DashboardStats st) {
    Widget tile(String k, String v) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: CB.white,
          borderRadius: BorderRadius.circular(CB.radiusSm),
          border: Border.all(color: CB.border),
        ),
        child: Column(
          children: [
            FittedBox(child: Text(v, style: CB.display(28))),
            const SizedBox(height: 2),
            Text(k.toUpperCase(), style: CB.label),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Your trading', center: true),
        Row(
          children: [
            tile('Trades', '${st.totalTrades}'),
            const SizedBox(width: 10),
            tile('Volume', inr(st.totalVolumeInr, whole: true)),
            const SizedBox(width: 10),
            tile(
              'Rating',
              st.avgSellerRating == null
                  ? '—'
                  : st.avgSellerRating!.toStringAsFixed(1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _linked(OnboardingStatus s) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionLabel('Linked details', center: true),
      Panel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          children: [
            if (s.walletAddress != null)
              KeyValue(
                'Wallet${s.walletChain != null ? ' · ${chainLabels[s.walletChain] ?? s.walletChain}' : ''}',
                '${s.walletAddress!.substring(0, 6)}…${s.walletAddress!.substring(s.walletAddress!.length - 4)}',
              ),
            if (s.upiId != null) KeyValue('UPI ID', s.upiId!),
            if (s.bankAccount != null)
              KeyValue(
                'Bank account',
                '••••${s.bankAccount!.length > 4 ? s.bankAccount!.substring(s.bankAccount!.length - 4) : s.bankAccount!}',
              ),
            if (s.ifscCode != null) KeyValue('IFSC', s.ifscCode!),
          ],
        ),
      ),
      TextButton(
        onPressed: () => openWeb(context, '/dashboard'),
        child: const Text('Edit payment details on the web'),
      ),
    ],
  );

  Widget _appInfo() => Panel(
    padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
    child: Row(
      children: [
        const Icon(Icons.phone_android_rounded, color: CB.ink),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'App version',
                style: TextStyle(fontWeight: FontWeight.w800, color: CB.ink),
              ),
              Text(
                'v${AppConfig.appVersion}',
                style: TextStyle(color: CB.muted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: _checking ? null : _checkUpdate,
          child: _checking
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Check for updates'),
        ),
      ],
    ),
  );
}
