import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'models.dart';

typedef TokenProvider = Future<String?> Function();

class ApiException implements Exception {
  ApiException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

/// Thin client for the deployed Next.js API routes on Vercel.
///
/// Authenticated calls send the Clerk session JWT as `Authorization: Bearer`,
/// which `auth()` from `@clerk/nextjs/server` accepts the same way it accepts
/// the browser's `__session` cookie.
class ApiClient {
  ApiClient({required this.tokenProvider, http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final TokenProvider tokenProvider;
  final http.Client _http;

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await tokenProvider();
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Uri _u(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  Future<dynamic> _get(String path) async {
    final res = await _http.get(_u(path), headers: await _headers());
    return _decode(res);
  }

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final req = http.Request(method, _u(path))
      ..headers.addAll(await _headers(json: body != null));
    if (body != null) req.body = jsonEncode(body);
    final res = await http.Response.fromStream(await _http.send(req));
    return _decode(res);
  }

  dynamic _decode(http.Response res) {
    dynamic data;
    try {
      data = res.body.isEmpty ? null : jsonDecode(res.body);
    } catch (_) {
      data = null;
    }
    if (res.statusCode >= 400) {
      // Clerk middleware rewrites rejected sessions to the HTML 404 page and
      // tags the response with x-clerk-auth-status: signed-out.
      final signedOut = res.headers['x-clerk-auth-status'] == 'signed-out';
      final msg = data is Map && data['error'] != null
          ? '${data['error']}'
          : res.statusCode == 401 || signedOut
          ? 'Please sign in again.'
          : 'Request failed (${res.statusCode})';
      throw ApiException(res.statusCode, msg);
    }
    if (data == null && res.body.isNotEmpty) {
      // Clerk middleware answers unauthenticated protected routes with an HTML
      // redirect / 404 page rather than JSON.
      throw ApiException(res.statusCode, 'Unexpected response from server.');
    }
    return data;
  }

  // ── Users / onboarding ────────────────────────────────────────────────
  Future<void> syncUser() => _send('POST', '/api/users/sync');

  Future<OnboardingStatus> onboardingStatus() async =>
      OnboardingStatus.fromJson(
        await _get('/api/onboarding/status') as Map<String, dynamic>,
      );

  // ── Marketplace ──────────────────────────────────────────────────────
  Future<List<OrderRow>> listings() async =>
      ((await _get('/api/orders')) as List)
          .map((e) => OrderRow.fromJson(e as Map<String, dynamic>))
          .toList();

  Future<List<OrderRow>> myActiveOrders() async =>
      ((await _get('/api/orders?mine=true')) as List)
          .map((e) => OrderRow.fromJson(e as Map<String, dynamic>))
          .toList();

  Future<OrderDetail> order(String id) async => OrderDetail.fromJson(
    await _get('/api/orders/$id') as Map<String, dynamic>,
  );

  Future<List<ChatMessage>> chat(String id) async =>
      ((await _get('/api/orders/$id/chat')) as List)
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();

  Future<void> sendChat(String id, String content) =>
      _send('POST', '/api/orders/$id/chat', {'content': content});

  // ── Dashboard ────────────────────────────────────────────────────────
  Future<DashboardStats> dashboardStats() async => DashboardStats.fromJson(
    await _get('/api/dashboard/stats') as Map<String, dynamic>,
  );

  Future<List<ActivityItem>> tradeHistory() async {
    final data = await _get('/api/dashboard/orders') as Map<String, dynamic>;
    return (data['activity'] as List? ?? const [])
        .map((e) => ActivityItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PlatformStats> platformStats() async =>
      PlatformStats.fromJson(await _get('/api/stats') as Map<String, dynamic>);
}
