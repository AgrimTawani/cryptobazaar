import 'dart:async';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'order_detail_screen.dart';

const _assetFilters = ['All', 'USDT', 'USDC'];
const _chainFilters = {
  'All Chains': null,
  'Polygon': 'POLYGON',
  'Solana': 'SOLANA',
  'Tron': 'TRON',
  'BNB': 'BSC',
};

enum _Sort { newest, priceLow, priceHigh, rating }

/// Live listings — mirrors frontend/src/app/marketplace/page.tsx, including
/// its 10-second polling.
class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key, this.standalone = false, this.isVerified = false});

  /// True when shown to a guest without the bottom navigation shell.
  final bool standalone;
  final bool isVerified;

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  List<OrderRow>? _orders;
  String? _error;
  String _asset = 'All';
  String _chain = 'All Chains';
  bool _f2fOnly = false;
  _Sort _sort = _Sort.newest;
  Timer? _poll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_orders == null && _error == null) _load();
    _poll ??= Timer.periodic(const Duration(seconds: 10), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final data = await AppScope.of(context).api.listings();
      if (mounted) {
        setState(() {
          _orders = data;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && !silent) setState(() => _error = '$e');
    }
  }

  List<OrderRow> get _filtered {
    final chainCode = _chainFilters[_chain];
    final list = (_orders ?? const <OrderRow>[]).where((o) {
      return (_asset == 'All' || o.asset == _asset) &&
          (chainCode == null || o.chain == chainCode) &&
          (!_f2fOnly || o.isF2F);
    }).toList();
    switch (_sort) {
      case _Sort.priceLow:
        list.sort((a, b) => a.pricePerUnit.compareTo(b.pricePerUnit));
      case _Sort.priceHigh:
        list.sort((a, b) => b.pricePerUnit.compareTo(a.pricePerUnit));
      case _Sort.rating:
        list.sort((a, b) => (b.sellerAvgRating ?? 0).compareTo(a.sellerAvgRating ?? 0));
      case _Sort.newest:
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final items = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('LIVE LISTINGS'),
        actions: [
          PopupMenuButton<_Sort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.swap_vert_rounded),
            initialValue: _sort,
            onSelected: (s) => setState(() => _sort = s),
            itemBuilder: (_) => const [
              PopupMenuItem(value: _Sort.newest, child: Text('Newest')),
              PopupMenuItem(value: _Sort.priceLow, child: Text('Price: low to high')),
              PopupMenuItem(value: _Sort.priceHigh, child: Text('Price: high to low')),
              PopupMenuItem(value: _Sort.rating, child: Text('Seller rating')),
            ],
          ),
          if (scope.isGuest)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                onPressed: scope.onSignInRequested,
                style: TextButton.styleFrom(
                    backgroundColor: CB.lime, foregroundColor: CB.black),
                child: const Text('Sign in', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
      floatingActionButton: widget.isVerified
          ? FloatingActionButton.extended(
              backgroundColor: CB.lime,
              foregroundColor: CB.black,
              onPressed: () => openWeb(context, '/marketplace/sell'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Sell', style: TextStyle(fontWeight: FontWeight.w800)),
            )
          : null,
      body: Column(children: [
        _filters(),
        const Divider(),
        Expanded(
          child: _orders == null && _error == null
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _orders == null
                  ? ErrorView(message: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: items.isEmpty
                          ? ListView(children: const [
                              SizedBox(height: 120),
                              Center(child: Text('No listings match these filters',
                                  style: TextStyle(color: CB.muted))),
                            ])
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                              itemCount: items.length + 1,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, i) => i == 0
                                  ? Text('${items.length} active orders · INR ⇄ USDT / USDC',
                                      style: const TextStyle(color: CB.muted, fontSize: 13))
                                  : _OrderCard(order: items[i - 1]),
                            ),
                    ),
        ),
      ]),
    );
  }

  Widget _filters() {
    Widget chip(String label, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(label: Text(label), selected: sel, onSelected: (_) => onTap()),
        );
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          for (final a in _assetFilters) chip(a, _asset == a, () => setState(() => _asset = a)),
          chip('F2F', _f2fOnly, () => setState(() => _f2fOnly = !_f2fOnly)),
          const VerticalDivider(width: 16),
          for (final c in _chainFilters.keys)
            chip(c, _chain == c, () => setState(() => _chain = c)),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final OrderRow order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final scope = AppScope.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (scope.isGuest) {
            showModalBottomSheet<void>(
              context: context,
              builder: (_) => _GuestPrompt(onSignIn: scope.onSignInRequested),
            );
            return;
          }
          Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderId: o.id),
          ));
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              UserAvatar(name: o.sellerName, url: o.sellerAvatar, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.sellerName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                  const SizedBox(height: 2),
                  Row(children: [
                    Rating(value: o.sellerAvgRating, count: o.sellerRatingCount),
                    const SizedBox(width: 10),
                    const Icon(Icons.bolt_rounded, size: 14, color: CB.muted),
                    Text(releaseTime(o.sellerAvgReleaseSecs),
                        style: const TextStyle(fontSize: 12, color: CB.muted)),
                  ]),
                ]),
              ),
              if (o.isMine) const Tag('YOUR ORDER', dark: true),
            ]),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('PRICE', style: TextStyle(fontSize: 10.5, letterSpacing: 1.5, color: CB.faint)),
                  Text(inr(o.pricePerUnit), style: CB.display(30)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${qty(o.amount)} ${o.asset}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text(inr(o.totalValueInr, whole: true),
                    style: const TextStyle(color: CB.muted, fontSize: 12.5)),
              ]),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Tag(chainLabels[o.chain] ?? o.chain),
              for (final m in o.acceptedPaymentMethods) Tag(m),
              if (o.isF2F) const Tag('F2F', dark: true),
              if (o.partialAllowed)
                Tag(o.minTradeSize != null ? 'MIN ${qty(o.minTradeSize!)}' : 'PARTIAL OK'),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _GuestPrompt extends StatelessWidget {
  const _GuestPrompt({required this.onSignIn});
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('MEMBERS ONLY', style: CB.display(30)),
            const SizedBox(height: 8),
            const Text(
              'Sign in and complete verification to see seller details and trade.',
              style: TextStyle(color: CB.sub, height: 1.5),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                onSignIn();
              },
              child: const Text('Sign in'),
            ),
          ]),
        ),
      );
}
