import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Read-only trade room for an order: details, seller reputation, payment
/// details (buyer only), and live chat. Polls like the web page (5s order,
/// 3s chat). Escrow actions need an on-chain signature and currently hand off
/// to the website.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderDetail? _order;
  List<ChatMessage> _chat = const [];
  String? _error;
  Timer? _orderPoll, _chatPoll;
  final _chatCtrl = TextEditingController();
  bool _sending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_orderPoll == null) {
      _load();
      _orderPoll = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _load(silent: true),
      );
      _chatPoll = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _loadChat(),
      );
    }
  }

  @override
  void dispose() {
    _orderPoll?.cancel();
    _chatPoll?.cancel();
    _chatCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final o = await AppScope.of(context).api.order(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = o;
        _error = null;
      });
      if (o.chatEnabled && _chat.isEmpty) _loadChat();
    } catch (e) {
      if (mounted && !silent) setState(() => _error = '$e');
    }
  }

  Future<void> _loadChat() async {
    final o = _order;
    if (o == null || !o.chatEnabled) return;
    try {
      final msgs = await AppScope.of(context).api.chat(widget.orderId);
      if (mounted) setState(() => _chat = msgs);
    } catch (_) {
      /* transient */
    }
  }

  Future<void> _send() async {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await AppScope.of(context).api.sendChat(widget.orderId, text);
      _chatCtrl.clear();
      await _loadChat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      appBar: AppBar(
        title: Text(o?.displayId != null ? 'ORDER #${o!.displayId}' : 'ORDER'),
      ),
      body: o == null
          ? (_error != null
                ? ErrorView(message: _error!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ContentWidth(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _summary(o),
                              const SizedBox(height: 16),
                              _actionCard(o),
                              if (o.sellerUpiId != null ||
                                  o.sellerBankAccount != null) ...[
                                const SizedBox(height: 16),
                                _paymentDetails(o),
                              ],
                              const SizedBox(height: 16),
                              _seller(o),
                              if (o.chatEnabled) ...[
                                const SizedBox(height: 16),
                                _chatList(),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (o.chatEnabled) _composer(),
              ],
            ),
    );
  }

  Widget _summary(OrderDetail o) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: StatusPill(o.status, o.statusLabel)),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${qty(o.amount)} ${o.asset}', style: CB.display(46)),
          ),
          const SizedBox(height: 2),
          Text(
            '${inr(o.pricePerUnit)} per unit · ${chainLabels[o.chain] ?? o.chain}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: CB.muted),
          ),
          const SizedBox(height: 14),
          const Divider(),
          KeyValue('Price per unit', inr(o.pricePerUnit)),
          KeyValue('Total value', inr(o.totalValueInr), bold: true),
          if (o.partialAllowed)
            KeyValue(
              'Partial fills',
              o.minTradeSize != null
                  ? 'Min ${qty(o.minTradeSize!)} ${o.asset}'
                  : 'Allowed',
            ),
          KeyValue(
            'Payment methods',
            o.isF2F ? 'Face to face' : o.acceptedPaymentMethods.join(', '),
          ),
          if (o.paymentMethod != null)
            KeyValue('Chosen method', o.paymentMethod!),
          if (o.utr != null) KeyValue('UTR', o.utr!),
          if (o.buyerName != null) KeyValue('Buyer', o.buyerName!),
          if (o.paymentWindowExpiresAt != null && o.status == 'BUYER_MATCHED')
            KeyValue(
              'Pay before',
              TimeOfDay.fromDateTime(
                o.paymentWindowExpiresAt!.toLocal(),
              ).format(context),
            ),
          KeyValue(
            'Your role',
            o.viewerRole[0].toUpperCase() + o.viewerRole.substring(1),
          ),
        ],
      ),
    ),
  );

  Widget _actionCard(OrderDetail o) {
    final (title, body) = switch ((o.status, o.viewerRole)) {
      ('LISTED', 'seller') => (
        'Your listing is live',
        'You can cancel it and refund the escrow from the web app.',
      ),
      ('LISTED', _) => (
        'Buy this order',
        'Locking an order signs an escrow transaction with your wallet.',
      ),
      ('BUYER_MATCHED', 'buyer') => (
        'Make your payment',
        'Pay the seller using the details below, then mark the order as paid.',
      ),
      ('BUYER_MATCHED', 'seller') => (
        'Waiting for buyer payment',
        'You will be notified when the buyer marks the order paid.',
      ),
      ('BUYER_PAID', 'seller') => (
        'Confirm payment received',
        'Check your bank, then release the crypto from escrow.',
      ),
      ('BUYER_PAID', 'buyer') => (
        'Waiting for seller',
        'The seller is confirming your payment.',
      ),
      ('DISPUTED', _) => (
        'Dispute in progress',
        'Our team is reviewing this trade.',
      ),
      ('COMPLETED', _) => (
        'Trade completed',
        o.hasRated || !o.isParty
            ? 'This trade is complete.'
            : 'Leave a rating for your counterparty.',
      ),
      _ => ('Order ${o.statusLabel.toLowerCase()}', ''),
    };
    final needsAction =
        !['COMPLETED', 'CANCELLED'].contains(o.status) ||
        (o.status == 'COMPLETED' && o.isParty && !o.hasRated);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CB.black,
        borderRadius: BorderRadius.circular(CB.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: CB.display(26, color: CB.lime),
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFCCCCCC), height: 1.45),
            ),
          ],
          if (needsAction) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: CB.lime,
                foregroundColor: CB.black,
              ),
              onPressed: () => openWeb(context, '/marketplace/${o.id}'),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Continue in web app'),
            ),
            const SizedBox(height: 6),
            const Text(
              'Escrow actions are signed with your wallet in the web app for now.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF888888), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _paymentDetails(OrderDetail o) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Seller payment details'),
          if (o.sellerUpiId != null) _copyRow('UPI ID', o.sellerUpiId!),
          if (o.sellerBankAccount != null)
            _copyRow('Account no.', o.sellerBankAccount!),
          if (o.sellerIfsc != null) _copyRow('IFSC', o.sellerIfsc!),
        ],
      ),
    ),
  );

  Widget _copyRow(String k, String v) => Row(
    children: [
      Expanded(child: KeyValue(k, v)),
      IconButton(
        icon: const Icon(Icons.copy_rounded, size: 18),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: v));
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('$k copied')));
        },
      ),
    ],
  );

  Widget _seller(OrderDetail o) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Seller'),
          Row(
            children: [
              UserAvatar(name: o.sellerName, url: o.sellerAvatar, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.sellerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Rating(
                      value: o.sellerAvgRating,
                      count: o.sellerRatingCount,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          KeyValue('Completed trades', '${o.sellerTotalTrades}'),
          KeyValue(
            'Avg. release time',
            releaseTime(o.sellerAvgConfirmTimeSecs),
          ),
          for (final r in o.sellerReviews.take(5)) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        r.raterName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                      Rating(value: r.overallRating, count: 0),
                      const Spacer(),
                      Text(
                        ago(r.createdAt),
                        style: const TextStyle(fontSize: 12, color: CB.muted),
                      ),
                    ],
                  ),
                  if (r.comment?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(r.comment!, style: const TextStyle(color: CB.sub)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _chatList() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Trade chat'),
          if (_chat.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No messages yet', style: TextStyle(color: CB.muted)),
            ),
          for (final m in _chat) _bubble(m),
        ],
      ),
    ),
  );

  Widget _bubble(ChatMessage m) {
    if (m.type != 'TEXT') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          m.content,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: CB.muted,
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: m.mine ? CB.black : CB.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.content,
              style: TextStyle(color: m.mine ? Colors.white : CB.ink),
            ),
            const SizedBox(height: 2),
            Text(
              ago(m.createdAt),
              style: TextStyle(
                fontSize: 10.5,
                color: m.mine ? const Color(0xFF999999) : CB.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _composer() => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: const BoxDecoration(
        color: CB.white,
        border: Border(top: BorderSide(color: CB.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _chatCtrl,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(hintText: 'Message…'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: CB.black,
              fixedSize: const Size(46, 46),
            ),
            onPressed: _sending ? null : _send,
            icon: const Icon(Icons.send_rounded, color: CB.lime),
          ),
        ],
      ),
    ),
  );
}
