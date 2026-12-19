import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'api.dart';

/// Offline-first finish (MOB-118..122): every finished visit is written to
/// VISITS_RESULTS/{visitId}.json BEFORE sending, deleted only after the server accepts it,
/// and resent automatically when connectivity returns and on app start.
/// The payload carries a fixed submissionId, so a resend can never be applied twice.
class SubmissionQueue {
  SubmissionQueue._();
  static final instance = SubmissionQueue._();

  StreamSubscription? _sub;
  bool _flushing = false;

  Future<Directory> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/VISITS_RESULTS');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  void start() {
    _sub ??= Connectivity().onConnectivityChanged.listen((r) {
      if (!r.contains(ConnectivityResult.none)) flush();
    });
    flush();
  }

  /// Visit ids that are finished on the device but not yet accepted (hidden from the plan, MOB-040).
  Future<Set<int>> pendingVisitIds() async {
    final d = await _dir();
    return d.listSync().whereType<File>().map((f) => int.tryParse(f.uri.pathSegments.last.split('.').first)).whereType<int>().toSet();
  }

  /// Saves then tries to send. Returns true if the server accepted it now.
  Future<bool> enqueueAndSend(int visitId, Map<String, dynamic> payload) async {
    final f = File('${(await _dir()).path}/$visitId.json');
    await f.writeAsString(jsonEncode(payload), flush: true);
    return _sendFile(f);
  }

  Future<int> flush() async {
    if (_flushing) return 0;
    _flushing = true;
    var sent = 0;
    try {
      for (final f in (await _dir()).listSync().whereType<File>()) {
        if (await _sendFile(f)) sent++;
      }
    } finally {
      _flushing = false;
    }
    return sent;
  }

  Future<bool> _sendFile(File f) async {
    final visitId = int.parse(f.uri.pathSegments.last.split('.').first);
    try {
      await Api.instance.submit(visitId, jsonDecode(await f.readAsString()));
      await f.delete();
      return true;
    } on ApiException catch (e) {
      // Validation / ownership errors will never succeed on resend: keep the file for support but stop retrying
      // by renaming it; transport / auth errors stay queued.
      if (e.status == 400 || e.status == 403 || e.status == 404 || e.status == 409 || e.status == 422) {
        await f.rename('${f.path}.rejected');
      }
      return false;
    }
  }
}
