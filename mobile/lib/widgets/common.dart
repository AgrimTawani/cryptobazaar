import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../theme.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
final _inr0 = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
final _num = NumberFormat.decimalPattern('en_IN');

String inr(double v, {bool whole = false}) => (whole ? _inr0 : _inr).format(v);
String qty(double v) => _num.format(double.parse(v.toStringAsFixed(2)));

String releaseTime(int? secs) {
  if (secs == null) return '—';
  if (secs < 60) return '${secs}s';
  if (secs < 3600) return '${(secs / 60).round()} min';
  return '${(secs / 3600).toStringAsFixed(1)} h';
}

String ago(DateTime? t) {
  if (t == null) return '';
  final d = DateTime.now().difference(t.toLocal());
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes}m ago';
  if (d.inDays < 1) return '${d.inHours}h ago';
  if (d.inDays < 30) return '${d.inDays}d ago';
  return DateFormat('d MMM yyyy').format(t.toLocal());
}

/// Opens a page of the website (flows that still need the web wallet / KYC SDK).
Future<void> openWeb(BuildContext context, String path) async {
  final ok = await launchUrl(AppConfig.webUrl(path), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Could not open the browser')));
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, this.label, {super.key});
  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'LISTED' => (CB.lime, CB.black),
      'COMPLETED' => (const Color(0xFFE6F4EA), CB.green),
      'DISPUTED' => (const Color(0xFFFCE8E6), CB.red),
      'CANCELLED' => (CB.surface, CB.muted),
      _ => (CB.purpleBg, CB.purple),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.dark = false});
  final String text;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: dark ? CB.black : CB.surface,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                color: dark ? Colors.white : CB.sub)),
      );
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url, this.size = 36});
  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty || name.startsWith('•') ? '?' : name.trim()[0].toUpperCase();
    final u = url;
    final full = u == null
        ? null
        : u.startsWith('http')
            ? u
            : '${AppConfig.apiBaseUrl}${u.startsWith('/') ? '' : '/'}$u';
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: CB.lime,
      foregroundImage: full == null ? null : NetworkImage(full),
      child: Text(initial,
          style: TextStyle(
              fontWeight: FontWeight.w800, color: CB.black, fontSize: size * 0.42)),
    );
  }
}

class Rating extends StatelessWidget {
  const Rating({super.key, required this.value, required this.count});
  final double? value;
  final int count;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF5A623)),
        const SizedBox(width: 2),
        Text(value == null ? 'New' : value!.toStringAsFixed(1),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        if (count > 0)
          Text(' ($count)', style: const TextStyle(fontSize: 12, color: CB.muted)),
      ]);
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 40, color: CB.faint),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: CB.sub)),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            ),
          ]),
        ),
      );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text.toUpperCase(),
            style: const TextStyle(
                fontSize: 11.5, letterSpacing: 2, color: CB.faint, fontWeight: FontWeight.w600)),
      );
}

class KeyValue extends StatelessWidget {
  const KeyValue(this.k, this.v, {super.key, this.bold = false});
  final String k;
  final String v;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(k, style: const TextStyle(color: CB.muted, fontSize: 13.5))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(v,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ),
        ]),
      );
}
