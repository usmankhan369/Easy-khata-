import 'package:flutter/material.dart';
import 'utils.dart';

class EmployeeRecord {
  const EmployeeRecord({
    required this.id,
    required this.name,
    required this.role,
    required this.phone,
    required this.monthlySalary,
    required this.advanceTaken,
    required this.salaryPaid,
    this.presentDays = 0,
  });

  final String id;
  final String name;
  final String role;
  final String phone;
  final num monthlySalary;
  final num advanceTaken;
  final num salaryPaid;
  final int presentDays;

  num get remainingSalary => monthlySalary - advanceTaken - salaryPaid;

  EmployeeRecord copyWith({
    String? id,
    String? name,
    String? role,
    String? phone,
    num? monthlySalary,
    num? advanceTaken,
    num? salaryPaid,
    int? presentDays,
  }) {
    return EmployeeRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      advanceTaken: advanceTaken ?? this.advanceTaken,
      salaryPaid: salaryPaid ?? this.salaryPaid,
      presentDays: presentDays ?? this.presentDays,
    );
  }
}

class EmployeeKhataScreen extends StatefulWidget {
  const EmployeeKhataScreen({
    super.key,
    required this.employees,
    required this.onAddEmployee,
    required this.onRecordPayment,
    this.onSelectEmployee,
    this.onStartNewMonth,
  });

  final List<EmployeeRecord> employees;
  final void Function(EmployeeRecord employee) onAddEmployee;
  final void Function({
    required String employeeId,
    required num amount,
    required bool isAdvance,
    required String date,
    required String note,
  }) onRecordPayment;
  final void Function(EmployeeRecord employee)? onSelectEmployee;
  final VoidCallback? onStartNewMonth;

  @override
  State<EmployeeKhataScreen> createState() => _EmployeeKhataScreenState();
}

class _EmployeeKhataScreenState extends State<EmployeeKhataScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<EmployeeRecord> get _filteredEmployees {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.employees;
    return widget.employees
        .where((e) =>
            e.name.toLowerCase().contains(q) ||
            e.role.toLowerCase().contains(q) ||
            e.phone.toLowerCase().contains(q))
        .toList();
  }

  num get _totalMonthlyPayroll =>
      widget.employees.fold<num>(0, (sum, e) => sum + e.monthlySalary);

  num get _totalRemainingPayable => widget.employees
      .where((e) => e.remainingSalary > 0)
      .fold<num>(0, (sum, e) => sum + e.remainingSalary);

  Future<void> _confirmNewMonth() async {
    if (widget.onStartNewMonth == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kKhataCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('نیا مہینہ شروع کریں؟',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'اس ماہ کی پیشگی (Advance) اور ادا شدہ تنخواہ صفر کر دی جائے گی تاکہ نیا مہینہ صاف حساب سے شروع ہو سکے۔ کیا آپ جاری رکھنا چاہتے ہیں؟',
          style: TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('منسوخ کریں'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kKhataInk),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('نیا مہینہ شروع کریں'),
          ),
        ],
      ),
    );
    if (ok == true) {
      widget.onStartNewMonth!();
      setState(() {});
    }
  }

  Future<void> _openAddEmployeeSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final salaryCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: kKhataCreamBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'نیا ملازم / اسٹاف شامل کریں',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'ملازم کا نام',
                        hintText: 'مثلاً کامران علی',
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
                      controller: roleCtrl,
                      decoration: InputDecoration(
                        labelText: 'عہدہ / ذمہ داری',
                        hintText: 'مثلاً سیلز مین، منشی، ڈرائیور',
                        filled: true,
                        fillColor: kKhataCardBg,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'فون نمبر (اختیاری)',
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
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: salaryCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'ماہانہ تنخواہ',
                        prefixText: 'Rs ',
                        filled: true,
                        fillColor: kKhataCardBg,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      validator: (v) {
                        final n = parseKhataNumber(v);
                        if (n == null || n <= 0) {
                          return 'درست تنخواہ درج کریں';
                        }
                        return null;
                      },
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
                          final emp = EmployeeRecord(
                            id: DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
                            name: nameCtrl.text.trim(),
                            role: roleCtrl.text.trim().isEmpty
                                ? 'اسٹاف'
                                : roleCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            monthlySalary: parseKhataNumber(salaryCtrl.text) ?? 0,
                            advanceTaken: 0,
                            salaryPaid: 0,
                          );
                          widget.onAddEmployee(emp);
                          setState(() {});
                          Navigator.of(sheetCtx).pop();
                        },
                        icon: const Icon(Icons.badge_outlined),
                        label: const Text(
                          'ملازم محفوظ کریں',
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

    Future<void>.delayed(const Duration(milliseconds: 500), () {
      nameCtrl.dispose();
      roleCtrl.dispose();
      phoneCtrl.dispose();
      salaryCtrl.dispose();
    });
  }

  Future<void> _openPaymentSheet(EmployeeRecord emp) async {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime pickedDate = DateTime.now();
    bool isAdvance = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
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
                        Text(
                          '${emp.name} — ادائیگی / پیشگی',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('پیشگی / ایڈوانس'),
                              icon: Icon(Icons.fast_forward_outlined),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('تنخواہ ادا کی'),
                              icon: Icon(Icons.payments_outlined),
                            ),
                          ],
                          selected: {isAdvance},
                          onSelectionChanged: (val) =>
                              setModalState(() => isAdvance = val.first),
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
                        InkWell(
                          onTap: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: pickedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (d != null) {
                              setModalState(() => pickedDate = d);
                            }
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'تاریخ',
                              filled: true,
                              fillColor: kKhataCardBg,
                              prefixIcon: const Icon(Icons.calendar_month),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: Text(formatDisplayDate(pickedDate)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: noteCtrl,
                          decoration: InputDecoration(
                            labelText: 'نوٹ (اختیاری)',
                            hintText: 'مثلاً ہفتہ وار خرچہ یا ماہانہ تنخواہ',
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
                              widget.onRecordPayment(
                                employeeId: emp.id,
                                amount: parseKhataNumber(amountCtrl.text) ?? 0,
                                isAdvance: isAdvance,
                                date: formatIsoDate(pickedDate),
                                note: noteCtrl.text.trim(),
                              );
                              setState(() {});
                              Navigator.of(sheetCtx).pop();
                            },
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text(
                              'اندراج محفوظ کریں',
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
      amountCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredEmployees;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'ملازمین کا کھاتہ (Staff)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (widget.onStartNewMonth != null)
            TextButton.icon(
              onPressed: _confirmNewMonth,
              icon: const Icon(Icons.calendar_month_outlined,
                  color: Colors.white, size: 18),
              label: const Text(
                'نیا مہینہ شروع کریں',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        onPressed: _openAddEmployeeSheet,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('نیا ملازم'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _StaffSummaryCard(
                  title: 'کل ماہانہ تنخواہیں',
                  amount: formatKhataMoney(_totalMonthlyPayroll),
                  color: kKhataInk,
                  icon: Icons.groups_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StaffSummaryCard(
                  title: 'واجب الادا بقایا',
                  amount: formatKhataMoney(_totalRemainingPayable),
                  color: kKhataPayable,
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'ملازم کا نام، عہدہ یا فون تلاش کریں…',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: kKhataCardBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: kKhataBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: kKhataBorder),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Column(
                children: [
                  Icon(Icons.badge_outlined, size: 46, color: Colors.black38),
                  SizedBox(height: 10),
                  Text('کوئی ملازم شامل نہیں کیا گیا',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text(
                    'اسٹاف کی تنخواہ اور پیشگی رقم کا حساب رکھنے کے لیے نیا ملازم شامل کریں',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kKhataTextMuted),
                  ),
                ],
              ),
            )
          else
            ...list.map((emp) {
              final due = emp.remainingSalary;
              return Card(
                elevation: 0,
                color: kKhataCardBg,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: kKhataBorder),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: widget.onSelectEmployee == null
                      ? null
                      : () => widget.onSelectEmployee!(emp),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 24,
                              backgroundColor: kKhataTintCream,
                              child: Icon(Icons.person, color: kKhataInk),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    emp.name,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '${emp.role}${emp.phone.isNotEmpty ? ' • ${emp.phone}' : ''}',
                                    style: const TextStyle(
                                        color: kKhataTextMuted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: kKhataInk,
                                side: const BorderSide(color: kKhataInk),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => _openPaymentSheet(emp),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('ادائیگی'),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _EmpMetric(
                                label: 'تنخواہ',
                                value: formatKhataMoney(emp.monthlySalary),
                                color: kKhataTextDark,
                              ),
                            ),
                            Expanded(
                              child: _EmpMetric(
                                label: 'پیشگی / ادا',
                                value: formatKhataMoney(
                                    emp.advanceTaken + emp.salaryPaid),
                                color: kKhataReceivable,
                              ),
                            ),
                            Expanded(
                              child: _EmpMetric(
                                label: 'باقی تنخواہ',
                                value: formatKhataMoney(due),
                                color: due > 0 ? kKhataPayable : kKhataTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 85),
        ],
      ),
    );
  }
}

class _StaffSummaryCard extends StatelessWidget {
  const _StaffSummaryCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String title;
  final String amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: kKhataCardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kKhataBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: withAlphaFraction(color, 0.12),
            foregroundColor: color,
            child: Icon(icon),
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: kKhataTextMuted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              amount,
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmpMetric extends StatelessWidget {
  const _EmpMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: kKhataTextMuted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w800, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
