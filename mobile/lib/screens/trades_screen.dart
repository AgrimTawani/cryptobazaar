import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'order_detail_screen.dart';

enum _Tab { active, history }

/// Active trades (/api/orders?mine=true) and full history (/api/dashboard/orders).
class TradesScreen extends StatefulWidget {
  const TradesScreen({super.key});

  @override
  State<TradesScreen> createState() => _TradesScreenState();
}

class _TradesScreenState extends State<TradesScreen> {
  List<OrderRow>? _active;
  List<ActivityItem>? _history;
  String? _error;
  _Tab _tab = _Tab.active;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_active == null && _error == null) _load();
  }

  Future<void> _load() async {
    final api = AppScope.of(context).api;
    try {
      final r = await Future.wait([api.myActiveOrders(), api.tradeHistory()]);
      if (mounted) {
        setState(() {
          _active = r[0] as List<OrderRow>;
          _history = r[1] as List<ActivityItem>;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _open(String id) => Navigator.of(context)
      .push(
        MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: id)),
      )
      .then((_) => _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MY TRADES')),
      body: Column(
        children: [
          Container(
            color: CB.white,
            child: ContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Segmented<_Tab>(
                  options: {
                    _Tab.active: _active == null
                        ? 'Active'
                        : 'Active · ${_active!.length}',
                    _Tab.history: 'History',
                  },
                  value: _tab,
                  onChanged: (t) => setState(() => _tab = t),
                ),
              ),
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_active == null) {
      return _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : const Center(child: CircularProgressIndicator());
    }
    final rows = _tab == _Tab.active
        ? [
            for (final o in _active!)
              _TradeRow(
                title: '${qty(o.amount)} ${o.asset}',
                subtitle: inr(o.totalValueInr, whole: true),
                side: o.isMine ? 'SELLING' : 'BUYING',
                selling: o.isMine,
                status: o.status,
                label: o.statusLabel,
                onTap: () => _open(o.id),
              ),
          ]
        : [
            for (final a in _history!)
              _TradeRow(
                title: '${qty(a.amount)} ${a.asset}',
                subtitle: [
                  if (a.counterpartyName != null) 'with ${a.counterpartyName}',
                  inr(a.totalValueInr, whole: true),
                  ago(a.updatedAt),
                ].where((s) => s.isNotEmpty).join(' · '),
                side: a.action.toUpperCase(),
                selling: a.role == 'seller',
                status: a.status,
                label: a.statusLabel,
                onTap: () => _open(a.id),
              ),
          ];
    return RefreshIndicator(
      onRefresh: _load,
      child: rows.isEmpty
          ? ListView(
              children: [
                _tab == _Tab.active
                    ? const EmptyState(
                        icon: Icons.swap_horiz_rounded,
                        title: 'No active trades',
                        message:
                            'Orders you buy or sell show up here while they are in progress.',
                      )
                    : const EmptyState(
                        icon: Icons.history_rounded,
                        title: 'No trades yet',
                        message:
                            'Your completed and cancelled trades will be listed here.',
                      ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => ContentWidth(child: rows[i]),
            ),
    );
  }
}

class _TradeRow extends StatelessWidget {
  const _TradeRow({
    required this.title,
    required this.subtitle,
    required this.side,
    required this.selling,
    required this.status,
    required this.label,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final String side;
  final bool selling;
  final String status;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: selling ? CB.black : CB.lime,
              shape: BoxShape.circle,
            ),
            child: Icon(
              selling ? Icons.north_east_rounded : Icons.south_west_rounded,
              size: 20,
              color: selling ? CB.lime : CB.black,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(side, style: CB.label)),
                    StatusPill(status, label),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: CB.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: CB.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: CB.faint),
        ],
      ),
    );
  }
}
