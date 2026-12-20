import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../theme.dart';

// ── Formatting ─────────────────────────────────────────────────────────────

final _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);
final _inr0 = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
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
Future<void> openWeb(BuildContext context, String path) =>
    openUrl(context, AppConfig.webUrl(path));

Future<void> openUrl(BuildContext context, Uri url) async {
  final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not open the browser')));
  }
}

// ── Layout ─────────────────────────────────────────────────────────────────

/// Centres its child and caps the width so layouts stay tidy on wide screens.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: CB.maxWidth),
      child: child,
    ),
  );
}

/// Logo + wordmark used in app bars.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 28, this.light = false});
  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.26),
        child: Image.asset('assets/icon.png', width: size, height: size),
      ),
      SizedBox(width: size * 0.32),
      Text(
        'CRYPTOBAZAAR',
        style: CB.display(size * 0.86, color: light ? CB.white : CB.ink),
      ),
    ],
  );
}

/// White rounded panel with a hairline border.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: CB.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(CB.radius),
      side: const BorderSide(color: CB.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

// ── Controls ───────────────────────────────────────────────────────────────

/// Pill-shaped segmented control (All / USDT / USDC, Active / History).
/// Selected: black with white text. Unselected: ink text on grey track.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: CB.surface,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      children: [
        for (final e in options.entries)
          Expanded(
            child: Semantics(
              button: true,
              selected: e.key == value,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: e.key == value ? CB.black : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: e.key == value ? CB.white : CB.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Outlined pill that opens a bottom-sheet picker — the mobile "dropdown".
class DropdownPill<T> extends StatelessWidget {
  const DropdownPill({
    super.key,
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
    this.icon,
    this.shortLabels,
  });
  final String title;
  final Map<T, String> options;

  /// Optional compact labels shown on the pill itself.
  final Map<T, String>? shortLabels;
  final T value;
  final ValueChanged<T> onChanged;
  final IconData? icon;

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<T>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                title.toUpperCase(),
                textAlign: TextAlign.center,
                style: CB.display(26),
              ),
            ),
            for (final e in options.entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(
                  e.value,
                  style: TextStyle(
                    fontWeight: e.key == value
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: CB.ink,
                  ),
                ),
                trailing: e.key == value
                    ? Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: CB.lime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: CB.black,
                        ),
                      )
                    : null,
                onTap: () => Navigator.pop(ctx, e.key),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => _PillShell(
    selected: false,
    onTap: () => _pick(context),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: CB.ink),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            shortLabels?[value] ?? options[value] ?? '',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: CB.ink,
            ),
          ),
        ),
        const SizedBox(width: 2),
        const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: CB.ink),
      ],
    ),
  );
}

/// On/off pill (F2F only). Selected: black with lime text.
class TogglePill extends StatelessWidget {
  const TogglePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.icon,
  });
  final String label;
  final bool selected;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => _PillShell(
    selected: selected,
    onTap: () => onChanged(!selected),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: selected ? CB.lime : CB.ink),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? CB.lime : CB.ink,
          ),
        ),
      ],
    ),
  );
}

class _PillShell extends StatelessWidget {
  const _PillShell({
    required this.selected,
    required this.onTap,
    required this.child,
  });
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? CB.black : CB.white,
    shape: StadiumBorder(
      side: BorderSide(color: selected ? CB.black : CB.borderDark),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        child: child,
      ),
    ),
  );
}

// ── Display ────────────────────────────────────────────────────────────────

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, this.label, {super.key});
  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'LISTED' => (CB.lime, CB.black),
      'COMPLETED' => (CB.greenBg, CB.green),
      'DISPUTED' => (CB.redBg, CB.red),
      'CANCELLED' => (CB.surface, CB.muted),
      _ => (CB.purpleBg, CB.purple),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.dark = false, this.lime = false});
  final String text;
  final bool dark;
  final bool lime;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: lime ? CB.lime : (dark ? CB.black : CB.surface),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
        color: lime ? CB.black : (dark ? CB.white : CB.sub),
      ),
    ),
  );
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url, this.size = 36});
  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty || name.startsWith('•')
        ? '?'
        : name.trim()[0].toUpperCase();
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
      child: Text(
        initial,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: CB.black,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}

class Rating extends StatelessWidget {
  const Rating({super.key, required this.value, required this.count});
  final double? value;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF5A623)),
      const SizedBox(width: 2),
      Text(
        value == null ? 'New' : value!.toStringAsFixed(1),
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: CB.ink,
        ),
      ),
      if (count > 0)
        Text(
          ' ($count)',
          style: const TextStyle(fontSize: 12, color: CB.muted),
        ),
    ],
  );
}

/// Centred icon + title + message, for empty lists and errors.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: CB.limeSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 30, color: CB.black),
          ),
          const SizedBox(height: 16),
          Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: CB.display(26),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CB.sub, height: 1.5, fontSize: 14),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.cloud_off_rounded,
    title: 'Something went wrong',
    message: message,
    action: SizedBox(
      width: 180,
      child: OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
    ),
  );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.center = false});
  final String text;
  final bool center;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text.toUpperCase(),
      textAlign: center ? TextAlign.center : TextAlign.start,
      style: CB.label.copyWith(fontSize: 11.5, letterSpacing: 2),
    ),
  );
}

class KeyValue extends StatelessWidget {
  const KeyValue(this.k, this.v, {super.key, this.bold = false});
  final String k;
  final String v;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k, style: const TextStyle(color: CB.muted, fontSize: 13.5)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            v,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 14,
              color: CB.ink,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
