import 'package:flutter/material.dart';
import 'utils.dart';

class ExtraToolsScreen extends StatefulWidget {
  const ExtraToolsScreen({
    super.key,
    required this.deletedItems,
    required this.onRestoreDeletedItem,
    required this.onPermanentDelete,
    required this.auditLogs,
    required this.onSaveInstallmentPlan,
    required this.onSaveVoiceEntry,
    this.customerNames = const [],
    this.seasonalMode = 'عام',
    this.onChangeSeasonalMode,
    this.largeTextMode = false,
    this.onToggleLargeTextMode,
  });

  final List<DeletedRecordItem> deletedItems;
  final void Function(String id) onRestoreDeletedItem;
  final void Function(String id) onPermanentDelete;
  final List<AuditLogEntry> auditLogs;
  final void Function(InstallmentPlanItem plan) onSaveInstallmentPlan;
  final void Function({
    required String customerName,
    required num amount,
    required bool isCredit,
    required String transcript,
  }) onSaveVoiceEntry;
  final List<String> customerNames;
  final String seasonalMode;
  final ValueChanged<String>? onChangeSeasonalMode;
  final bool largeTextMode;
  final ValueChanged<bool>? onToggleLargeTextMode;

  @override
  State<ExtraToolsScreen> createState() => _ExtraToolsScreenState();
}

class DeletedRecordItem {
  const DeletedRecordItem({
    required this.id,
    required this.title,
    required this.amountText,
    required this.deletedDate,
    required this.typeLabel,
  });

  final String id;
  final String title;
  final String amountText;
  final String deletedDate;
  final String typeLabel;
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.actionTitle,
    required this.actorName,
    required this.timestamp,
    required this.detail,
  });

  final String id;
  final String actionTitle;
  final String actorName;
  final String timestamp;
  final String detail;
}

class InstallmentPlanItem {
  const InstallmentPlanItem({
    required this.id,
    required this.customerName,
    required this.totalAmount,
    required this.downPayment,
    required this.installmentCount,
    required this.frequencyLabel,
    required this.startDate,
  });

  final String id;
  final String customerName;
  final num totalAmount;
  final num downPayment;
  final int installmentCount;
  final String frequencyLabel;
  final String startDate;

  num get remainingAmount => totalAmount - downPayment;
  num get perInstallment =>
      installmentCount > 0 ? remainingAmount / installmentCount : 0;
}

class _ExtraToolsScreenState extends State<ExtraToolsScreen> {
  late String _seasonalMode;
  late bool _largeText;

  @override
  void initState() {
    super.initState();
    _seasonalMode = widget.seasonalMode;
    _largeText = widget.largeTextMode;
  }

  @override
  void didUpdateWidget(covariant ExtraToolsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seasonalMode != widget.seasonalMode) {
      _seasonalMode = widget.seasonalMode;
    }
    if (oldWidget.largeTextMode != widget.largeTextMode) {
      _largeText = widget.largeTextMode;
    }
  }

  void _parseSentenceIntoFields(
    String sentence,
    TextEditingController nameCtrl,
    TextEditingController amountCtrl,
    void Function(bool credit) setCredit,
  ) {
    final normalized = normalizeKhataDigits(sentence).trim();
    if (normalized.isEmpty) return;

    final lower = normalized.toLowerCase();
    final creditKeywords = ['وصول', 'جمع', 'واپس ملا', 'واپس ملے', 'ملا', 'ملے', 'دیا مجھے'];
    final hasCredit = creditKeywords.any((k) => lower.contains(k));
    setCredit(hasCredit);

    final numMatch = RegExp(r'([0-9]+(?:\.[0-9]+)?)').firstMatch(normalized);
    if (numMatch != null) {
      final n = parseKhataNumber(numMatch.group(1));
      if (n != null && n > 0) {
        amountCtrl.text = formatKhataQty(n);
      }
    }

    for (final candidate in widget.customerNames) {
      if (candidate.trim().isNotEmpty && normalized.contains(candidate.trim())) {
        nameCtrl.text = candidate.trim();
        return;
      }
    }

    final patternMatch =
        RegExp(r'^(.+?)\s+(?:کو|سے)\b').firstMatch(normalized);
    if (patternMatch != null) {
      final extracted = patternMatch.group(1)!.trim();
      if (extracted.isNotEmpty) {
        nameCtrl.text = extracted;
      }
    }
  }

  Future<void> _openVoiceEntrySheet() async {
    final formKey = GlobalKey<FormState>();
    final customerCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final voiceTextCtrl = TextEditingController();
    bool isCredit = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: kKhataCreamBg,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'بول کر اندراج کریں (Voice / Smart Text)',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'موبائل کی بورڈ کے بلٹ اِن وائس ٹائپنگ (مائیک) بٹن سے بولیں، جیسے "احمد کو 2000 ادھار دیے" یا "بلال سے 1500 وصول" — تفصیل خودکار بھر جائے گی۔',
                          style: TextStyle(
                              color: kKhataTextMuted, fontSize: 12, height: 1.4),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: voiceTextCtrl,
                          onChanged: (val) => _parseSentenceIntoFields(
                            val,
                            customerCtrl,
                            amountCtrl,
                            (c) => setModalState(() => isCredit = c),
                          ),
                          decoration: InputDecoration(
                            labelText: 'بولا یا لکھا گیا جملہ',
                            hintText: 'مثلاً احمد کو 2000 ادھار دیے',
                            prefixIcon: const Icon(Icons.keyboard_voice_outlined),
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('ادھار / دیا'),
                              icon: Icon(Icons.north_east),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('وصولی'),
                              icon: Icon(Icons.south_west),
                            ),
                          ],
                          selected: {isCredit},
                          onSelectionChanged: (v) =>
                              setModalState(() => isCredit = v.first),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: customerCtrl,
                          decoration: InputDecoration(
                            labelText: 'گاہک کا نام',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'نام درج کریں'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: 'رقم',
                            prefixText: 'Rs ',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          validator: (v) {
                            final n = parseKhataNumber(v);
                            if (n == null || n <= 0) {
                              return 'درست رقم درج کریں';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: kKhataInk,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () {
                              if (!formKey.currentState!.validate()) return;
                              final nameVal = customerCtrl.text.trim();
                              if (widget.customerNames.isNotEmpty &&
                                  !widget.customerNames.any((cn) =>
                                      cn.trim().toLowerCase() ==
                                      nameVal.toLowerCase())) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'گاہک "$nameVal" فہرست میں نہیں ملا؛ پہلے گاہک شامل کریں'),
                                  ),
                                );
                                return;
                              }
                              widget.onSaveVoiceEntry(
                                customerName: nameVal,
                                amount: parseKhataNumber(amountCtrl.text) ?? 0,
                                isCredit: isCredit,
                                transcript: voiceTextCtrl.text.trim(),
                              );
                              setState(() {});
                              Navigator.of(sheetCtx).pop();
                            },
                            icon: const Icon(Icons.check),
                            label: const Text('کھاتہ میں محفوظ کریں',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 500), () {
      customerCtrl.dispose();
      amountCtrl.dispose();
      voiceTextCtrl.dispose();
    });
  }

  Future<void> _openInstallmentSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final downCtrl = TextEditingController(text: '0');
    final countCtrl = TextEditingController(text: '3');
    String freq = 'ماہانہ';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final total = parseKhataNumber(totalCtrl.text) ?? 0;
            final down = parseKhataNumber(downCtrl.text) ?? 0;
            final count = parseKhataNumber(countCtrl.text)?.toInt() ?? 1;
            final each = count > 0 && total >= down && down >= 0
                ? (total - down) / count
                : 0;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: kKhataCreamBg,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'قسطوں کا شیڈول (Installment Plan)',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: nameCtrl,
                          decoration: InputDecoration(
                            labelText: 'گاہک کا نام',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'نام درج کریں'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: totalCtrl,
                                onChanged: (_) => setModalState(() {}),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                  labelText: 'کل رقم',
                                  prefixText: 'Rs ',
                                  filled: true,
                                  fillColor: kKhataCardBg,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                                validator: (v) {
                                  final n = parseKhataNumber(v);
                                  if (n == null || n <= 0) {
                                    return 'رقم لکھیں';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: downCtrl,
                                onChanged: (_) => setModalState(() {}),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                  labelText: 'پیشگی / ایڈوانس',
                                  prefixText: 'Rs ',
                                  filled: true,
                                  fillColor: kKhataCardBg,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                                validator: (v) {
                                  final d = parseKhataNumber(v);
                                  final t = parseKhataNumber(totalCtrl.text);
                                  if (d == null || d < 0) {
                                    return 'درست رقم لکھیں';
                                  }
                                  if (t != null && d > t) {
                                    return 'پیشگی کل رقم سے زیادہ نہ ہو';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: countCtrl,
                                onChanged: (_) => setModalState(() {}),
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'کل اقساط',
                                  filled: true,
                                  fillColor: kKhataCardBg,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                                validator: (v) {
                                  final n = parseKhataNumber(v)?.toInt();
                                  if (n == null || n <= 0) {
                                    return 'تعداد لکھیں';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: freq,
                                decoration: InputDecoration(
                                  labelText: 'وقفہ',
                                  filled: true,
                                  fillColor: kKhataCardBg,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'ہفتہ وار', child: Text('ہفتہ وار')),
                                  DropdownMenuItem(
                                      value: 'ماہانہ', child: Text('ماہانہ')),
                                  DropdownMenuItem(
                                      value: 'فصلی / ششماہی',
                                      child: Text('فصلی / ششماہی')),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setModalState(() => freq = v);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: kKhataTintCream,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('فی قسط رقم:',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                formatKhataMoney(each),
                                style: const TextStyle(
                                    color: kKhataInk,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: kKhataInk,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () {
                              if (!formKey.currentState!.validate()) return;
                              final now = DateTime.now();
                              final tVal = parseKhataNumber(totalCtrl.text) ?? 0;
                              final dVal = parseKhataNumber(downCtrl.text) ?? 0;
                              final cVal =
                                  parseKhataNumber(countCtrl.text)?.toInt() ?? 1;
                              widget.onSaveInstallmentPlan(
                                InstallmentPlanItem(
                                  id: now.millisecondsSinceEpoch.toString(),
                                  customerName: nameCtrl.text.trim(),
                                  totalAmount: tVal,
                                  downPayment: dVal,
                                  installmentCount: cVal,
                                  frequencyLabel: freq,
                                  startDate: formatIsoDate(now),
                                ),
                              );
                              setState(() {});
                              Navigator.of(sheetCtx).pop();
                            },
                            icon: const Icon(Icons.event_repeat),
                            label: const Text('قسط پلان محفوظ کریں',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 500), () {
      nameCtrl.dispose();
      totalCtrl.dispose();
      downCtrl.dispose();
      countCtrl.dispose();
    });
  }

  void _openRecycleBinSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          color: kKhataCreamBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'ری سائیکل بن (حذف شدہ ریکارڈ)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (widget.deletedItems.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('ری سائیکل بن خالی ہے',
                      style: TextStyle(color: kKhataTextMuted)),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.deletedItems.length,
                  itemBuilder: (_, i) {
                    final item = widget.deletedItems[i];
                    return Card(
                      elevation: 0,
                      color: kKhataCardBg,
                      child: ListTile(
                        title: Text(item.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${item.typeLabel} • ${item.amountText} • ${item.deletedDate}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'بحال کریں',
                              onPressed: () {
                                widget.onRestoreDeletedItem(item.id);
                                setState(() {});
                                Navigator.of(ctx).pop();
                              },
                              icon: const Icon(Icons.restore, color: kKhataInk),
                            ),
                            IconButton(
                              tooltip: 'ہمیشہ کے لیے ختم کریں',
                              onPressed: () {
                                widget.onPermanentDelete(item.id);
                                setState(() {});
                                Navigator.of(ctx).pop();
                              },
                              icon: const Icon(Icons.delete_forever_outlined,
                                  color: kKhataPayable),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openAuditLogSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          color: kKhataCreamBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'آڈٹ ہسٹری (تبدیلیوں کا ریکارڈ)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (widget.auditLogs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('ابھی کوئی تبدیلی ریکارڈ نہیں ہوئی',
                      style: TextStyle(color: kKhataTextMuted)),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.auditLogs.length,
                  itemBuilder: (_, i) {
                    final log = widget.auditLogs[i];
                    return Card(
                      elevation: 0,
                      color: kKhataCardBg,
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: kKhataTintCream,
                          child: Icon(Icons.history, color: kKhataInk),
                        ),
                        title: Text(log.actionTitle,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${log.actorName} • ${log.timestamp}\n${log.detail}',
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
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
          'اضافی سہولیات (Extra Tools)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'سمارٹ کھاتہ ٹولز',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _ToolTile(
            icon: Icons.mic_none_rounded,
            tint: kKhataTintCream,
            title: 'بول کر اندراج (Voice / Smart Text)',
            subtitle: 'کی بورڈ وائس ٹائپنگ یا تحریر سے گاہک، رقم اور قسم خود بھریں',
            onTap: _openVoiceEntrySheet,
          ),
          _ToolTile(
            icon: Icons.event_repeat_rounded,
            tint: kKhataTintAmber,
            title: 'قسطوں کا پلان (Installments)',
            subtitle: 'بڑی رقم کو ہفتہ وار، ماہانہ یا فصلی اقساط میں تقسیم کریں',
            onTap: _openInstallmentSheet,
          ),
          _ToolTile(
            icon: Icons.delete_sweep_outlined,
            tint: kKhataTintRed,
            title: 'ری سائیکل بن (${widget.deletedItems.length})',
            subtitle: 'غلطی سے حذف ہونے والے گاہک یا اندراجات واپس بحال کریں',
            onTap: _openRecycleBinSheet,
          ),
          _ToolTile(
            icon: Icons.history_edu_outlined,
            tint: kKhataTintBlue,
            title: 'آڈٹ ہسٹری (${widget.auditLogs.length})',
            subtitle: 'کس نے کب کون سا اندراج بدلا یا حذف کیا، مکمل ریکارڈ دیکھیں',
            onTap: _openAuditLogSheet,
          ),
          const SizedBox(height: 16),
          const Text(
            'سیزنل موڈ اور آسانی (Accessibility)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kKhataCardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kKhataBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('کاروباری سیزن منتخب کریں',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text(
                  'انتخاب محفوظ ہو جاتا ہے؛ ظاہری/کاروباری تبدیلی ابھی نافذ نہیں کی گئی۔',
                  style: TextStyle(color: kKhataTextMuted, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['عام', 'رمضان / عید', 'فصل / کٹائی'].map((m) {
                    final active = _seasonalMode == m;
                    return ChoiceChip(
                      label: Text(m),
                      selected: active,
                      selectedColor: kKhataInk,
                      backgroundColor: kKhataCreamBg,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : kKhataTextDark,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) {
                        setState(() => _seasonalMode = m);
                        widget.onChangeSeasonalMode?.call(m);
                      },
                    );
                  }).toList(),
                ),
                const Divider(height: 22),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: kKhataInk,
                  title: const Text('بڑے حروف والا موڈ (Large Text)',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle:
                      const Text('پوری ایپ میں تحریر کا سائز 1.25 گنا بڑا کریں'),
                  value: _largeText,
                  onChanged: (v) {
                    setState(() => _largeText = v);
                    widget.onToggleLargeTextMode?.call(v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: kKhataCardBg,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: kKhataBorder),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: tint,
          child: Icon(icon, color: kKhataInk),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(subtitle, style: const TextStyle(fontSize: 12)),
        ),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}
