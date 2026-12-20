import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import 'account_screen.dart';
import 'marketplace_screen.dart';
import 'trades_screen.dart';

/// Signed-in shell: syncs the Clerk user into the DB (same as the web
/// onboarding page) and loads verification status, then shows the tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  OnboardingStatus? _status;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _bootstrap();
    }
  }

  Future<void> _bootstrap() async {
    final api = AppScope.of(context).api;
    try {
      await api.syncUser();
    } catch (_) {
      /* non-fatal, mirrors web */
    }
    await refreshStatus();
  }

  Future<void> refreshStatus() async {
    try {
      final s = await AppScope.of(context).api.onboardingStatus();
      if (!mounted) return;
      setState(() => _status = s);
      // Unverified members land on Account to see their verification steps.
      if (!s.isVerified && _tab == 0 && !_navigated) {
        _navigated = true;
        setState(() => _tab = 2);
      }
    } catch (_) {
      /* shown as unknown status */
    }
  }

  bool _navigated = false;

  @override
  Widget build(BuildContext context) {
    final verified = _status?.isVerified ?? false;
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          MarketplaceScreen(isVerified: verified),
          const TradesScreen(),
          AccountScreen(status: _status, onRefresh: refreshStatus),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: CB.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'Market',
            ),
            const NavigationDestination(
              icon: Icon(Icons.swap_horiz_rounded),
              label: 'My trades',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: _status != null && !verified,
                backgroundColor: CB.purple,
                smallSize: 8,
                child: const Icon(Icons.person_outline),
              ),
              selectedIcon: const Icon(Icons.person),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
