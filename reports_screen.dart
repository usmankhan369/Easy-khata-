import 'package:flutter/material.dart';
import 'utils.dart';

class ReportCategoryBreakdown {
  const ReportCategoryBreakdown({
    required this.label,
    required this.amount,
    required this.percentage,
  });

  final String label;
  final num amount;
  final double percentage; // 0.0 to 1.0
}

class KhataReportsScreen extends StatefulWidget {
  const KhataReportsScreen({
    super.key,
    required this.totalReceivable,
    required this.totalPayable,
    required this.totalCreditGiven,
    required this.totalCreditReceived,
    required this.totalCashIn,
    required this.totalCashOut,
    required this.breakdowns,
    this.initialPeriod = 'آج',
    this.onPeriodChanged,
    this.onExportReport,
  });

  final num totalReceivable;
  final num totalPayable;
  final num totalCreditGiven;
  final num totalCreditReceived;
  final num totalCashIn;
  final num totalCashOut;
  final List<ReportCategoryBreakdown> breakdowns;
  final String initialPeriod;
  final ValueChanged<String>? onPeriodChanged;
  final Future<void> Function(String periodLabel)? onExportReport;

  @override
  State<KhataReportsScreen> createState() => _KhataReportsScreenState();
}

class _KhataReportsScreenState extends State<KhataReportsScreen> {
  static const _periods = ['آج', 'ہفتہ وار', 'ماہانہ', 'کل'];
  late int _selectedPeriod;

  @override
  void initState() {
    super.initState();
    final idx = _periods.indexOf(widget.initialPeriod);
    _selectedPeriod = idx >= 0 ? idx : 0;
  }

  num get _netBalance => widget.totalReceivable - widget.totalPayable;

  num get _netCashFlow => widget.totalCashIn - widget.totalCashOut;

  @override
  Widget build(BuildContext context) {
    final periodLabel = _periods[_selectedPeriod];

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'کاروباری رپورٹس (Reports)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (widget.onExportReport != null)
            IconButton(
              tooltip: 'رپورٹ ایکسپورٹ کریں',
              onPressed: () => widget.onExportReport!(periodLabel),
              icon: const Icon(Icons.file_download_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_periods.length, (index) {
                final active = _selectedPeriod == index;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(_periods[index]),
                    selected: active,
                    selectedColor: kKhataInk,
                    backgroundColor: kKhataCardBg,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : kKhataTextDark,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) {
                      setState(() => _selectedPeriod = index);
                      widget.onPeriodChanged?.call(_periods[index]);
                    },
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kKhataInk, Color(0xFF2D2D2D)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خلاصہ رپورٹ ($periodLabel)',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  formatKhataMoney(_netBalance.abs()),
                  style: const TextStyle(
                    color: kKhataCardBg,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _netBalance >= 0
                      ? 'خالص وصول طلب رقم (Net Receivable)'
                      : 'خالص واجب الادا رقم (Net Payable)',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: withAlphaFraction(Colors.white, 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ReportMiniBox(
                          label: 'لینے ہیں',
                          value: formatKhataMoney(widget.totalReceivable),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.white24,
                      ),
                      Expanded(
                        child: _ReportMiniBox(
                          label: 'دینے ہیں',
                          value: formatKhataMoney(widget.totalPayable),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'ادھار اور وصولی کا جائزہ',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  title: 'کل ادھار دیا',
                  amount: formatKhataMoney(widget.totalCreditGiven),
                  color: kKhataPayable,
                  icon: Icons.north_east,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  title: 'کل وصولی ہوئی',
                  amount: formatKhataMoney(widget.totalCreditReceived),
                  color: kKhataReceivable,
                  icon: Icons.south_west,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'نقد بہاؤ (Cash Flow)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kKhataCardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kKhataBorder),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('کل نقد آمدن',
                        style: TextStyle(color: kKhataTextMuted)),
                    Text(
                      formatKhataMoney(widget.totalCashIn),
                      style: const TextStyle(
                          color: kKhataReceivable,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('کل نقد خرچ',
                        style: TextStyle(color: kKhataTextMuted)),
                    Text(
                      formatKhataMoney(widget.totalCashOut),
                      style: const TextStyle(
                          color: kKhataPayable,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('خالص کیش بچت / فرق',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      formatKhataMoney(_netCashFlow),
                      style: TextStyle(
                        color: _netCashFlow >= 0 ? kKhataInk : kKhataPayable,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'زمرہ وار تفصیل (کیش بک)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (widget.breakdowns.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Center(
                child: Text(
                  'اس مدت کے لیے زمرہ وار اعداد و شمار دستیاب نہیں',
                  style: TextStyle(color: kKhataTextMuted),
                ),
              ),
            )
          else
            ...widget.breakdowns.map((b) {
              final clamped = b.percentage.clamp(0.0, 1.0);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kKhataCardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kKhataBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(b.label,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          formatKhataMoney(b.amount),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, color: kKhataInk),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: clamped,
                        minHeight: 8,
                        backgroundColor: kKhataTintCream,
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(kKhataInk),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(clamped * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                          fontSize: 11, color: kKhataTextMuted),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ReportMiniBox extends StatelessWidget {
  const _ReportMiniBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
                color: kKhataCardBg, fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kKhataCardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kKhataBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: kKhataTextMuted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              amount,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }
}
