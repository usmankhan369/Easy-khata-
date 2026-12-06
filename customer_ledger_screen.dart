import 'package:flutter/material.dart';
import 'utils.dart';

class LedgerEntry {
  const LedgerEntry({
    this.id = '',
    required this.title,
    required this.date,
    required this.amount,
    required this.isCredit,
    this.note = '',
    this.createdAt = '',
    this.isDeleted = false,
    this.deletedAt = '',
  });

  final String id;
  final String title;
  final String date;
  final num amount;
  final bool isCredit; // true = وصولی (جمع)، false = ادھار / دیا (بنام)
  final String note;
  final String createdAt;
  final bool isDeleted;
  final String deletedAt;

  LedgerEntry copyWith({
    String? id,
    String? title,
    String? date,
    num? amount,
    bool? isCredit,
    String? note,
    String? createdAt,
    bool? isDeleted,
    String? deletedAt,
  }) {
    return LedgerEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      isCredit: isCredit ?? this.isCredit,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }
}

class CustomerLedgerScreen extends StatelessWidget {
  const CustomerLedgerScreen({
    super.key,
    required this.customerName,
    required this.phone,
    required this.openingBalance,
    required this.entries,
    required this.onAddTransaction,
    required this.onOpenStatement,
    this.onDeleteEntry,
  });

  final String customerName;
  final String phone;
  final num openingBalance;
  final List<LedgerEntry> entries;
  final VoidCallback onAddTransaction;
  final VoidCallback onOpenStatement;
  final void Function(LedgerEntry entry)? onDeleteEntry;

  List<LedgerEntry> get _activeEntries =>
      entries.where((e) => !e.isDeleted).toList();

  num get totalGiven => _activeEntries
      .where((e) => !e.isCredit)
      .fold<num>(0, (s, e) => s + e.amount);

  num get totalReceived => _activeEntries
      .where((e) => e.isCredit)
      .fold<num>(0, (s, e) => s + e.amount);

  num get balance => openingBalance + totalGiven - totalReceived;

  Future<void> _confirmDelete(BuildContext context, LedgerEntry entry) async {
    if (onDeleteEntry == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kKhataCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('اندراج حذف کریں؟',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'کیا آپ "${entry.title}" (${formatKhataMoney(entry.amount)}) کو ری سائیکل بن میں بھیجنا چاہتے ہیں؟',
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
            child: const Text('حذف کریں'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onDeleteEntry!(entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeEntries;
    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text('گاہک کا کھاتہ'),
        actions: [
          IconButton(
            tooltip: 'اسٹیٹمنٹ دیکھیں',
            onPressed: onOpenStatement,
            icon: const Icon(Icons.receipt_long_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        onPressed: onAddTransaction,
        icon: const Icon(Icons.add),
        label: const Text('نیا لین دین'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: kKhataCardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: kKhataBorder),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: kKhataTintCream,
                  child: Icon(Icons.person, color: kKhataInk, size: 30),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customerName,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        phone.isEmpty ? 'فون نمبر درج نہیں' : phone,
                        style: const TextStyle(color: kKhataTextMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [kKhataInk, Color(0xFF2D2D2D)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('موجودہ بقایا',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Text(
                  formatKhataMoney(balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  balance > 0
                      ? 'گاہک سے وصول کرنا ہے'
                      : balance < 0
                          ? 'گاہک کو واپس دینا ہے'
                          : 'حساب برابر ہے',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _LedgerStat(
                  label: 'کل دیا',
                  value: formatKhataMoney(totalGiven),
                  color: kKhataPayable,
                  icon: Icons.north_east,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LedgerStat(
                  label: 'کل وصول',
                  value: formatKhataMoney(totalReceived),
                  color: kKhataReceivable,
                  icon: Icons.south_west,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            color: kKhataCardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
              side: const BorderSide(color: kKhataBorder),
            ),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: kKhataTintCream,
                child: Icon(Icons.account_balance_outlined, color: kKhataInk),
              ),
              title: const Text('سابقہ بقایا (Opening Balance)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('کھاتہ شروع کرتے وقت کا بقایا'),
              trailing: Text(
                formatKhataMoney(openingBalance),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: kKhataInk,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'لین دین کی تفصیل',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Text('${active.length} اندراجات',
                  style: const TextStyle(color: kKhataTextMuted)),
            ],
          ),
          const SizedBox(height: 10),
          if (active.isEmpty)
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Column(
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 46, color: Colors.black38),
                  SizedBox(height: 10),
                  Text('ابھی کوئی لین دین موجود نہیں'),
                ],
              ),
            )
          else
            ...active.map(
              (entry) => _LedgerEntryTile(
                entry: entry,
                amountText: formatKhataMoney(entry.amount),
                onLongPress: onDeleteEntry == null
                    ? null
                    : () => _confirmDelete(context, entry),
              ),
            ),
          const SizedBox(height: 90),
        ],
      ),
    );
  }
}

class _LedgerStat extends StatelessWidget {
  const _LedgerStat({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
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
            Text(label, style: const TextStyle(color: kKhataTextMuted)),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
}

class _LedgerEntryTile extends StatelessWidget {
  const _LedgerEntryTile({
    required this.entry,
    required this.amountText,
    this.onLongPress,
  });
  final LedgerEntry entry;
  final String amountText;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final color = entry.isCredit ? kKhataReceivable : kKhataPayable;
    return Card(
      elevation: 0,
      color: kKhataCardBg,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: kKhataBorder),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        leading: CircleAvatar(
          backgroundColor: withAlphaFraction(color, 0.12),
          child: Icon(
            entry.isCredit ? Icons.south_west : Icons.north_east,
            color: color,
          ),
        ),
        title: Text(entry.title,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          entry.note.isEmpty ? entry.date : '${entry.date} • ${entry.note}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry.isCredit ? '+' : '-'} $amountText',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
            Text(
              entry.isCredit ? 'وصولی' : 'ادھار',
              style: const TextStyle(fontSize: 11, color: kKhataTextMuted),
            ),
          ],
        ),
        onLongPress: onLongPress,
      ),
    );
  }
}
