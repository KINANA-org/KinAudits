import 'package:flutter/material.dart';
import '../api.dart';
import '../config.dart';
import '../submission_queue.dart';
import 'visit_plan_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pwd = TextEditingController();
  bool _busy = false, _hide = true;
  String? _error;

  Future<void> _submit() async {
    // MOB-021: empty user name / password is rejected locally.
    if (_user.text.trim().isEmpty || _pwd.text.trim().isEmpty) {
      setState(() => _error = 'برجاء ادخال اسم المستخدم وكلمة المرور بصورة صحيحة');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await Api.instance.login(_user.text, _pwd.text);
      SubmissionQueue.instance.start();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const VisitPlanScreen()));
    } on ApiException catch (e) {
      // MOB-028 messages
      setState(() => _error = e.needsUpdate
          ? 'برجاء الرجوع الى المسئول لتحميل احدث اصدار من التطبيق'
          : e.isOffline
              ? 'يوجد خطأ في الأتصال برجاء التأكد من اعدادات الأتصال بالأنترنت'
              : (e.status == 401 || e.status == 403) ? 'يوجد خطأ في أسم المستخدم أو كلمة المرور' : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [cs.primary, cs.tertiary])),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.fact_check, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 16),
                Text('KinAudits', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      TextField(controller: _user, decoration: const InputDecoration(labelText: 'اسم المستخدم', prefixIcon: Icon(Icons.person))),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pwd, obscureText: _hide,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _hide = !_hide)),
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: cs.error))),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('دخول'),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                // MOB-022: the app version is shown on the login screen.
                Text('الإصدار ${AppConfig.appVersion}', style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
