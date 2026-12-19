import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../api.dart';
import '../models.dart';
import '../submission_queue.dart';
import 'login_screen.dart';
import 'survey_screen.dart';

/// Visit plan (MOB-029..MOB-048): counters, City → Region → District → Outlet → Visit,
/// search, pending-upload badge and manual resend.
class VisitPlanScreen extends StatefulWidget {
  const VisitPlanScreen({super.key});
  @override
  State<VisitPlanScreen> createState() => _VisitPlanScreenState();
}

class _VisitPlanScreenState extends State<VisitPlanScreen> {
  VisitPlan? _plan;
  Set<int> _pending = {};
  String? _error;
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      await SubmissionQueue.instance.flush();
      final plan = await Api.instance.visitPlan();
      final pending = await SubmissionQueue.instance.pendingVisitIds();
      setState(() { _plan = plan; _pending = pending; });
    } on ApiException catch (e) {
      if (e.status == 401) return _logout();
      setState(() => _error = e.isOffline ? 'لا يوجد اتصال بالإنترنت' : e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await Api.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Future<void> _openVisit(PlanOutlet outlet, PlanVisit visit) async {
    // MOB-049: capture GPS (best effort) and stamp the visit start.
    Position? pos;
    try {
      if (await Geolocator.checkPermission() == LocationPermission.denied) await Geolocator.requestPermission();
      pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 15)));
    } catch (_) {}
    try {
      await Api.instance.startVisit(visit.visitId, pos?.latitude, pos?.longitude);
    } on ApiException catch (e) {
      if (!e.isOffline) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        return;
      }
    }
    if (!mounted) return;
    final done = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => SurveyScreen(outlet: outlet, visit: visit)));
    if (done == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = Api.instance.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('خطة الزيارات'),
        actions: [
          IconButton(tooltip: 'تحديث', icon: const Icon(Icons.refresh), onPressed: _load),
          PopupMenuButton<String>(
            onSelected: (v) => v == 'logout' ? _logout() : null,
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(user?.employeeName ?? user?.userName ?? '')),
              const PopupMenuItem(value: 'logout', child: ListTile(leading: Icon(Icons.logout), title: Text('تسجيل الخروج'))),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _plan == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                if (_error != null)
                  MaterialBanner(content: Text(_error!), leading: const Icon(Icons.cloud_off), actions: [TextButton(onPressed: _load, child: const Text('إعادة المحاولة'))]),
                if (_plan != null) _counters(cs),
                if (_pending.isNotEmpty)
                  Card(
                    color: cs.tertiaryContainer,
                    child: ListTile(
                      leading: const Icon(Icons.cloud_upload),
                      title: Text('${_pending.length} زيارة في انتظار الإرسال'),
                      trailing: TextButton(onPressed: _load, child: const Text('إرسال الآن')),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: TextField(
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'بحث عن منفذ'),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                ),
                if (_plan != null) ..._tree(),
              ]),
      ),
    );
  }

  Widget _counters(ColorScheme cs) {
    final p = _plan!;
    final done = p.total - p.remaining;
    Widget tile(String label, int value, Color color, IconData icon) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: color),
                const SizedBox(height: 6),
                Text('$value', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
        );
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          tile('إجمالي الزيارات', p.total, cs.primary, Icons.event_note),
          tile('المتبقي', p.remaining, cs.error, Icons.pending_actions),
          tile('المنفذ', done, Colors.green, Icons.task_alt),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: p.total == 0 ? 0 : done / p.total, minHeight: 8),
        ),
      ),
    ]);
  }

  List<Widget> _tree() {
    final q = _query.toLowerCase();
    bool match(PlanOutlet o) => q.isEmpty || o.outletName.toLowerCase().contains(q) || (o.outletAddress ?? '').toLowerCase().contains(q);
    final widgets = <Widget>[];
    for (final c in _plan!.cities) {
      for (final r in c.regions) {
        for (final d in r.districts) {
          // MOB-040: visits finished on the device but still queued are hidden.
          final outlets = d.outlets
              .where(match)
              .map((o) => (o, o.visits.where((v) => !_pending.contains(v.visitId)).toList()))
              .where((t) => t.$2.isNotEmpty)
              .toList();
          if (outlets.isEmpty) continue;
          widgets.add(Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text('${c.cityName} › ${r.regionName} › ${d.districtName}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary)),
          ));
          for (final (o, visits) in outlets) {
            widgets.add(Card(
              child: ExpansionTile(
                leading: CircleAvatar(child: Text('${visits.length}')),
                title: Text(o.outletName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([o.chainName, o.outletTypeName, o.outletAddress].where((s) => s != null && s.isNotEmpty && s != '---').join(' • '),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                children: [
                  for (final v in visits)
                    ListTile(
                      leading: const Icon(Icons.storefront),
                      title: Text('الزيارة رقم ${v.visitFreqNo}'),
                      subtitle: Text(DateFormat('d MMM yyyy', 'ar').format(v.assignedDate)),
                      trailing: FilledButton.tonalIcon(onPressed: () => _openVisit(o, v), icon: const Icon(Icons.play_arrow), label: const Text('بدء')),
                    ),
                ],
              ),
            ));
          }
        }
      }
    }
    if (widgets.isEmpty) {
      widgets.add(const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: Column(children: [Icon(Icons.celebration, size: 48), SizedBox(height: 8), Text('لا توجد زيارات متبقية')])),
      ));
    }
    return widgets;
  }
}
