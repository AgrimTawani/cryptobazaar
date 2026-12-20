import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'theme.dart';
import 'widgets/common.dart';

class AppUpdate {
  const AppUpdate(this.version, this.downloadUrl, this.pageUrl);
  final String version;
  final Uri downloadUrl;
  final Uri pageUrl;
}

/// Compares dotted versions numerically: -1, 0 or 1.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .split(RegExp(r'[.+-]'))
      .take(3)
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 3; i++) {
    final xi = i < x.length ? x[i] : 0, yi = i < y.length ? y[i] : 0;
    if (xi != yi) return xi < yi ? -1 : 1;
  }
  return 0;
}

/// Picks the newest `mobile-vX.Y.Z` release from the GitHub releases API
/// payload, or null when it is not newer than [current].
AppUpdate? pickUpdate(List<dynamic> releases, String current) {
  AppUpdate? best;
  for (final r in releases.whereType<Map<String, dynamic>>()) {
    if (r['draft'] == true) continue;
    final tag = r['tag_name'] as String? ?? '';
    if (!tag.startsWith('mobile-v')) continue;
    final version = tag.substring('mobile-v'.length);
    if (compareVersions(version, current) <= 0) continue;
    if (best != null && compareVersions(version, best.version) <= 0) continue;
    final assets = (r['assets'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final apks = assets.where((a) => '${a['name']}'.endsWith('.apk')).toList();
    final apk =
        apks.where((a) => '${a['name']}'.contains('arm64')).firstOrNull ??
        apks.firstOrNull;
    final page = Uri.parse(
      r['html_url'] as String? ??
          'https://github.com/${AppConfig.githubRepo}/releases',
    );
    best = AppUpdate(
      version,
      apk != null ? Uri.parse(apk['browser_download_url'] as String) : page,
      page,
    );
  }
  return best;
}

Future<AppUpdate?> checkForUpdate() async {
  try {
    final res = await http
        .get(
          Uri.parse(
            'https://api.github.com/repos/${AppConfig.githubRepo}/releases?per_page=20',
          ),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    return pickUpdate(
      jsonDecode(res.body) as List<dynamic>,
      AppConfig.appVersion,
    );
  } catch (_) {
    return null; // offline / rate limited: try again next launch
  }
}

Future<void> showUpdateDialog(
  BuildContext context,
  AppUpdate u,
) => showDialog<void>(
  context: context,
  builder: (ctx) => AlertDialog(
    icon: Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(color: CB.lime, shape: BoxShape.circle),
      child: const Icon(Icons.system_update_rounded, color: CB.black),
    ),
    title: Text('VERSION ${u.version} IS OUT', textAlign: TextAlign.center),
    content: const Text(
      'Download the update and tap Install. It replaces this version and you stay signed in.',
      textAlign: TextAlign.center,
    ),
    actionsAlignment: MainAxisAlignment.center,
    actionsOverflowDirection: VerticalDirection.up,
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Later', style: TextStyle(color: CB.muted)),
      ),
      SizedBox(
        width: 160,
        child: FilledButton(
          onPressed: () {
            Navigator.pop(ctx);
            openUrl(context, u.downloadUrl);
          },
          child: const Text('Download'),
        ),
      ),
    ],
  ),
);

/// Checks once after launch and offers the update in a dialog.
class UpdatePrompt extends StatefulWidget {
  const UpdatePrompt({super.key, required this.child});
  final Widget child;

  @override
  State<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends State<UpdatePrompt> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final u = await checkForUpdate();
      if (u != null && mounted) await showUpdateDialog(context, u);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
