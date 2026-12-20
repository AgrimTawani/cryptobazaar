import 'dart:async';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'order_detail_screen.dart';

const _assets = {'All': 'All', 'USDT': 'USDT', 'USDC': 'USDC'};
const _chains = <String?, String>{
  null: 'All chains',
  'POLYGON': 'Polygon',
  'SOLANA': 'Solana',
  'TRON': 'Tron',
  'BSC': 'BNB Chain',
};

enum _Sort { newest, priceLow, priceHigh, rating }

const _sortShort = {
  _Sort.newest: 'Newest',
  _Sort.priceLow: 'Lowest price',
  _Sort.priceHigh: 'Highest price',
  _Sort.rating: 'Top rated',
};

const _sorts = {
  _Sort.newest: 'Newest',
  _Sort.priceLow: 'Price: low to high',
  _Sort.priceHigh: 'Price: high to low',
  _Sort.rating: 'Best rated',
};

/// Live listings — mirrors frontend/src/app/marketplace/page.tsx, including
/// its 10-second polling.
class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({
    super.key,
    this.standalone = false,
    this.isVerified = false,
  });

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
  String? _chain;
  bool _f2fOnly = false;
  _Sort _sort = _Sort.newest;
  Timer? _poll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_orders == null && _error == null) _load();
    _poll ??= Timer.periodic(
      const Duration(seconds: 10),
      (_) => _load(silent: true),
    );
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
    final list = (_orders ?? const <OrderRow>[]).where((o) {
      return (_asset == 'All' || o.asset == _asset) &&
          (_chain == null || o.chain == _chain) &&
          (!_f2fOnly || o.isF2F);
    }).toList();
    switch (_sort) {
      case _Sort.priceLow:
        list.sort((a, b) => a.pricePerUnit.compareTo(b.pricePerUnit));
      case _Sort.priceHigh:
        list.sort((a, b) => b.pricePerUnit.compareTo(a.pricePerUnit));
      case _Sort.rating:
        list.sort(
          (a, b) => (b.sellerAvgRating ?? 0).compareTo(a.sellerAvgRating ?? 0),
        );
      case _Sort.newest:
        break;
    }
    return list;
  }

  bool get _filtersActive => _asset != 'All' || _chain != null || _f2fOnly;

  void _clearFilters() => setState(() {
    _asset = 'All';
    _chain = null;
    _f2fOnly = false;
  });

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final items = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: widget.standalone
            ? const BrandMark(size: 26)
            : const Text('LIVE LISTINGS'),
        actions: [
          if (scope.isGuest)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                onPressed: scope.onSignInRequested,
                style: TextButton.styleFrom(
                  backgroundColor: CB.lime,
                  foregroundColor: CB.black,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Sign in'),
              ),
            ),
        ],
      ),
      floatingActionButton: widget.isVerified
          ? FloatingActionButton.extended(
              onPressed: () => openWeb(context, '/marketplace/sell'),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Sell crypto',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
      body: Column(
        children: [
          _filterBar(),
          Expanded(child: _body(items)),
        ],
      ),
    );
  }

  Widget _filterBar() => Container(
    color: CB.white,
    child: ContentWidth(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Segmented<String>(
                    options: _assets,
                    value: _asset,
                    onChanged: (v) => setState(() => _asset = v),
                  ),
                ),
                const SizedBox(width: 8),
                TogglePill(
                  label: 'F2F',
                  selected: _f2fOnly,
                  onChanged: (v) => setState(() => _f2fOnly = v),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownPill<String?>(
                    title: 'Chain',
                    options: _chains,
                    value: _chain,
                    onChanged: (v) => setState(() => _chain = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownPill<_Sort>(
                    title: 'Sort by',
                    options: _sorts,
                    shortLabels: _sortShort,
                    value: _sort,
                    onChanged: (v) => setState(() => _sort = v),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _body(List<OrderRow> items) {
    if (_orders == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _orders == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(
              children: [
                EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No listings found',
                  message: _filtersActive
                      ? 'Nothing matches these filters right now.'
                      : 'There are no open orders right now. Pull down to refresh.',
                  action: _filtersActive
                      ? SizedBox(
                          width: 180,
                          child: OutlinedButton(
                            onPressed: _clearFilters,
                            child: const Text('Clear filters'),
                          ),
                        )
                      : null,
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => ContentWidth(
                child: i == 0
                    ? Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: CB.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${items.length} open ${items.length == 1 ? 'order' : 'orders'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: CB.ink,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'Updates live',
                            style: TextStyle(color: CB.muted, fontSize: 12.5),
                          ),
                        ],
                      )
                    : _OrderCard(order: items[i - 1]),
              ),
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
    return Panel(
      padding: EdgeInsets.zero,
      onTap: () {
        if (scope.isGuest) {
          showModalBottomSheet<void>(
            context: context,
            builder: (_) => _GuestPrompt(onSignIn: scope.onSignInRequested),
          );
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderId: o.id),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Seller
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                UserAvatar(name: o.sellerName, url: o.sellerAvatar, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.sellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: CB.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Rating(
                            value: o.sellerAvgRating,
                            count: o.sellerRatingCount,
                          ),
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.bolt_rounded,
                            size: 14,
                            color: CB.muted,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            'Releases in ${releaseTime(o.sellerAvgReleaseSecs)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: CB.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (o.isMine) const Tag('YOURS', lime: true),
              ],
            ),
          ),
          const Divider(),
          // Price and amount
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PRICE / UNIT', style: CB.label),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(inr(o.pricePerUnit), style: CB.display(34)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('AVAILABLE', style: CB.label),
                    const SizedBox(height: 4),
                    Text(
                      '${qty(o.amount)} ${o.asset}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: CB.ink,
                      ),
                    ),
                    Text(
                      '≈ ${inr(o.totalValueInr, whole: true)}',
                      style: const TextStyle(color: CB.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Tags + call to action
          Container(
            color: CB.surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Tag(chainLabels[o.chain] ?? o.chain, dark: true),
                      if (o.isF2F) const Tag('F2F', lime: true),
                      for (final m in o.acceptedPaymentMethods) Tag(m),
                      if (o.partialAllowed)
                        Tag(
                          o.minTradeSize != null
                              ? 'MIN ${qty(o.minTradeSize!)}'
                              : 'PARTIAL OK',
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: o.isMine ? CB.white : CB.black,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: CB.black),
                  ),
                  child: Text(
                    o.isMine ? 'View' : 'Buy',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: o.isMine ? CB.black : CB.lime,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: CB.lime,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline_rounded, color: CB.black),
          ),
          const SizedBox(height: 14),
          Text('MEMBERS ONLY', style: CB.display(32)),
          const SizedBox(height: 8),
          const Text(
            'Sign in and complete verification to see seller details and trade.',
            textAlign: TextAlign.center,
            style: TextStyle(color: CB.sub, height: 1.5),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(context);
                onSignIn();
              },
              child: const Text('Sign in'),
            ),
          ),
        ],
      ),
    ),
  );
}
