import 'package:flutter/material.dart';
import 'utils.dart';

class CashBookEntry {
  const CashBookEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.isCashIn,
    required this.date,
    required this.time,
    this.category = 'عام',
    this.note = '',
  });

  final String id;
  final String title;
  final num amount;
  final bool isCashIn;
  final String date;
  final String time;
  final String category;
  final String note;
}

class DailyCashBookScreen extends StatefulWidget {
  const DailyCashBookScreen({
    super.key,
    required this.openingCashInHand,
    required this.entries,
    required this.onAddEntry,
    this.openingCashForDate,
    this.onUpdateBaseOpeningCash,
  });

  final num openingCashInHand;
  final List<CashBookEntry> entries;
  final void Function(CashBookEntry entry) onAddEntry;
  final num Function(String isoDate)? openingCashForDate;
  final Future<void> Function(num newBaseOpening)? onUpdateBaseOpeningCash;

  @override
  State<DailyCashBookScreen> createState() => _DailyCashBookScreenState();
}

class _DailyCashBookScreenState extends State<DailyCashBookScreen> {
  DateTime _selectedDate = DateTime.now();
  int _filterType = 0;

  String get _selectedDateIso => formatIsoDate(_selectedDate);

  String get _selectedDateDisplay => formatDisplayDate(_selectedDate);

  num get _effectiveOpeningCash => widget.openingCashForDate != null
      ? widget.openingCashForDate!(_selectedDateIso)
      : widget.openingCashInHand;

  List<CashBookEntry> get _dayEntries {
    return widget.entries.where((e) {
      if (e.date != _selectedDateIso) return false;
      if (_filterType == 1) return e.isCashIn;
      if (_filterType == 2) return !e.isCashIn;
      return true;
    }).toList();
  }

  num get _todayCashIn => widget.entries
      .where((e) => e.date == _selectedDateIso && e.isCashIn)
      .fold<num>(0, (sum, e) => sum + e.amount);

  num get _todayCashOut => widget.entries
      .where((e) => e.date == _selectedDateIso && !e.isCashIn)
      .fold<num>(0, (sum, e) => sum + e.amount);

  num get _closingCashInHand =>
      _effectiveOpeningCash + _todayCashIn - _todayCashOut;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _openEditBaseOpeningDialog() async {
    if (widget.onUpdateBaseOpeningCash == null) return;
    final ctrl =
        TextEditingController(text: formatKhataQty(widget.openingCashInHand));
    final formKey = GlobalKey<FormState>();

    final newVal = await showDialog<num>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kKhataCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('بنیادی شروعاتی کیش تبدیل کریں',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true, signed: true),
            decoration: InputDecoration(
              labelText: 'بنیادی شروعاتی کیش',
              prefixText: 'Rs ',
              filled: true,
              fillColor: kKhataCreamBg,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            validator: (v) {
              if (parseKhataNumber(v) == null) return 'درست رقم درج کریں';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('منسوخ کریں'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kKhataInk),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(parseKhataNumber(ctrl.text) ?? 0);
            },
            child: const Text('محفوظ کریں'),
          ),
        ],
      ),
    );

    Future<void>.delayed(const Duration(milliseconds: 500), () {
      ctrl.dispose();
    });
    if (newVal != null) {
      await widget.onUpdateBaseOpeningCash!(newVal);
      if (mounted) setState(() {});
    }
  }

  Future<void> _openAddCashEntrySheet({required bool initialCashIn}) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isCashIn = initialCashIn;
    String category = isCashIn ? 'نقد فروخت' : 'دکان خرچہ';

    final inCategories = ['نقد فروخت', 'وصولی', 'دیگر آمدن'];
    final outCategories = ['دکان خرچہ', 'سامان خریداری', 'کرایہ / بل', 'تنخواہ'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final categories = isCashIn ? inCategories : outCategories;
            if (!categories.contains(category)) {
              category = categories.first;
            }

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
                          'روزنامچہ اندراج (Cash Book)',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('نقد آمدن (Cash In)'),
                              icon: Icon(Icons.south_west),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('نقد خرچ (Cash Out)'),
                              icon: Icon(Icons.north_east),
                            ),
                          ],
                          selected: {isCashIn},
                          onSelectionChanged: (val) {
                            setModalState(() {
                              isCashIn = val.first;
                              category = isCashIn
                                  ? inCategories.first
                                  : outCategories.first;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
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
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: titleCtrl,
                          decoration: InputDecoration(
                            labelText: 'تفصیل / عنوان',
                            hintText: isCashIn
                                ? 'مثلاً کاؤنٹر سیل یا نقد وصولی'
                                : 'مثلاً چائے پانی، بجلی بل، کرایہ',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'عنوان درج کریں'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: category,
                          decoration: InputDecoration(
                            labelText: 'مد / زمرہ',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          items: categories
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => category = val);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: noteCtrl,
                          decoration: InputDecoration(
                            labelText: 'اضافی نوٹ (اختیاری)',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        const SizedBox(height: 16),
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
                              final timeStr =
                                  '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
                              widget.onAddEntry(
                                CashBookEntry(
                                  id: now.millisecondsSinceEpoch.toString(),
                                  title: titleCtrl.text.trim(),
                                  amount: parseKhataNumber(amountCtrl.text) ?? 0,
                                  isCashIn: isCashIn,
                                  date: _selectedDateIso,
                                  time: timeStr,
                                  category: category,
                                  note: noteCtrl.text.trim(),
                                ),
                              );
                              setState(() {});
                              Navigator.of(sheetCtx).pop();
                            },
                            icon: const Icon(Icons.save_outlined),
                            label: const Text(
                              'روزنامچہ میں محفوظ کریں',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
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
      titleCtrl.dispose();
      amountCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = _dayEntries;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'روزنامچہ / کیش بک (Cash Book)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (widget.onUpdateBaseOpeningCash != null)
            IconButton(
              tooltip: 'بنیادی کیش تبدیل کریں',
              onPressed: _openEditBaseOpeningDialog,
              icon: const Icon(Icons.edit_note_outlined),
            ),
          IconButton(
            tooltip: 'تاریخ تبدیل کریں',
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: kKhataReceivable,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () =>
                        _openAddCashEntrySheet(initialCashIn: true),
                    icon: const Icon(Icons.south_west),
                    label: const Text('نقد آمدن (+)',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: kKhataPayable,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () =>
                        _openAddCashEntrySheet(initialCashIn: false),
                    icon: const Icon(Icons.north_east),
                    label: const Text('نقد خرچ (-)',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kKhataBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_available_outlined, color: kKhataInk),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تاریخ: $_selectedDateDisplay',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                  const Text('تبدیل کریں',
                      style: TextStyle(
                          color: kKhataInk, fontWeight: FontWeight.bold)),
                  const Icon(Icons.chevron_left, color: kKhataInk),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kKhataInk, Color(0xFF2D2D2D)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('گلے میں موجود نقد رقم (Cash in Hand)',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  formatKhataMoney(_closingCashInHand),
                  style: const TextStyle(
                    color: kKhataCardBg,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: withAlphaFraction(Colors.white, 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _CashMiniMetric(
                          label: 'سابقہ کیش',
                          value: formatKhataMoney(_effectiveOpeningCash),
                        ),
                      ),
                      Expanded(
                        child: _CashMiniMetric(
                          label: 'آج کی آمدن',
                          value: formatKhataMoney(_todayCashIn),
                        ),
                      ),
                      Expanded(
                        child: _CashMiniMetric(
                          label: 'آج کا خرچ',
                          value: formatKhataMoney(_todayCashOut),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ChoiceChip(
                label: const Text('سب'),
                selected: _filterType == 0,
                selectedColor: kKhataInk,
                backgroundColor: kKhataCardBg,
                labelStyle: TextStyle(
                    color: _filterType == 0 ? Colors.white : kKhataTextDark,
                    fontWeight: FontWeight.bold),
                onSelected: (_) => setState(() => _filterType = 0),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('نقد آمدن'),
                selected: _filterType == 1,
                selectedColor: kKhataInk,
                backgroundColor: kKhataCardBg,
                labelStyle: TextStyle(
                    color: _filterType == 1 ? Colors.white : kKhataTextDark,
                    fontWeight: FontWeight.bold),
                onSelected: (_) => setState(() => _filterType = 1),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('نقد خرچ'),
                selected: _filterType == 2,
                selectedColor: kKhataInk,
                backgroundColor: kKhataCardBg,
                labelStyle: TextStyle(
                    color: _filterType == 2 ? Colors.white : kKhataTextDark,
                    fontWeight: FontWeight.bold),
                onSelected: (_) => setState(() => _filterType = 2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Column(
                children: [
                  Icon(Icons.point_of_sale_outlined,
                      size: 46, color: Colors.black38),
                  SizedBox(height: 10),
                  Text('اس تاریخ میں کوئی نقد اندراج نہیں',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text(
                    'نقد آمدن یا روزمرہ خرچ درج کرنے کے لیے نیچے بٹن استعمال کریں',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kKhataTextMuted),
                  ),
                ],
              ),
            )
          else
            ...entries.map((entry) {
              final color = entry.isCashIn ? kKhataReceivable : kKhataPayable;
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
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                  leading: CircleAvatar(
                    backgroundColor: withAlphaFraction(color, 0.12),
                    child: Icon(
                      entry.isCashIn ? Icons.south_west : Icons.north_east,
                      color: color,
                    ),
                  ),
                  title: Text(entry.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${entry.category} • ${entry.time}${entry.note.isNotEmpty ? ' • ${entry.note}' : ''}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${entry.isCashIn ? '+' : '-'} ${formatKhataMoney(entry.amount)}',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 15),
                      ),
                      Text(
                        entry.isCashIn ? 'آمدن' : 'خرچ',
                        style: const TextStyle(
                            fontSize: 11, color: kKhataTextMuted),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _CashMiniMetric extends StatelessWidget {
  const _CashMiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
                color: kKhataCardBg, fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
