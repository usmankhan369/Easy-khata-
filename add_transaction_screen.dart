import 'package:flutter/material.dart';
import 'utils.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    required this.customerName,
    required this.onSave,
    this.currentBalance = 0,
    this.creditLimit = 0,
  });

  final String customerName;
  final Future<void> Function({
    required bool isCredit,
    required num amount,
    required String date,
    required String description,
  }) onSave;
  final num currentBalance;
  final num creditLimit;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime _date = DateTime.now();
  bool _isCredit = false;
  bool _saving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _date = selected);
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final amount = parseKhataNumber(_amountController.text)!;

    if (!_isCredit && widget.creditLimit > 0) {
      final projectedBalance = widget.currentBalance + amount;
      if (projectedBalance > widget.creditLimit) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: kKhataCardBg,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('ادھار حد سے تجاوز کا انتباہ',
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: Text(
              'اس ادھار کے بعد "${widget.customerName}" کا بقایا ${formatKhataMoney(projectedBalance)} ہو جائے گا، جو مقررہ حد (${formatKhataMoney(widget.creditLimit)}) سے زیادہ ہے۔ کیا آپ جاری رکھنا چاہتے ہیں؟',
              style: const TextStyle(height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('منسوخ کریں'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kKhataPayable),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('جاری رکھیں'),
              ),
            ],
          ),
        );
        if (proceed != true || !mounted) return;
      }
    }

    setState(() => _saving = true);
    try {
      await widget.onSave(
        isCredit: _isCredit,
        amount: amount,
        date: formatIsoDate(_date),
        description: _descriptionController.text.trim(),
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text('نیا لین دین'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kKhataBorder),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: kKhataTintCream,
                    child: Icon(Icons.person, color: kKhataInk),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('گاہک',
                            style: TextStyle(color: kKhataTextMuted)),
                        Text(
                          widget.customerName,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'لین دین کی قسم',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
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
              selected: {_isCredit},
              onSelectionChanged: (values) {
                if (!_saving) setState(() => _isCredit = values.first);
              },
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _amountController,
              enabled: !_saving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'رقم',
                hintText: 'مثلاً 1500',
                prefixText: 'Rs ',
                filled: true,
                fillColor: kKhataCardBg,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
              validator: (value) {
                final n = parseKhataNumber(value);
                if (n == null || n <= 0) return 'درست رقم درج کریں';
                return null;
              },
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _saving ? null : _chooseDate,
              borderRadius: BorderRadius.circular(15),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'تاریخ',
                  filled: true,
                  fillColor: kKhataCardBg,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15)),
                  prefixIcon: const Icon(Icons.calendar_month),
                ),
                child: Text(formatDisplayDate(_date)),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              enabled: !_saving,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'تفصیل / نوٹ (اختیاری)',
                hintText: 'مثلاً آٹا، کپڑے یا نقد رقم',
                filled: true,
                fillColor: kKhataCardBg,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: kKhataInk,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _saving ? null : _submit,
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  _saving ? 'محفوظ ہو رہا ہے…' : 'لین دین محفوظ کریں',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
