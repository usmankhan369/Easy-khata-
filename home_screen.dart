import 'package:flutter/material.dart';
import 'utils.dart';

class KhataHomeScreen extends StatelessWidget {
  const KhataHomeScreen({
    super.key,
    required this.customerCount,
    required this.totalReceivable,
    required this.totalPayable,
    required this.onCustomersTap,
    required this.onTransactionsTap,
    required this.onReportsTap,
    required this.onSettingsTap,
    this.shopName = 'میرا کھاتہ',
    this.cashInHand = 0,
    this.pendingRemindersCount = 0,
    this.lowStockCount = 0,
    this.onCashBookTap,
    this.onRemindersTap,
    this.onBillsStockTap,
  });

  final int customerCount;
  final num totalReceivable;
  final num totalPayable;
  final VoidCallback onCustomersTap;
  final VoidCallback onTransactionsTap;
  final VoidCallback onReportsTap;
  final VoidCallback onSettingsTap;
  final String shopName;
  final num cashInHand;
  final int pendingRemindersCount;
  final int lowStockCount;
  final VoidCallback? onCashBookTap;
  final VoidCallback? onRemindersTap;
  final VoidCallback? onBillsStockTap;

  @override
  Widget build(BuildContext context) {
    final netPosition = totalReceivable - totalPayable;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          shopName.trim().isEmpty ? 'میرا کھاتہ' : shopName.trim(),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'ترتیبات',
            onPressed: onSettingsTap,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kKhataInk, Color(0xFF2D2D2D)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: withAlphaFraction(kKhataInk, 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'السلام علیکم!',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: withAlphaFraction(Colors.white, 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'کل گاہک: $customerCount',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'آپ کے کاروبار کا خلاصہ',
                    style: TextStyle(
                      color: kKhataCardBg,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: withAlphaFraction(Colors.white, 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          netPosition >= 0 ? 'خالص بقایا (لینا ہے)' : 'خالص بقایا (دینا ہے)',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                        Text(
                          formatKhataMoney(netPosition.abs()),
                          style: const TextStyle(
                            color: kKhataCardBg,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'مالی خلاصہ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'آپ کو لینے ہیں',
                    amount: formatKhataMoney(totalReceivable),
                    icon: Icons.call_received_rounded,
                    color: kKhataReceivable,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    title: 'آپ نے دینے ہیں',
                    amount: formatKhataMoney(totalPayable),
                    icon: Icons.call_made_rounded,
                    color: kKhataPayable,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: onCashBookTap,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: kKhataCardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kKhataBorder),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: kKhataTintCream,
                      child: Icon(Icons.account_balance_wallet_outlined,
                          color: kKhataInk),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('گلے میں موجود نقد کیش',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('روزنامچہ / کیش بک کا موجودہ بیلنس',
                              style: TextStyle(
                                  color: kKhataTextMuted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(
                      formatKhataMoney(cashInHand),
                      style: const TextStyle(
                        color: kKhataInk,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (pendingRemindersCount > 0 || lowStockCount > 0) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  if (pendingRemindersCount > 0)
                    Expanded(
                      child: _AlertPill(
                        icon: Icons.notifications_active_outlined,
                        label: '$pendingRemindersCount باقی یاد دہانیاں',
                        color: kKhataReceivable,
                        tint: const Color(0xFFEAF7F1),
                        onTap: onRemindersTap,
                      ),
                    ),
                  if (pendingRemindersCount > 0 && lowStockCount > 0)
                    const SizedBox(width: 10),
                  if (lowStockCount > 0)
                    Expanded(
                      child: _AlertPill(
                        icon: Icons.warning_amber_rounded,
                        label: '$lowStockCount کم اسٹاک آئٹمز',
                        color: kKhataPayable,
                        tint: kKhataTintAmber,
                        onTap: onBillsStockTap,
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            const Text(
              'فوری کام',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.people_alt_outlined,
              title: 'گاہک / کسٹمرز',
              subtitle: 'گاہک شامل کریں، ترمیم کریں اور فہرست دیکھیں',
              onTap: onCustomersTap,
              tint: kKhataTintCream,
            ),
            _ActionTile(
              icon: Icons.swap_horiz_rounded,
              title: 'لین دین',
              subtitle: 'ادھار، وصولی اور ادائیگی درج کریں',
              onTap: onTransactionsTap,
              tint: kKhataTintAmber,
            ),
            _ActionTile(
              icon: Icons.bar_chart_rounded,
              title: 'رپورٹس',
              subtitle: 'حساب اور کاروباری رپورٹ دیکھیں',
              onTap: onReportsTap,
              tint: kKhataTintBlue,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String title;
  final String amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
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
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(color: kKhataTextMuted)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                amount,
                style: TextStyle(
                  color: color,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
}

class _AlertPill extends StatelessWidget {
  const _AlertPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.tint,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: withAlphaFraction(color, 0.28)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.tint,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color tint;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        color: kKhataCardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: kKhataBorder),
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          leading: CircleAvatar(
            radius: 25,
            backgroundColor: tint,
            child: Icon(icon, color: kKhataInk),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle),
          ),
          trailing: const Icon(Icons.chevron_left),
          onTap: onTap,
        ),
      );
}
