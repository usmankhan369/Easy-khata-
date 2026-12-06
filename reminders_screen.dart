import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'utils.dart';

class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.amount,
    required this.isReceivable,
    required this.dueDate,
    this.note = '',
    this.isCompleted = false,
  });

  final String id;
  final String customerName;
  final String phone;
  final num amount;
  final bool isReceivable; // true = گاہک سے لینے ہیں، false = گاہک کو دینے ہیں
  final String dueDate;
  final String note;
  final bool isCompleted;

  ReminderItem copyWith({
    String? id,
    String? customerName,
    String? phone,
    num? amount,
    bool? isReceivable,
    String? dueDate,
    String? note,
    bool? isCompleted,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      phone: phone ?? this.phone,
      amount: amount ?? this.amount,
      isReceivable: isReceivable ?? this.isReceivable,
      dueDate: dueDate ?? this.dueDate,
      note: note ?? this.note,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({
    super.key,
    required this.reminders,
    required this.onAddReminder,
    required this.onToggleComplete,
    this.onDeleteReminder,
    this.onSendReminderAction,
  });

  final List<ReminderItem> reminders;
  final void Function(ReminderItem reminder) onAddReminder;
  final void Function(String id, bool isCompleted) onToggleComplete;
  final void Function(String id)? onDeleteReminder;
  final void Function(ReminderItem reminder)? onSendReminderAction;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  int _selectedFilter = 0; // 0 = سب، 1 = واجب الوصول، 2 = واجب الادا، 3 = مکمل

  bool _isOverdue(ReminderItem item) {
    if (item.isCompleted) return false;
    final parsed = DateTime.tryParse(item.dueDate);
    if (parsed == null) return false;
    return startOfDay(parsed).isBefore(startOfDay(DateTime.now()));
  }

  List<ReminderItem> get _filteredReminders {
    final list = widget.reminders.where((item) {
      if (_selectedFilter == 1) return !item.isCompleted && item.isReceivable;
      if (_selectedFilter == 2) return !item.isCompleted && !item.isReceivable;
      if (_selectedFilter == 3) return item.isCompleted;
      return true;
    }).toList();
    list.sort((a, b) {
      final da = DateTime.tryParse(a.dueDate) ?? DateTime(2999);
      final db = DateTime.tryParse(b.dueDate) ?? DateTime(2999);
      return da.compareTo(db);
    });
    return list;
  }

  num get _pendingReceivable => widget.reminders
      .where((r) => !r.isCompleted && r.isReceivable)
      .fold<num>(0, (sum, r) => sum + r.amount);

  num get _pendingPayable => widget.reminders
      .where((r) => !r.isCompleted && !r.isReceivable)
      .fold<num>(0, (sum, r) => sum + r.amount);

  Future<void> _defaultCopyReminder(ReminderItem item) async {
    final directionText = item.isReceivable
        ? 'آپ کے ذمے ${formatKhataMoney(item.amount)} واجب الوصول ہیں'
        : 'آپ کو ${formatKhataMoney(item.amount)} ادا کرنے ہیں';
    final msg =
        'السلام علیکم ${item.customerName}، یاد دہانی: مقررہ تاریخ (${item.dueDate}) کے مطابق $directionText${item.note.isNotEmpty ? ' (${item.note})' : ''}۔';
    await Clipboard.setData(ClipboardData(text: msg));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('یاد دہانی کا پیغام کلپ بورڈ میں کاپی ہو گیا')),
    );
  }

  Future<void> _confirmDeleteReminder(ReminderItem item) async {
    if (widget.onDeleteReminder == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kKhataCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('یاد دہانی حذف کریں؟',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content:
            Text('کیا آپ "${item.customerName}" کی یاد دہانی ختم کرنا چاہتے ہیں؟'),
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
    if (ok == true) {
      widget.onDeleteReminder!(item.id);
      setState(() {});
    }
  }

  Future<void> _openAddReminderSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    DateTime pickedDate = DateTime.now().add(const Duration(days: 3));
    bool isReceivable = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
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
                        const Text(
                          'نئی یاد دہانی شامل کریں',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('وصول کرنی ہے'),
                              icon: Icon(Icons.call_received_rounded),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('دینی ہے'),
                              icon: Icon(Icons.call_made_rounded),
                            ),
                          ],
                          selected: {isReceivable},
                          onSelectionChanged: (val) {
                            setModalState(() => isReceivable = val.first);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: nameController,
                          decoration: InputDecoration(
                            labelText: 'گاہک کا نام',
                            hintText: 'مثلاً بلال احمد',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'نام درج کریں'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'فون نمبر (اختیاری)',
                            hintText: '03XX-XXXXXXX',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (v) => !isValidLoosePhone(v ?? '')
                              ? 'درست فون نمبر درج کریں'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: 'رقم',
                            prefixText: 'Rs ',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (v) {
                            final parsed = parseKhataNumber(v);
                            if (parsed == null || parsed <= 0) {
                              return 'درست رقم درج کریں';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: pickedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (date != null) {
                              setModalState(() => pickedDate = date);
                            }
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'مقررہ تاریخ',
                              filled: true,
                              fillColor: kKhataCardBg,
                              prefixIcon: const Icon(Icons.event),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(formatDisplayDate(pickedDate)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: noteController,
                          decoration: InputDecoration(
                            labelText: 'نوٹ (اختیاری)',
                            hintText: 'مثلاً قسط یا بل کا حوالہ',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: kKhataInk,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              if (!formKey.currentState!.validate()) return;
                              final item = ReminderItem(
                                id: DateTime.now()
                                    .millisecondsSinceEpoch
                                    .toString(),
                                customerName: nameController.text.trim(),
                                phone: phoneController.text.trim(),
                                amount:
                                    parseKhataNumber(amountController.text) ?? 0,
                                isReceivable: isReceivable,
                                dueDate: formatIsoDate(pickedDate),
                                note: noteController.text.trim(),
                              );
                              widget.onAddReminder(item);
                              setState(() {});
                              Navigator.of(sheetContext).pop();
                            },
                            icon: const Icon(Icons.notifications_active_outlined),
                            label: const Text(
                              'یاد دہانی محفوظ کریں',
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
      nameController.dispose();
      phoneController.dispose();
      amountController.dispose();
      noteController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredReminders;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'یاد دہانیاں (Reminders)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        onPressed: _openAddReminderSheet,
        icon: const Icon(Icons.add_alert_outlined),
        label: const Text('نئی یاد دہانی'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _ReminderSummaryCard(
                  title: 'باقی وصولی',
                  amount: formatKhataMoney(_pendingReceivable),
                  color: kKhataReceivable,
                  icon: Icons.call_received_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ReminderSummaryCard(
                  title: 'باقی ادائیگی',
                  amount: formatKhataMoney(_pendingPayable),
                  color: kKhataPayable,
                  icon: Icons.call_made_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipButton(
                  label: 'سب',
                  selected: _selectedFilter == 0,
                  onTap: () => setState(() => _selectedFilter = 0),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'لینے ہیں',
                  selected: _selectedFilter == 1,
                  onTap: () => setState(() => _selectedFilter = 1),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'دینے ہیں',
                  selected: _selectedFilter == 2,
                  onTap: () => setState(() => _selectedFilter = 2),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'مکمل',
                  selected: _selectedFilter == 3,
                  onTap: () => setState(() => _selectedFilter = 3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Column(
                children: [
                  Icon(Icons.notifications_none_rounded,
                      size: 46, color: Colors.black38),
                  SizedBox(height: 10),
                  Text('اس زمرے میں کوئی یاد دہانی موجود نہیں',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text(
                    'نئی تاریخ یا رقم کی یاد دہانی کے لیے نیچے بٹن دبائیں',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kKhataTextMuted),
                  ),
                ],
              ),
            )
          else
            ...items.map((item) {
              final overdue = _isOverdue(item);
              final accent = item.isCompleted
                  ? Colors.grey
                  : overdue
                      ? Colors.red.shade700
                      : item.isReceivable
                          ? kKhataReceivable
                          : kKhataPayable;

              return Card(
                elevation: 0,
                color: kKhataCardBg,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: overdue ? Colors.red.shade400 : kKhataBorder,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            activeColor: kKhataInk,
                            value: item.isCompleted,
                            onChanged: (val) {
                              widget.onToggleComplete(item.id, val ?? false);
                              setState(() {});
                            },
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.customerName,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: overdue
                                              ? Colors.red.shade700
                                              : null,
                                          decoration: item.isCompleted
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                    ),
                                    if (overdue)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade50,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'مدت گزر گئی',
                                          style: TextStyle(
                                            color: Colors.red.shade700,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'تاریخ: ${item.dueDate}${item.phone.isNotEmpty ? ' • ${item.phone}' : ''}',
                                  style: TextStyle(
                                    color: overdue
                                        ? Colors.red.shade700
                                        : kKhataTextMuted,
                                    fontSize: 13,
                                    fontWeight: overdue
                                        ? FontWeight.w700
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatKhataMoney(item.amount),
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                item.isReceivable ? 'وصولی' : 'ادائیگی',
                                style: const TextStyle(
                                    fontSize: 11, color: kKhataTextMuted),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (item.note.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Text(
                            'نوٹ: ${item.note}',
                            style: const TextStyle(color: kKhataTextDark),
                          ),
                        ),
                      ],
                      const Divider(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (!item.isCompleted)
                            TextButton.icon(
                              onPressed: () {
                                if (widget.onSendReminderAction != null) {
                                  widget.onSendReminderAction!(item);
                                } else {
                                  _defaultCopyReminder(item);
                                }
                              },
                              icon: const Icon(Icons.copy_all_outlined,
                                  size: 18, color: kKhataInk),
                              label: const Text(
                                'یاد دہانی بھیجیں',
                                style: TextStyle(
                                    color: kKhataInk,
                                    fontWeight: FontWeight.bold),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          if (widget.onDeleteReminder != null)
                            TextButton.icon(
                              onPressed: () => _confirmDeleteReminder(item),
                              icon: Icon(Icons.delete_outline,
                                  size: 18, color: Colors.red.shade700),
                              label: Text(
                                'حذف کریں',
                                style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                    ],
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

class _ReminderSummaryCard extends StatelessWidget {
  const _ReminderSummaryCard({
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

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: kKhataInk,
      backgroundColor: kKhataCardBg,
      labelStyle: TextStyle(
        color: selected ? Colors.white : kKhataTextDark,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
