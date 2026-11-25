import 'package:flutter/material.dart';

import '../api/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'order_detail_screen.dart';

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
      .push(MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: id)))
      .then((_) => _load());

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('MY TRADES'),
          bottom: const TabBar(
            labelColor: CB.ink,
            indicatorColor: CB.black,
            tabs: [Tab(text: 'Active'), Tab(text: 'History')],
          ),
        ),
        body: _active == null
            ? (_error != null
                ? ErrorView(message: _error!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
            : TabBarView(children: [
                _list(
                  empty: 'No active trades',
                  children: [
                    for (final o in _active!)
                      _row(
                        title: '${qty(o.amount)} ${o.asset}',
                        subtitle: '${o.isMine ? 'Selling' : 'Buying'} · ${inr(o.totalValueInr, whole: true)}',
                        status: o.status,
                        label: o.statusLabel,
                        onTap: () => _open(o.id),
                      ),
                  ],
                ),
                _list(
                  empty: 'No trades yet',
                  children: [
                    for (final a in _history!)
                      _row(
                        title: '${a.action} ${qty(a.amount)} ${a.asset}',
                        subtitle:
                            '${a.counterpartyName != null ? 'with ${a.counterpartyName} · ' : ''}${inr(a.totalValueInr, whole: true)} · ${ago(a.updatedAt)}',
                        status: a.status,
                        label: a.statusLabel,
                        onTap: () => _open(a.id),
                      ),
                  ],
                ),
              ]),
      ),
    );
  }

  Widget _list({required String empty, required List<Widget> children}) => RefreshIndicator(
        onRefresh: _load,
        child: children.isEmpty
            ? ListView(children: [
                const SizedBox(height: 120),
                Center(child: Text(empty, style: const TextStyle(color: CB.muted))),
              ])
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: children.length,
                separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
                itemBuilder: (_, i) => children[i],
              ),
      );

  Widget _row({
    required String title,
    required String subtitle,
    required String status,
    required String label,
    required VoidCallback onTap,
  }) =>
      ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(color: CB.muted, fontSize: 12.5)),
        trailing: StatusPill(status, label),
      );
}
