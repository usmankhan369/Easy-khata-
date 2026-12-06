import 'package:flutter/material.dart';
import 'utils.dart';

class TutorialLesson {
  const TutorialLesson({
    required this.id,
    required this.title,
    required this.duration,
    required this.category,
    required this.summary,
    this.isWatched = false,
  });

  final String id;
  final String title;
  final String duration;
  final String category;
  final String summary;
  final bool isWatched;
}

class OnboardingAndTutorialsScreen extends StatefulWidget {
  const OnboardingAndTutorialsScreen({
    super.key,
    required this.lessons,
    required this.onCompleteOnboarding,
    this.onPlayLesson,
    this.initialShopName = '',
    this.initialOwnerName = '',
    this.initialPhone = '',
    this.selectedLanguage = 'اردو',
    this.onChangeLanguage,
    this.onRateApp,
  });

  final List<TutorialLesson> lessons;
  final void Function({
    required String shopName,
    required String ownerName,
    required String phone,
    required String language,
  }) onCompleteOnboarding;
  final void Function(TutorialLesson lesson)? onPlayLesson;
  final String initialShopName;
  final String initialOwnerName;
  final String initialPhone;
  final String selectedLanguage;
  final ValueChanged<String>? onChangeLanguage;
  final VoidCallback? onRateApp;

  @override
  State<OnboardingAndTutorialsScreen> createState() =>
      _OnboardingAndTutorialsScreenState();
}

class _OnboardingAndTutorialsScreenState
    extends State<OnboardingAndTutorialsScreen> {
  late final TextEditingController _shopCtrl;
  late final TextEditingController _ownerCtrl;
  late final TextEditingController _phoneCtrl;
  final _formKey = GlobalKey<FormState>();

  late String _language;
  int _activeTab = 0;

  static const _languages = [
    {'code': 'اردو', 'subtitle': 'Urdu (قومی زبان)'},
    {'code': 'پشتو', 'subtitle': 'Pashto (پښتو)'},
    {'code': 'پنجابی', 'subtitle': 'Punjabi (پنجابی)'},
    {'code': 'سندھی', 'subtitle': 'Sindhi (سنڌي)'},
    {'code': 'English', 'subtitle': 'انگریزی'},
  ];

  @override
  void initState() {
    super.initState();
    _shopCtrl = TextEditingController(text: widget.initialShopName);
    _ownerCtrl = TextEditingController(text: widget.initialOwnerName);
    _phoneCtrl = TextEditingController(text: widget.initialPhone);
    _language = widget.selectedLanguage;
  }

  @override
  void didUpdateWidget(covariant OnboardingAndTutorialsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedLanguage != widget.selectedLanguage) {
      _language = widget.selectedLanguage;
    }
  }

  @override
  void dispose() {
    _shopCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _showLessonDialog(TutorialLesson lesson) async {
    widget.onPlayLesson?.call(lesson);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kKhataCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(lesson.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${lesson.category} • دورانیہ: ${lesson.duration}',
                style: const TextStyle(color: kKhataTextMuted, fontSize: 12)),
            const SizedBox(height: 10),
            Text(lesson.summary, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kKhataTintAmber,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'ویڈیو جلد دستیاب',
                style: TextStyle(
                    color: kKhataPayable, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kKhataInk),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('بند کریں'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'رہنمائی، زبان اور سیٹ اپ',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kKhataInk, Color(0xFF2D2D2D)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book_rounded,
                        color: kKhataCardBg, size: 28),
                    SizedBox(width: 10),
                    Text(
                      'آسان کھاتہ گائیڈ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'دکان کی بنیادی معلومات درج کریں اور مختصر اردو رہنمائی اسباق سے ایپ چلانا سیکھیں۔',
                  style: TextStyle(color: Colors.white70, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment<int>(
                value: 0,
                label: Text('اردو رہنمائی اسباق'),
                icon: Icon(Icons.play_circle_outline),
              ),
              ButtonSegment<int>(
                value: 1,
                label: Text('دکان سیٹ اپ و زبان'),
                icon: Icon(Icons.storefront_outlined),
              ),
            ],
            selected: {_activeTab},
            onSelectionChanged: (v) => setState(() => _activeTab = v.first),
          ),
          const SizedBox(height: 16),
          if (_activeTab == 0) ...[
            const Text(
              'مختصر سبق خلاصے',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (widget.lessons.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kKhataCardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kKhataBorder),
                ),
                child: const Center(
                  child: Text('ابھی کوئی سبق شامل نہیں'),
                ),
              )
            else
              ...widget.lessons.map((lesson) => Card(
                    elevation: 0,
                    color: kKhataCardBg,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: kKhataBorder),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 10),
                      leading: CircleAvatar(
                        radius: 25,
                        backgroundColor: lesson.isWatched
                            ? kKhataTintCream
                            : kKhataTintAmber,
                        child: Icon(
                          lesson.isWatched
                              ? Icons.check_circle_outline
                              : Icons.play_arrow_rounded,
                          color:
                              lesson.isWatched ? kKhataInk : kKhataPayable,
                          size: 28,
                        ),
                      ),
                      title: Text(
                        lesson.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${lesson.category} • دورانیہ: ${lesson.duration}\n${lesson.summary}',
                          style: const TextStyle(fontSize: 12, height: 1.4),
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => _showLessonDialog(lesson),
                    ),
                  )),
          ] else ...[
            const Text(
              'ایپ کی زبان منتخب کریں',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'نوٹ: منتخب زبان محفوظ ہو جاتی ہے، تاہم اس وقت تمام الفاظ اور متن صرف اردو میں دستیاب ہیں۔',
              style: TextStyle(color: kKhataTextMuted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kKhataBorder),
              ),
              child: Column(
                children: _languages.map((lang) {
                  final code = lang['code']!;
                  return RadioListTile<String>(
                    activeColor: kKhataInk,
                    title: Text(code,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(lang['subtitle']!),
                    value: code,
                    groupValue: _language,
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => _language = val);
                      widget.onChangeLanguage?.call(val);
                    },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'دکان کی بنیادی تفصیل (Onboarding)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _shopCtrl,
                    decoration: InputDecoration(
                      labelText: 'دکان / کاروبار کا نام',
                      hintText: 'مثلاً مدینہ جنرل اسٹور',
                      filled: true,
                      fillColor: kKhataCardBg,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'دکان کا نام درج کریں'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _ownerCtrl,
                    decoration: InputDecoration(
                      labelText: 'مالک کا نام',
                      hintText: 'مثلاً محمد عثمان',
                      filled: true,
                      fillColor: kKhataCardBg,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'مالک کا نام درج کریں'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'رابطہ نمبر (پرچی پر پرنٹ کے لیے)',
                      hintText: '03XX-XXXXXXX',
                      filled: true,
                      fillColor: kKhataCardBg,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    validator: (v) => !isValidLoosePhone(v ?? '')
                        ? 'درست فون نمبر درج کریں'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: kKhataInk,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        if (!_formKey.currentState!.validate()) return;
                        widget.onCompleteOnboarding(
                          shopName: _shopCtrl.text.trim(),
                          ownerName: _ownerCtrl.text.trim(),
                          phone: _phoneCtrl.text.trim(),
                          language: _language,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('دکان کی معلومات محفوظ کر دی گئی ہیں'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text(
                        'سیٹ اپ مکمل کریں',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
