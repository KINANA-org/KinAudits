import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import '../api.dart';
import '../config.dart';
import '../models.dart';
import '../submission_queue.dart';

/// Questionnaire of one visit (MOB-049..MOB-117).
/// Tabs: manufacturers (+ coolers) and products (brand → product rows).
/// Each manufacturer / brand section must be saved (validated) before the visit can be finished (MOB-113/114).
class SurveyScreen extends StatefulWidget {
  final PlanOutlet outlet;
  final PlanVisit visit;
  const SurveyScreen({super.key, required this.outlet, required this.visit});
  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> {
  SurveyStructure? _s;
  String? _error;

  /// Answers by surveyQuestionId (unique across manufacturers, brands and products).
  final Map<int, Answer> _answers = {};

  /// Cooler rows per manufacturer: coolerNo = index + 1 (MOB-099).
  final Map<int, List<Map<int, Answer>>> _coolers = {};

  /// Products switched to "not available in outlet" (MOB-104).
  final Set<int> _absentProducts = {};

  final Set<int> _savedManufacturers = {}, _savedBrands = {};
  final Set<int> _invalid = {}; // surveyQuestionIds shown in error colour (MOB-092)
  final Map<int, String> _sectionErrors = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await Api.instance.survey(widget.visit.visitId);
      setState(() => _s = s);
    } on ApiException catch (e) {
      setState(() => _error = e.isOffline ? 'لا يوجد اتصال بالإنترنت' : e.message);
    }
  }

  // ------------------------------------------------------------------ validation (device copy of server rules)

  static bool _isNumericType(SurveyQuestion q) => q.typeId == QType.numeric || q.typeId == QType.pricing || q.typeId == QType.text;

  /// MOB-092/093: blank is invalid (except comments); numeric types must parse and be ≥ 0.
  bool _valid(SurveyQuestion q, Answer? a) {
    if (q.typeId == QType.comments) return true;
    if (a == null || a.value.trim().isEmpty) return false;
    if (_isNumericType(q)) {
      final n = double.tryParse(a.value.trim());
      return n != null && n >= 0;
    }
    return true;
  }

  /// Normalised answer for submission: numbers as parseFloat()+'' (MOB-093).
  Answer _normalised(SurveyQuestion q, Answer a) {
    if (!_isNumericType(q)) return a;
    final n = double.parse(a.value.trim());
    final s = n == n.roundToDouble() ? n.toInt().toString() : n.toString();
    return Answer(s, s);
  }

  bool _hasCoolers(SurveyManufacturer m) {
    final q68 = m.questions.where((q) => q.questionId == Q.hasCoolers);
    return q68.isNotEmpty && _answers[q68.first.surveyQuestionId]?.value == 'نعم';
  }

  void _saveManufacturer(SurveyManufacturer m) {
    final errors = <String>[];
    _invalid.removeAll(m.questions.map((q) => q.surveyQuestionId));
    for (final q in m.questions) {
      if (!_valid(q, _answers[q.surveyQuestionId])) _invalid.add(q.surveyQuestionId);
    }
    if (_invalid.any((id) => m.questions.any((q) => q.surveyQuestionId == id))) {
      errors.add('برجاء ملء الحقول الفارغة بشكل صحيح');
    }
    if (_hasCoolers(m)) {
      final rows = _coolers[m.manufacturerId] ?? [];
      for (final row in rows) {
        for (final q in m.coolerQuestions) {
          if (!_valid(q, row[q.surveyQuestionId])) {
            errors.add('برجاء ملء بيانات الثلاجات بشكل صحيح');
            break;
          }
        }
        double? v(int qid) {
          final q = m.coolerQuestions.where((q) => q.questionId == qid);
          return q.isEmpty ? null : double.tryParse(row[q.first.surveyQuestionId]?.value ?? '');
        }
        // MOB-100: V + E ≤ T
        final t = v(Q.coolerTotalShelves);
        if (t != null && (t - (v(Q.coolerViolatingShelves) ?? 0) < 0 || t - (v(Q.coolerViolatingShelves) ?? 0) < (v(Q.coolerEmptyShelves) ?? 0))) {
          errors.add('مجموع الأرفف المخالفة والفارغة لا يمكن أن يتجاوز إجمالي الأرفف');
        }
      }
    }
    setState(() {
      if (errors.isEmpty) {
        _savedManufacturers.add(m.manufacturerId);
        _sectionErrors.remove(m.manufacturerId);
      } else {
        _savedManufacturers.remove(m.manufacturerId);
        _sectionErrors[m.manufacturerId] = errors.toSet().join('\n');
      }
    });
    if (errors.isEmpty) _toast('تم الحفظ بنجاح');
  }

  void _saveBrand(SurveyBrand b) {
    final errors = <String>[];
    final all = [...b.questions, for (final p in b.products) if (!_absentProducts.contains(p.productId)) ...p.questions];
    _invalid.removeAll([...b.questions, for (final p in b.products) ...p.questions].map((q) => q.surveyQuestionId));
    for (final q in all) {
      if (!_valid(q, _answers[q.surveyQuestionId])) _invalid.add(q.surveyQuestionId);
    }
    if (all.any((q) => _invalid.contains(q.surveyQuestionId))) errors.add('برجاء ملء الحقول الفارغة بشكل صحيح');

    // MOB-102: "not available on shelf" ⇒ faces must be 0.
    for (final p in b.products) {
      Answer? a(int qid) {
        final q = p.questions.where((q) => q.questionId == qid);
        return q.isEmpty ? null : _answers[q.first.surveyQuestionId];
      }
      bool bad(int availQ, int facesQ) => a(availQ)?.value == 'لا' && (double.tryParse(a(facesQ)?.value ?? '0') ?? 0) > 0;
      if (bad(Q.warmShelfAvailable, Q.warmShelfFaces) || bad(Q.coldShelfAvailable, Q.coldShelfFaces)) {
        errors.add('لا يمكن ادخال قيمة اكثر من صفر في وجهات الرف اذا كان المنتج غير متاح بالرف');
      }
    }
    setState(() {
      if (errors.isEmpty) {
        _savedBrands.add(b.brandId);
        _sectionErrors.remove(-b.brandId);
      } else {
        _savedBrands.remove(b.brandId);
        _sectionErrors[-b.brandId] = errors.toSet().join('\n');
      }
    });
    if (errors.isEmpty) _toast('تم الحفظ بنجاح');
  }

  void _setAnswer(int sqid, Answer a, {int? manufacturerId, int? brandId}) {
    setState(() {
      _answers[sqid] = a;
      _invalid.remove(sqid);
      // Editing a saved section makes it unsaved again until re-validated.
      if (manufacturerId != null) _savedManufacturers.remove(manufacturerId);
      if (brandId != null) _savedBrands.remove(brandId);
    });
  }

  /// MOB-103: "لا" on shelf availability auto-fills faces with 0.
  void _productYesNo(SurveyProduct p, SurveyBrand b, SurveyQuestion q, Answer a) {
    _setAnswer(q.surveyQuestionId, a, brandId: b.brandId);
    final facesQid = q.questionId == Q.warmShelfAvailable ? Q.warmShelfFaces : q.questionId == Q.coldShelfAvailable ? Q.coldShelfFaces : null;
    if (facesQid != null && a.value == 'لا') {
      for (final f in p.questions.where((x) => x.questionId == facesQid)) {
        _answers[f.surveyQuestionId] = const Answer('0', '0');
      }
      setState(() {});
    }
  }

  /// MOB-104/105: availability switch.
  void _toggleAvailability(SurveyProduct p, SurveyBrand b, bool available) {
    setState(() {
      _savedBrands.remove(b.brandId);
      for (final q in p.questions) {
        _answers.remove(q.surveyQuestionId);
        _invalid.remove(q.surveyQuestionId);
      }
      if (available) {
        _absentProducts.remove(p.productId);
      } else {
        _absentProducts.add(p.productId);
        for (final q in p.questions) {
          if (q.questionId == Q.warmShelfAvailable || q.questionId == Q.coldShelfAvailable) _answers[q.surveyQuestionId] = const Answer('لا', 'No');
          if (q.questionId == Q.warmShelfFaces || q.questionId == Q.coldShelfFaces) _answers[q.surveyQuestionId] = const Answer('0', '0');
        }
      }
    });
  }

  bool _lockedByAbsence(SurveyProduct p, SurveyQuestion q) => _absentProducts.contains(p.productId);

  // ------------------------------------------------------------------ finish

  Future<void> _finish() async {
    final s = _s!;
    // MOB-113/114
    final missingM = s.manufacturers.where((m) => !_savedManufacturers.contains(m.manufacturerId)).map((m) => m.name).toList();
    final missingB = s.brands.where((b) => !_savedBrands.contains(b.brandId)).map((b) => '${b.segmentName} - ${b.name}').toList();
    if (missingM.isNotEmpty || missingB.isNotEmpty) {
      await _alert([
        if (missingM.isNotEmpty) 'برجاء استكمال استطلاع المصنعيين لــ :\n${missingM.join('\n')}',
        if (missingB.isNotEmpty) 'برجاء استكمال استطلاع المنتجات لــ :\n${missingB.join('\n')}',
      ].join('\n\n'));
      return;
    }

    // MOB-115: GPS is required to finish.
    Position pos;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception();
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) throw Exception();
      pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 30)));
    } catch (_) {
      await _alert('برجاء اتاحة خاصية تعريف الموقع لكي تتمكن من انهاء الزيارة');
      return;
    }

    // MOB-116
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تنويه'),
        content: const Text('الانتهاء من الزيارة؟'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لا')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('نعم'))],
      ),
    );
    if (ok != true) return;

    final payload = _buildPayload(pos.latitude, pos.longitude);
    final sent = await SubmissionQueue.instance.enqueueAndSend(widget.visit.visitId, payload);
    if (!mounted) return;
    _toast(sent ? 'تم إرسال الزيارة بنجاح' : 'تم حفظ الزيارة وسيتم إرسالها عند توفر الاتصال');
    Navigator.of(context).pop(true);
  }

  /// MOB-117 payload; brand/product answers of absent products keep only Q41/42/44/46 (MOB-104/106).
  Map<String, dynamic> _buildPayload(double lat, double lng) {
    final s = _s!;
    List<Map<String, dynamic>> answers(Iterable<SurveyQuestion> qs) => [
          for (final q in qs)
            if (_answers[q.surveyQuestionId] case final a? when _valid(q, a) || q.typeId == QType.comments)
              _normalised(q, a).toJson(q.surveyQuestionId),
        ];
    final coolers = <Map<String, dynamic>>[];
    for (final m in s.manufacturers.where(_hasCoolers)) {
      final rows = _coolers[m.manufacturerId] ?? [];
      for (var i = 0; i < rows.length; i++) {
        for (final q in m.coolerQuestions) {
          final a = rows[i][q.surveyQuestionId];
          if (a != null && _valid(q, a)) coolers.add({..._normalised(q, a).toJson(q.surveyQuestionId), 'coolerNo': i + 1});
        }
      }
    }
    return {
      'submissionId': const Uuid().v4(),
      'latitude': lat,
      'longitude': lng,
      'manufacturersAnswers': answers(s.manufacturers.expand((m) => m.questions)),
      'coolersAnswers': coolers,
      'brandsAnswers': answers(s.brands.expand((b) => b.questions)),
      'productsAnswers': answers(s.brands.expand((b) => b.products).expand((p) => p.questions)),
    };
  }

  // ------------------------------------------------------------------ UI

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _alert(String m) => showDialog(
      context: context,
      builder: (c) => AlertDialog(content: Text(m), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('حسناً'))]));

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final total = s == null ? 0 : s.manufacturers.length + s.brands.length;
    final done = _savedManufacturers.length + _savedBrands.length;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.outlet.outletName, style: const TextStyle(fontSize: 17)),
            Text('الزيارة رقم ${widget.visit.visitFreqNo}', style: Theme.of(context).textTheme.bodySmall),
          ]),
          bottom: s == null
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(52),
                  child: Column(children: [
                    LinearProgressIndicator(value: total == 0 ? 1 : done / total),
                    TabBar(tabs: [
                      Tab(text: 'المصنعين (${_savedManufacturers.length}/${s.manufacturers.length})'),
                      Tab(text: 'المنتجات (${_savedBrands.length}/${s.brands.length})'),
                    ]),
                  ]),
                ),
        ),
        body: s == null
            ? Center(child: _error == null ? const CircularProgressIndicator() : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_error!), TextButton(onPressed: () { setState(() => _error = null); _load(); }, child: const Text('إعادة المحاولة'))]))
            : TabBarView(children: [
                ListView(padding: const EdgeInsets.only(bottom: 96), children: [for (final m in s.manufacturers) _manufacturerCard(m)]),
                ListView(padding: const EdgeInsets.only(bottom: 96), children: [for (final b in s.brands) _brandCard(b)]),
              ]),
        floatingActionButton: s == null
            ? null
            : FloatingActionButton.extended(onPressed: _finish, icon: const Icon(Icons.flag), label: const Text('انهاء الزيارة')),
      ),
    );
  }

  Widget _sectionCard({required int key, required String title, String? subtitle, required bool saved, required List<Widget> children, required VoidCallback onSave}) {
    final cs = Theme.of(context).colorScheme;
    final error = _sectionErrors[key];
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: error != null ? cs.error : saved ? Colors.green : cs.outlineVariant),
      ),
      child: ExpansionTile(
        key: PageStorageKey(key),
        maintainState: true, // unsaved input survives collapsing (fixes MOB-110)
        leading: Icon(saved ? Icons.check_circle : Icons.radio_button_unchecked, color: saved ? Colors.green : error != null ? cs.error : null),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle == null ? null : Text(subtitle),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          ...children,
          if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error, style: TextStyle(color: cs.error))),
          const SizedBox(height: 8),
          Align(alignment: AlignmentDirectional.centerEnd, child: FilledButton.icon(onPressed: onSave, icon: const Icon(Icons.save), label: const Text('حفظ'))),
        ],
      ),
    );
  }

  Widget _manufacturerCard(SurveyManufacturer m) {
    final hasCoolers = _hasCoolers(m);
    final rows = _coolers.putIfAbsent(m.manufacturerId, () => [{}]);
    return _sectionCard(
      key: m.manufacturerId,
      title: m.name,
      saved: _savedManufacturers.contains(m.manufacturerId),
      onSave: () => _saveManufacturer(m),
      children: [
        for (var i = 0; i < m.questions.length; i++) ...[
          // MOB-086: separator between dependQuestionId groups
          if (i > 0 && m.questions[i].dependQuestionId != m.questions[i - 1].dependQuestionId && m.questions[i].dependQuestionId != m.questions[i - 1].questionId)
            const Divider(),
          _questionField(m.questions[i], _answers[m.questions[i].surveyQuestionId],
              (a) => _setAnswer(m.questions[i].surveyQuestionId, a, manufacturerId: m.manufacturerId)),
        ],
        if (hasCoolers && m.coolerQuestions.isNotEmpty) ...[
          const Divider(height: 24),
          Row(children: [
            const Icon(Icons.kitchen),
            const SizedBox(width: 8),
            Text('ثلاجات (${rows.length})', style: Theme.of(context).textTheme.titleSmall),
            const Spacer(),
            IconButton.filledTonal(
              tooltip: 'إضافة ثلاجة',
              icon: const Icon(Icons.add),
              onPressed: () => setState(() { rows.add({}); _savedManufacturers.remove(m.manufacturerId); }),
            ),
          ]),
          for (var c = 0; c < rows.length; c++)
            Card.outlined(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(children: [
                  Row(children: [
                    Text('ثلاجة ${c + 1}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    if (c > 0) // MOB-091: first cooler cannot be removed
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() { rows.removeAt(c); _savedManufacturers.remove(m.manufacturerId); })),
                  ]),
                  for (final q in m.coolerQuestions)
                    _questionField(q, rows[c][q.surveyQuestionId], (a) => setState(() { rows[c][q.surveyQuestionId] = a; _savedManufacturers.remove(m.manufacturerId); }),
                        maxLength: 3),
                ]),
              ),
            ),
        ],
      ],
    );
  }

  Widget _brandCard(SurveyBrand b) {
    return _sectionCard(
      key: -b.brandId,
      title: b.name,
      subtitle: b.segmentName,
      saved: _savedBrands.contains(b.brandId),
      onSave: () => _saveBrand(b),
      children: [
        for (final q in b.questions) _questionField(q, _answers[q.surveyQuestionId], (a) => _setAnswer(q.surveyQuestionId, a, brandId: b.brandId), maxLength: 5),
        for (final p in b.products)
          Card.outlined(
            margin: const EdgeInsets.symmetric(vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.productName ?? p.categoryName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${p.categoryName} • ${p.sizeDisplayText}', style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  ),
                  // MOB-104: "available in outlet" switch (default on)
                  Text(_absentProducts.contains(p.productId) ? 'غير متواجد' : 'متواجد'),
                  Switch(value: !_absentProducts.contains(p.productId), onChanged: (v) => _toggleAvailability(p, b, v)),
                ]),
                for (final q in p.questions)
                  if (!_absentProducts.contains(p.productId) || const [Q.warmShelfAvailable, Q.warmShelfFaces, Q.coldShelfAvailable, Q.coldShelfFaces].contains(q.questionId))
                    _questionField(q, _answers[q.surveyQuestionId],
                        (a) => q.typeId == QType.yesNo ? _productYesNo(p, b, q, a) : _setAnswer(q.surveyQuestionId, a, brandId: b.brandId),
                        enabled: !_lockedByAbsence(p, q), maxLength: 5),
              ]),
            ),
          ),
      ],
    );
  }

  /// Renders one question by type (MOB-076..083).
  Widget _questionField(SurveyQuestion q, Answer? a, ValueChanged<Answer> onChanged, {bool enabled = true, int maxLength = 3}) {
    final invalid = _invalid.contains(q.surveyQuestionId);
    final cs = Theme.of(context).colorScheme;
    final label = Text(q.shortText, style: TextStyle(color: invalid ? cs.error : null, fontWeight: FontWeight.w500));

    Widget field;
    switch (q.typeId) {
      case QType.yesNo:
        field = SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'نعم', label: Text('نعم'), icon: Icon(Icons.check)), ButtonSegment(value: 'لا', label: Text('لا'), icon: Icon(Icons.close))],
          emptySelectionAllowed: true,
          selected: {if (a != null && a.value.isNotEmpty) a.value},
          onSelectionChanged: enabled ? (v) => onChanged(v.isEmpty ? const Answer('', '') : v.first == 'نعم' ? const Answer('نعم', 'Yes') : const Answer('لا', 'No')) : null,
        );
      case QType.mcq:
        field = DropdownButtonFormField<int>(
          initialValue: q.choices.where((c) => c.text == a?.value).firstOrNull?.choiceId,
          isExpanded: true,
          decoration: InputDecoration(errorText: invalid ? '' : null),
          items: [for (final c in q.choices) DropdownMenuItem(value: c.choiceId, child: Text(c.text))],
          onChanged: enabled
              ? (id) {
                  final c = q.choices.firstWhere((c) => c.choiceId == id);
                  onChanged(Answer(c.text, c.textEn));
                }
              : null,
        );
      case QType.comments:
        field = _TextAnswer(
          key: ValueKey('c${q.surveyQuestionId}${a?.value}'),
          initial: a?.value ?? '', enabled: enabled, multiline: true, hint: 'ملحوظات',
          onChanged: (v) => onChanged(Answer(v, v)),
        );
      default: // numeric, pricing, text → numeric input (MOB-080..082, 093)
        field = _TextAnswer(
          key: ValueKey('n${q.surveyQuestionId}${a?.value == '0' && !enabled ? 'lock' : ''}'),
          initial: a?.value ?? '', enabled: enabled, numeric: true, invalid: invalid,
          maxLength: q.typeId == QType.text ? 60 : maxLength,
          suffix: q.typeId == QType.pricing ? '%' : null,
          onChanged: (v) => onChanged(Answer(v, v)),
        );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [label, const SizedBox(height: 4), field]),
    );
  }
}

class _TextAnswer extends StatefulWidget {
  final String initial;
  final bool enabled, numeric, multiline, invalid;
  final int? maxLength;
  final String? hint, suffix;
  final ValueChanged<String> onChanged;
  const _TextAnswer({super.key, required this.initial, required this.onChanged, this.enabled = true, this.numeric = false,
      this.multiline = false, this.invalid = false, this.maxLength, this.hint, this.suffix});
  @override
  State<_TextAnswer> createState() => _TextAnswerState();
}

class _TextAnswerState extends State<_TextAnswer> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void didUpdateWidget(covariant _TextAnswer old) {
    super.didUpdateWidget(old);
    if (widget.initial != _c.text && !widget.enabled) _c.text = widget.initial; // auto-filled / locked values
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        enabled: widget.enabled,
        maxLines: widget.multiline ? 3 : 1,
        maxLength: widget.maxLength,
        keyboardType: widget.numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.multiline,
        inputFormatters: widget.numeric ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))] : null,
        decoration: InputDecoration(hintText: widget.hint, counterText: '', suffixText: widget.suffix, errorText: widget.invalid ? '' : null),
        onChanged: widget.onChanged,
      );
}
