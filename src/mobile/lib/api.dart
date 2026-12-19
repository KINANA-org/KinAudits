import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'models.dart';

class ApiException implements Exception {
  final int status;
  final String message;
  final String? ruleId;
  ApiException(this.status, this.message, [this.ruleId]);
  bool get needsUpdate => ruleId == 'MOB-VERSION';
  bool get isOffline => status == 0;
  @override
  String toString() => message;
}

/// REST client for /api/mobile. Tokens: short-lived JWT + rotating refresh token in secure storage.
class Api {
  Api._();
  static final instance = Api._();

  final _storage = const FlutterSecureStorage();
  String? _accessToken;
  AuthUser? user;

  Uri _u(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'X-App-Version': AppConfig.appVersion,
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  Future<AuthUser> login(String userName, String password) async {
    final r = await _send(() => http.post(_u('/api/auth/mobile/login'),
        headers: _headers,
        body: jsonEncode({'userName': userName.trim(), 'password': password, 'appVersion': AppConfig.appVersion})));
    return _storeSession(r);
  }

  /// Restores the session from the stored refresh token (app restart).
  Future<bool> restore() async {
    final rt = await _storage.read(key: 'rt');
    if (rt == null) return false;
    try {
      final r = await _send(() => http.post(_u('/api/auth/refresh'), headers: _headers, body: jsonEncode({'refreshToken': rt})));
      _storeSession(r);
      return true;
    } on ApiException catch (e) {
      if (!e.isOffline) await _storage.delete(key: 'rt');
      return false;
    }
  }

  Future<void> logout() async {
    final rt = await _storage.read(key: 'rt');
    if (rt != null) {
      try {
        await http.post(_u('/api/auth/logout'), headers: _headers, body: jsonEncode({'refreshToken': rt}));
      } catch (_) {}
    }
    await _storage.delete(key: 'rt');
    _accessToken = null;
    user = null;
  }

  Future<VisitPlan> visitPlan() async => VisitPlan.fromJson(await _authed(() => http.get(_u('/api/mobile/visits'), headers: _headers)));

  Future<void> startVisit(int visitId, double? lat, double? lng) => _authed(() => http.post(
      _u('/api/mobile/visits/$visitId/start'),
      headers: _headers,
      body: jsonEncode({'latitude': lat, 'longitude': lng})));

  Future<SurveyStructure> survey(int visitId) async =>
      SurveyStructure.fromJson(await _authed(() => http.get(_u('/api/mobile/visits/$visitId/survey'), headers: _headers)));

  /// Body built by SubmissionQueue; idempotent on submissionId.
  Future<void> submit(int visitId, Map<String, dynamic> body) =>
      _authed(() => http.post(_u('/api/mobile/visits/$visitId/submit'), headers: _headers, body: jsonEncode(body)));

  // ---------------------------------------------------------------------------

  AuthUser _storeSession(dynamic r) {
    _accessToken = r['accessToken'];
    _storage.write(key: 'rt', value: r['refreshToken']);
    return user = AuthUser.fromJson(r['user']);
  }

  /// Calls [fn]; on 401 refreshes the token once and retries.
  Future<dynamic> _authed(Future<http.Response> Function() fn) async {
    try {
      return await _send(fn);
    } on ApiException catch (e) {
      if (e.status != 401 || !await restore()) rethrow;
      return _send(fn);
    }
  }

  Future<dynamic> _send(Future<http.Response> Function() fn) async {
    http.Response res;
    try {
      res = await fn().timeout(AppConfig.requestTimeout);
    } catch (_) {
      throw ApiException(0, 'offline');
    }
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final title = body is Map ? (body['title'] ?? 'Error') : 'Error';
    String msg = title;
    if (body is Map && body['errors'] is Map) {
      msg = (body['errors'] as Map).values.expand((v) => v as List).join('\n');
    }
    throw ApiException(res.statusCode, msg, body is Map ? body['ruleId'] : null);
  }
}
