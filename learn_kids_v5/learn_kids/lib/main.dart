import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

const cyan = Color(0xFF35E0FF);
const violet = Color(0xFF8B5CF6);
const bg = Color(0xFF050816);
const card = Color(0xFF0E1630);
const muted = Color(0xFFB7C8E6);
// Supabase Edge Functions hold the AI and service-role keys. Never put either secret in the app.
const apiBase = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://uxqrynvfbrzmudeuwdvo.supabase.co/functions/v1',
);

// Public client key only. The service-role key stays inside Supabase Edge Functions.
const supabasePublishableKey = 'sb_publishable_RUcYtbFL0jk673L_QdI98g_7VhqPlih';

const grades = ['أولى', 'تانية', 'تالتة', 'رابعة', 'خامسة', 'سادسة'];
const subjects = [
  'عربي', 'رياضيات', 'علوم', 'إنجليزي', 'دراسات اجتماعية',
  'تربية دينية', 'حاسب آلي', 'تربية فنية', 'تربية موسيقية', 'تربية رياضية',
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Progress.load();
  runApp(const LearnKidsApp());
}

class LearnKidsApp extends StatelessWidget {
  const LearnKidsApp({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData.dark(useMaterial3: true);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Learn Kids',
      theme: base.copyWith(
        scaffoldBackgroundColor: bg,
        textTheme: GoogleFonts.cairoTextTheme(base.textTheme),
        colorScheme: base.colorScheme.copyWith(primary: cyan, secondary: violet),
      ),
      builder: (c, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const RoleScreen(),
    );
  }
}

class Session {
  static String grade = 'رابعة';
}

class AiService {
  /// Sends the photo to YOUR backend, which calls the AI and returns:
  /// {"steps":[{"title":"..","text":".."}],"parent_tip":".."}
  static Future<Map<String, dynamic>> explain(
      Uint8List image, String grade, String subject,
      {String? confusedStep}) async {
    final r = await http
        .post(Uri.parse('$apiBase/explain'),
            headers: {'Content-Type': 'application/json', 'apikey': supabasePublishableKey, 'x-device-id': Progress.deviceId},
            body: jsonEncode({
              'image': base64Encode(image),
              'grade': grade,
              'subject': subject,
              'confusedStep': confusedStep,
            }))
        .timeout(const Duration(seconds: 40));
    if (r.statusCode == 402) throw NoCredits();
    if (r.statusCode != 200) throw Exception('server ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  static Future<int> balance() async {
    final r = await http.get(Uri.parse('$apiBase/balance'),
        headers: {'apikey': supabasePublishableKey, 'x-device-id': Progress.deviceId}).timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw Exception('server');
    return (jsonDecode(r.body)['credits'] as num).toInt();
  }

  static Future<int> redeem(String code) async {
    final r = await http
        .post(Uri.parse('$apiBase/redeem'),
            headers: {'Content-Type': 'application/json', 'apikey': supabasePublishableKey, 'x-device-id': Progress.deviceId},
            body: jsonEncode({'code': code}))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw Exception('bad');
    return (jsonDecode(r.body)['credits'] as num).toInt();
  }
}

class NoCredits implements Exception {}

ButtonStyle bigButton() => FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      backgroundColor: cyan,
      foregroundColor: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
    );

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});
  Widget tile(BuildContext c, String t, String s, Widget next) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => next)),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: cyan.withOpacity(.6)),
            ),
            child: Row(children: [
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text(s, style: const TextStyle(color: muted)),
              ])),
              const Icon(Icons.chevron_left, color: cyan),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Learn Kids',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: cyan)),
              const Text('تعليم الطفل · ابتدائي', style: TextStyle(color: muted)),
              const SizedBox(height: 32),
              const Text('مين هيستخدم التطبيق النهاردة؟',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 24),
              tile(context, 'أنا طفل', 'ابتدائي، من أولى لسادسة', const ChildHomeScreen()),
              tile(context, 'أنا ولي أمر', 'تقدّم ابني والأمان', const ParentScreen()),
            ]),
          ),
        ),
      );
}

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});
  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: bg, title: const Text('اختار صفك والمادة')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              for (final g in grades)
                ChoiceChip(
                  label: Text(g),
                  selected: Session.grade == g,
                  onSelected: (_) => setState(() => Session.grade = g),
                ),
            ]),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.2,
                children: [
                  for (final s in subjects)
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => ExplainScreen(subject: s))),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: violet.withOpacity(.6)),
                        ),
                        child: Text(s, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
            ),
          ]),
        ),
      );
}

class ExplainScreen extends StatefulWidget {
  final String subject;
  const ExplainScreen({super.key, required this.subject});
  @override
  State<ExplainScreen> createState() => _ExplainScreenState();
}

class _ExplainScreenState extends State<ExplainScreen> {
  Uint8List? _image;
  Map<String, dynamic>? _result;
  bool _loading = false;
  String? _error;
  bool _noCredits = false;
  int? _left;

  Future<void> _snap() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.camera, maxWidth: 1400, imageQuality: 78);
    if (!mounted) return;
    if (x == null) return;
    _image = await x.readAsBytes();
    if (!mounted) return;
    await _ask();
  }

  Future<void> _ask({String? confused}) async {
    setState(() { _loading = true; _error = null; });
    try {
      final r = await AiService.explain(_image!, Session.grade, widget.subject,
          confusedStep: confused);
      if (!mounted) return;
      setState(() {
        _result = r;
        _noCredits = false;
        _left = (r['credits_left'] as num?)?.toInt();
      });
    } catch (e) {
      if (!mounted) return;
      if (e is NoCredits) {
        setState(() => _noCredits = true);
      } else {
        setState(() => _error = 'حصلت مشكلة. جرّب تاني أو تأكد من اتصال الإنترنت.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = (_result?['steps'] as List?) ?? [];
    return Scaffold(
      appBar: AppBar(backgroundColor: bg, title: Text('${widget.subject} · ${Session.grade}')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        FilledButton(style: bigButton(), onPressed: _loading ? null : _snap,
            child: const Text('صوّر المسألة')),
        const SizedBox(height: 16),
        if (_loading) const Center(child: CircularProgressIndicator()),
        if (_error != null) Text(_error!, style: const TextStyle(color: Colors.orangeAccent)),
        if (_noCredits)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFB86B))),
            child: Column(children: [
              const Text('رصيد الشروحات خلص. اطلب من ولي أمرك يشحنه.',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              TextButton(
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const ParentScreen())),
                  child: const Text('شحن الرصيد (لولي الأمر)')),
            ]),
          ),
        if (_left != null && !_noCredits)
          Text('رصيد الشروحات: $_left', style: const TextStyle(color: muted)),
        for (final s in steps)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cyan.withOpacity(.6)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s['title']}', style: const TextStyle(color: cyan, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${s['text']}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              TextButton(
                onPressed: () => _ask(confused: '${s['title']}'),
                child: const Text('مش فاهم الخطوة دي'),
              ),
            ]),
          ),
        if (_result?['parent_tip'] != null)
          Text('لولي الأمر: ${_result!['parent_tip']}', style: const TextStyle(color: muted)),
      ]),
    );
  }
}

const supportContact = 'للحصول على كود شحن، تواصل مع مسؤول التطبيق.';

class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key});
  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  late final int _a, _b;
  bool _open = false;
  final _gate = TextEditingController();
  final _code = TextEditingController();
  int? _credits;
  String? _msg;

  @override
  void dispose() {
    _gate.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final r = Random();
    _a = 3 + r.nextInt(7);
    _b = 3 + r.nextInt(7);
  }

  void _check() {
    if (int.tryParse(_gate.text.trim()) == _a + _b) {
      setState(() { _open = true; _msg = null; });
      _refresh();
    } else {
      setState(() => _msg = 'جرّب تاني');
    }
  }

  Future<void> _refresh() async {
    try {
      final c = await AiService.balance();
      if (!mounted) return;
      setState(() => _credits = c);
    } catch (_) {
      if (!mounted) return;
      setState(() => _msg = 'مش قادر أجيب الرصيد. تأكد من النت.');
    }
  }

  Future<void> _redeem() async {
    try {
      final c = await AiService.redeem(_code.text.trim());
      if (!mounted) return;
      setState(() { _credits = c; _msg = 'تم الشحن!'; _code.clear(); });
    } catch (_) {
      if (!mounted) return;
      setState(() => _msg = 'الكود غلط أو اتستخدم قبل كده.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: bg, title: const Text('ولي الأمر')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: _open
              ? ListView(children: [
                  Text('رصيد الشروحات: ${_credits ?? '...'}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: cyan)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(labelText: 'كود الشحن', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(style: bigButton(), onPressed: _redeem, child: const Text('اشحن بالكود')),
                  if (_msg != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_msg!)),
                  const SizedBox(height: 20),
                  const Text('عشان تاخد كود:', style: TextStyle(fontWeight: FontWeight.w700)),
                  const Text(supportContact, style: TextStyle(color: muted)),
                  const SizedBox(height: 16),
                  const OutlinedButton(onPressed: null, child: Text('الشراء من المتجر (قريباً)')),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('للكبار بس', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text('$_a + $_b = ؟', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 30)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _gate,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(style: bigButton(), onPressed: _check, child: const Text('دخول')),
                  if (_msg != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_msg!)),
                ]),
        ),
      );
}

// ---------- Local progress (stars). Stored on the device only. ----------
class Progress {
  static int stars = 0;
  static String deviceId = '';
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    stars = p.getInt('stars') ?? 0;
    var id = p.getString('device');
    if (id == null) {
      final r = Random.secure();
      id = List.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
      await p.setString('device', id);
    }
    deviceId = id;
  }

  static Future<void> add(int n) async {
    stars += n;
    await (await SharedPreferences.getInstance()).setInt('stars', stars);
  }
}

class ChildHomeScreen extends StatelessWidget {
  const ChildHomeScreen({super.key});
  Widget btn(BuildContext c, String t, Widget next, {bool main = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: main
            ? FilledButton(
                style: bigButton(),
                onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => next)),
                child: Text(t))
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                    side: const BorderSide(color: violet),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => next)),
                child: Text(t)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: bg, title: const Text('أهلاً يا بطل')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('نجومك: ${Progress.stars}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFFFFB86B))),
            const SizedBox(height: 24),
            btn(context, 'تدريب سريع', const PracticeScreen(), main: true),
            btn(context, 'صوّر مسألة واتشرح (بالذكاء الاصطناعي)', const SubjectsScreen()),
            btn(context, 'جوايزي', const RewardsScreen()),
          ]),
        ),
      );
}

// ---------- Free practice: questions are generated on the phone, no server cost. ----------
class Q {
  final String text;
  final int answer;
  final List<int> options;
  Q(this.text, this.answer, this.options);
}

Q makeQ(int g, Random r) {
  late String text;
  late int ans;
  if (g >= 2 && r.nextInt(3) == 0) {
    final top = g >= 3 ? 10 : 5;
    final a = 2 + r.nextInt(top), b = 2 + r.nextInt(top);
    text = '$a × $b';
    ans = a * b;
  } else {
    final max = [10, 20, 100, 100, 1000, 1000][g];
    var a = 1 + r.nextInt(max), b = 1 + r.nextInt(max);
    if (r.nextBool()) {
      text = '$a + $b';
      ans = a + b;
    } else {
      if (b > a) { final t = a; a = b; b = t; }
      text = '$a − $b';
      ans = a - b;
    }
  }
  final opts = <int>{ans};
  while (opts.length < 4) {
    final o = ans + r.nextInt(21) - 10;
    if (o >= 0) opts.add(o);
  }
  return Q(text, ans, opts.toList()..shuffle(r));
}

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final _r = Random();
  late final List<Q> _qs;
  int _i = 0, _right = 0;
  int? _picked;

  @override
  void initState() {
    super.initState();
    final g = grades.indexOf(Session.grade).clamp(0, 5);
    _qs = List.generate(5, (_) => makeQ(g, _r));
  }

  void _next() async {
    if (_i == _qs.length - 1) {
      await Progress.add(_right);
      if (!mounted) return;
      setState(() => _i = _qs.length);
    } else {
      setState(() { _i++; _picked = null; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_i >= _qs.length) {
      return Scaffold(
        appBar: AppBar(backgroundColor: bg, title: const Text('خلصنا!')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('جبت $_right من ${_qs.length}',
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('كسبت $_right نجمة', style: const TextStyle(fontSize: 20, color: Color(0xFFFFB86B))),
            const SizedBox(height: 24),
            FilledButton(style: bigButton(), onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
          ]),
        ),
      );
    }
    final q = _qs[_i];
    return Scaffold(
      appBar: AppBar(backgroundColor: bg, title: Text('سؤال ${_i + 1} من ${_qs.length}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20)),
            child: Text('${q.text} = ؟',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2,
              children: [
                for (final o in q.options)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                          color: _picked == null
                              ? muted
                              : o == q.answer
                                  ? const Color(0xFF3DDC97)
                                  : (o == _picked ? Colors.orangeAccent : muted),
                          width: _picked != null && (o == q.answer || o == _picked) ? 2.5 : 1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: _picked != null
                        ? null
                        : () => setState(() {
                              _picked = o;
                              if (o == q.answer) _right++;
                            }),
                    child: Text('$o', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ),
          if (_picked != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _picked == q.answer ? 'برافو يا بطل!' : 'الإجابة الصح ${q.answer}. جرّب اللي بعده!',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _picked == q.answer ? const Color(0xFF3DDC97) : Colors.orangeAccent),
              ),
            ),
          FilledButton(
              style: bigButton(),
              onPressed: _picked == null ? null : _next,
              child: Text(_i == _qs.length - 1 ? 'خلّص' : 'السؤال اللي بعده')),
        ]),
      ),
    );
  }
}

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});
  static const badges = [
    ['بداية حلوة', 10],
    ['بطل الجمع', 50],
    ['نجم المدرسة', 100],
    ['أسطورة', 250],
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: bg, title: const Text('جوايزي')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Text('${Progress.stars} نجمة',
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Color(0xFFFFB86B))),
            const SizedBox(height: 20),
            for (final b in badges)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Progress.stars >= (b[1] as int) ? cyan : muted.withOpacity(.4)),
                ),
                child: Row(children: [
                  Icon(Progress.stars >= (b[1] as int) ? Icons.star : Icons.star_border,
                      color: Progress.stars >= (b[1] as int) ? const Color(0xFFFFB86B) : muted),
                  const SizedBox(width: 12),
                  Expanded(child: Text('${b[0]}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                  Text(Progress.stars >= (b[1] as int) ? 'مفتوحة' : '${b[1]} نجمة',
                      style: const TextStyle(color: muted)),
                ]),
              ),
          ]),
        ),
      );
}
