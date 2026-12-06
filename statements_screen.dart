import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'utils.dart';

class StatementEntry {
  const StatementEntry({
    required this.date,
    required this.description,
    required this.amount,
    required this.isCredit,
    required this.runningBalance,
  });

  final String date;
  final String description;
  final num amount;
  final bool isCredit;
  final num runningBalance;
}

class StatementsScreen extends StatefulWidget {
  const StatementsScreen({
    super.key,
    required this.shopName,
    required this.shopPhone,
    required this.customerName,
    required this.customerPhone,
    required this.openingBalance,
    required this.entries,
    this.paymentAccounts = const [],
    this.onSharePdf,
    this.onShareWhatsApp,
  });

  final String shopName;
  final String shopPhone;
  final String customerName;
  final String customerPhone;
  final num openingBalance;
  final List<StatementEntry> entries;
  final List<String> paymentAccounts;
  final VoidCallback? onSharePdf;
  final VoidCallback? onShareWhatsApp;

  @override
  State<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends State<StatementsScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;

  bool _isBeforeFromDate(StatementEntry e) {
    if (_fromDate == null) return false;
    final parsed = DateTime.tryParse(e.date);
    if (parsed == null) return false;
    return startOfDay(parsed).isBefore(startOfDay(_fromDate!));
  }

  bool _isAfterToDate(StatementEntry e) {
    if (_toDate == null) return false;
    final parsed = DateTime.tryParse(e.date);
    if (parsed == null) return false;
    return startOfDay(parsed).isAfter(startOfDay(_toDate!));
  }

  num get _periodOpeningBalance {
    if (_fromDate == null) return widget.openingBalance;
    var bal = widget.openingBalance;
    for (final e in widget.entries) {
      if (_isBeforeFromDate(e)) {
        bal += e.isCredit ? -e.amount : e.amount;
      }
    }
    return bal;
  }

  List<StatementEntry> get _filteredEntries {
    final baseOpen = _periodOpeningBalance;
    final matched = widget.entries
        .where((e) => !_isBeforeFromDate(e) && !_isAfterToDate(e))
        .toList();
    var running = baseOpen;
    return matched.map((e) {
      running += e.isCredit ? -e.amount : e.amount;
      return StatementEntry(
        date: e.date,
        description: e.description,
        amount: e.amount,
        isCredit: e.isCredit,
        runningBalance: running,
      );
    }).toList();
  }

  num get _totalGiven => _filteredEntries
      .where((e) => !e.isCredit)
      .fold<num>(0, (sum, e) => sum + e.amount);

  num get _totalReceived => _filteredEntries
      .where((e) => e.isCredit)
      .fold<num>(0, (sum, e) => sum + e.amount);

  num get _closingBalance =>
      _periodOpeningBalance + _totalGiven - _totalReceived;

  Future<void> _pickDate({required bool isFrom}) async {
    final initial =
        isFrom ? (_fromDate ?? DateTime.now()) : (_toDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  String _buildStatementText(List<StatementEntry> rows) {
    final buf = StringBuffer();
    buf.writeln('دکان: ${widget.shopName}');
    if (widget.shopPhone.isNotEmpty) buf.writeln('فون: ${widget.shopPhone}');
    buf.writeln('گاہک: ${widget.customerName}');
    if (widget.customerPhone.isNotEmpty) {
      buf.writeln('گاہک فون: ${widget.customerPhone}');
    }
    buf.writeln(
        'مدت: ${_fromDate == null ? 'ابتدا' : formatIsoDate(_fromDate!)} تا ${_toDate == null ? 'آج' : formatIsoDate(_toDate!)}');
    buf.writeln('شروعاتی بقایا: ${formatKhataMoney(_periodOpeningBalance)}');
    buf.writeln('کل ادھار: ${formatKhataMoney(_totalGiven)}');
    buf.writeln('کل وصولی: ${formatKhataMoney(_totalReceived)}');
    buf.writeln('موجودہ بقایا: ${formatKhataMoney(_closingBalance)}');
    if (rows.isNotEmpty) {
      buf.writeln('--- تفصیل ---');
      for (final r in rows) {
        final typeLabel = r.isCredit ? 'وصولی' : 'ادھار';
        final desc = r.description.isEmpty ? typeLabel : r.description;
        buf.writeln(
            '${r.date} | $desc ($typeLabel): ${formatKhataMoney(r.amount)} | بقایا: ${formatKhataMoney(r.runningBalance)}');
      }
    }
    if (widget.paymentAccounts.isNotEmpty) {
      buf.writeln('ادائیگی اکاؤنٹس: ${widget.paymentAccounts.join('، ')}');
    }
    return buf.toString().trim();
  }

  Future<void> _handleShare(List<StatementEntry> rows) async {
    if (widget.onShareWhatsApp != null) {
      widget.onShareWhatsApp!();
      return;
    }
    await Clipboard.setData(ClipboardData(text: _buildStatementText(rows)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('اسٹیٹمنٹ کی تفصیل کلپ بورڈ میں کاپی ہو گئی')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filteredEntries;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'کھاتہ اسٹیٹمنٹ (Statement)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_fromDate != null || _toDate != null)
            IconButton(
              tooltip: 'تاریخ صاف کریں',
              onPressed: () => setState(() {
                _fromDate = null;
                _toDate = null;
              }),
              icon: const Icon(Icons.filter_alt_off_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _DateBox(
                  label: 'شروع تاریخ',
                  value: _fromDate == null ? 'تمام' : formatIsoDate(_fromDate!),
                  onTap: () => _pickDate(isFrom: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateBox(
                  label: 'آخری تاریخ',
                  value: _toDate == null ? 'آج تک' : formatIsoDate(_toDate!),
                  onTap: () => _pickDate(isFrom: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: kKhataCardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: kKhataBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: kKhataTintCream,
                      child: Icon(Icons.storefront_rounded, color: kKhataInk),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.shopName,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          if (widget.shopPhone.isNotEmpty)
                            Text(
                              widget.shopPhone,
                              style: const TextStyle(
                                  color: kKhataTextMuted, fontSize: 13),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: kKhataTintCream,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'حساب پرچی',
                        style: TextStyle(
                          color: kKhataInk,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('گاہک کا نام',
                            style:
                                TextStyle(color: kKhataTextMuted, fontSize: 12)),
                        Text(
                          widget.customerName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                    if (widget.customerPhone.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('فون نمبر',
                              style: TextStyle(
                                  color: kKhataTextMuted, fontSize: 12)),
                          Text(
                            widget.customerPhone,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kKhataCreamBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MiniStat(
                          label: _fromDate == null
                              ? 'سابقہ بقایا'
                              : 'مدت آغاز بقایا',
                          value: formatKhataMoney(_periodOpeningBalance),
                          color: kKhataTextDark,
                        ),
                      ),
                      Expanded(
                        child: _MiniStat(
                          label: 'کل ادھار',
                          value: formatKhataMoney(_totalGiven),
                          color: kKhataPayable,
                        ),
                      ),
                      Expanded(
                        child: _MiniStat(
                          label: 'کل وصولی',
                          value: formatKhataMoney(_totalReceived),
                          color: kKhataReceivable,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: kKhataInk,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'موجودہ کل بقایا',
                        style: TextStyle(
                            color: kKhataCardBg, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        formatKhataMoney(_closingBalance),
                        style: const TextStyle(
                          color: kKhataCardBg,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'لین دین کی تفصیل',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: kKhataTintCream,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text('تاریخ / تفصیل',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('ادھار',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('وصولی',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('بقایا',
                            textAlign: TextAlign.left,
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'منتخب تاریخوں میں کوئی اندراج موجود نہیں',
                        style: TextStyle(color: kKhataTextMuted),
                      ),
                    ),
                  )
                else
                  ...rows.map((r) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 10),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFEDF1EE)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.description.isEmpty
                                        ? (r.isCredit ? 'وصولی' : 'ادھار')
                                        : r.description,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13),
                                  ),
                                  Text(
                                    r.date,
                                    style: const TextStyle(
                                        color: kKhataTextMuted, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                !r.isCredit
                                    ? formatKhataMoney(r.amount)
                                    : '-',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: kKhataPayable,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.isCredit ? formatKhataMoney(r.amount) : '-',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: kKhataReceivable,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                formatKhataMoney(r.runningBalance),
                                textAlign: TextAlign.left,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      )),
                if (widget.paymentAccounts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FBF9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kKhataBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ادائیگی کے لیے اکاؤنٹ نمبر:',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        ...widget.paymentAccounts.map((acc) => Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text('• $acc',
                                  style: const TextStyle(fontSize: 13)),
                            )),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (widget.onSharePdf != null) ...[
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kKhataInk,
                        side: const BorderSide(color: kKhataInk),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: widget.onSharePdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('PDF محفوظ کریں',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: kKhataInk,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => _handleShare(rows),
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('شیئر کریں',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: kKhataCardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kKhataBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 18, color: kKhataInk),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:
                          const TextStyle(fontSize: 11, color: kKhataTextMuted)),
                  Text(value,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: kKhataTextMuted)),
        const SizedBox(height: 3),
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
