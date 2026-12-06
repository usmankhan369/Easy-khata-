import 'package:flutter/material.dart';
import 'utils.dart';

class BackupHistoryItem {
  const BackupHistoryItem({
    required this.id,
    required this.fileName,
    required this.dateTime,
    required this.sizeText,
    required this.customerCount,
    required this.transactionCount,
    this.isCloud = false,
  });

  final String id;
  final String fileName;
  final String dateTime;
  final String sizeText;
  final int customerCount;
  final int transactionCount;
  final bool isCloud;
}

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({
    super.key,
    required this.lastBackupTime,
    required this.totalCustomers,
    required this.totalTransactions,
    required this.history,
    required this.onCreateLocalBackup,
    required this.onExportExcelOrCsv,
    this.onRestoreFromFile,
    required this.onRestoreHistoryItem,
    this.autoBackupEnabled = true,
    this.onToggleAutoBackup,
  });

  final String lastBackupTime;
  final int totalCustomers;
  final int totalTransactions;
  final List<BackupHistoryItem> history;
  final Future<void> Function() onCreateLocalBackup;
  final Future<void> Function() onExportExcelOrCsv;
  final Future<void> Function()? onRestoreFromFile;
  final Future<void> Function(BackupHistoryItem item) onRestoreHistoryItem;
  final bool autoBackupEnabled;
  final ValueChanged<bool>? onToggleAutoBackup;

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _busy = false;
  late bool _autoBackup;

  @override
  void initState() {
    super.initState();
    _autoBackup = widget.autoBackupEnabled;
  }

  @override
  void didUpdateWidget(covariant BackupRestoreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoBackupEnabled != widget.autoBackupEnabled) {
      _autoBackup = widget.autoBackupEnabled;
    }
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmRestore(BackupHistoryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kKhataCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('ڈیٹا بحال (Restore) کریں؟',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'کیا آپ واقعی "${item.fileName}" سے پرانا ڈیٹا بحال کرنا چاہتے ہیں؟ پہلے حفاظتی بیک اپ بنایا جائے گا۔',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('منسوخ کریں'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kKhataInk),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('جی ہاں، بحال کریں'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _runAction(() => widget.onRestoreHistoryItem(item));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasBackup = widget.lastBackupTime.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'بیک اپ اور بحالی (Backup)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: hasBackup
                    ? [kKhataInk, const Color(0xFF2D2D2D)]
                    : [const Color(0xFF5A2A10), kKhataPayable],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      hasBackup
                          ? Icons.verified_user_outlined
                          : Icons.warning_amber_rounded,
                      color: kKhataCardBg,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        hasBackup
                            ? 'آپ کا کھاتہ محفوظ ہے'
                            : 'انتباہ: ابھی تک کوئی بیک اپ نہیں بنایا گیا',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hasBackup
                      ? 'آخری بیک اپ: ${widget.lastBackupTime}'
                      : 'محفوظ رہنے کے لیے فوری بیک اپ بنائیں یا روزانہ خودکار بیک اپ فعال رکھیں',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: withAlphaFraction(Colors.white, 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _BannerCount(
                        label: 'کل گاہک',
                        count: '${widget.totalCustomers}',
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: Colors.white24,
                      ),
                      _BannerCount(
                        label: 'کل اندراجات',
                        count: '${widget.totalTransactions}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: kKhataCardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kKhataBorder),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: kKhataInk,
              secondary: const CircleAvatar(
                backgroundColor: kKhataTintCream,
                child: Icon(Icons.autorenew_rounded, color: kKhataInk),
              ),
              title: const Text(
                'روزانہ خودکار بیک اپ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'ایپ کھلتے وقت روزانہ محفوظ کاپی تیار کریں',
                style: TextStyle(fontSize: 12),
              ),
              value: _autoBackup,
              onChanged: (val) {
                setState(() => _autoBackup = val);
                widget.onToggleAutoBackup?.call(val);
              },
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'فوری بیک اپ اور ایکسپورٹ',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _BackupActionCard(
            icon: Icons.backup_outlined,
            tint: kKhataTintCream,
            title: 'مکمل ڈیٹابیس بیک اپ بنائیں',
            subtitle: 'تمام گاہک اور لین دین ایک محفوظ فائل میں محفوظ کریں',
            busy: _busy,
            onTap: () => _runAction(widget.onCreateLocalBackup),
          ),
          _BackupActionCard(
            icon: Icons.table_view_outlined,
            tint: kKhataTintBlue,
            title: 'ایکسل / CSV رپورٹ ایکسپورٹ کریں',
            subtitle: 'گاہکوں اور لین دین کی CSV فائل بیک اپ فولڈر میں بنائیں',
            busy: _busy,
            onTap: () => _runAction(widget.onExportExcelOrCsv),
          ),
          if (widget.onRestoreFromFile != null)
            _BackupActionCard(
              icon: Icons.restore_page_outlined,
              tint: kKhataTintAmber,
              title: 'فائل سے ڈیٹا بحال (Restore) کریں',
              subtitle: 'پہلے سے محفوظ بیک اپ فائل منتخب کر کے کھاتہ واپس لائیں',
              busy: _busy,
              onTap: () => _runAction(widget.onRestoreFromFile!),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'سابقہ بیک اپ فائلیں',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '${widget.history.length} فائلیں',
                style: const TextStyle(color: kKhataTextMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (widget.history.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Column(
                children: [
                  Icon(Icons.folder_off_outlined,
                      size: 42, color: Colors.black38),
                  SizedBox(height: 8),
                  Text('ابھی کوئی بیک اپ تاریخچہ موجود نہیں'),
                ],
              ),
            )
          else
            ...widget.history.map((item) => Card(
                  elevation: 0,
                  color: kKhataCardBg,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: kKhataBorder),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: kKhataTintCream,
                      child: Icon(
                        item.isCloud
                            ? Icons.cloud_done_outlined
                            : Icons.sd_storage_outlined,
                        color: kKhataInk,
                      ),
                    ),
                    title: Text(
                      item.fileName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${item.dateTime} • ${item.sizeText}\nگاہک: ${item.customerCount} | اندراجات: ${item.transactionCount}',
                        style: const TextStyle(fontSize: 12, height: 1.4),
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: _busy ? null : () => _confirmRestore(item),
                      child: const Text(
                        'بحال کریں',
                        style: TextStyle(
                            color: kKhataInk, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                )),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _BannerCount extends StatelessWidget {
  const _BannerCount({required this.label, required this.count});

  final String label;
  final String count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(
            color: kKhataCardBg,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _BackupActionCard extends StatelessWidget {
  const _BackupActionCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final bool busy;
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
        trailing: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_left),
        onTap: busy ? null : onTap,
      ),
    );
  }
}
