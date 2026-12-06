import 'package:flutter/material.dart';
import 'utils.dart';

class CustomerProfile {
  const CustomerProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.groupName,
    required this.openingBalance,
    required this.balance,
    required this.creditLimit,
    this.rating = 5,
    this.lastDate = '',
    this.createdAt = '',
    this.isDeleted = false,
    this.deletedAt = '',
  });

  final String id;
  final String name;
  final String phone;
  final String groupName;
  final num openingBalance;
  final num balance;
  final num creditLimit;
  final int rating;
  final String lastDate;
  final String createdAt;
  final bool isDeleted;
  final String deletedAt;

  bool get isOverLimit => creditLimit > 0 && balance > creditLimit;

  CustomerProfile copyWith({
    String? id,
    String? name,
    String? phone,
    String? groupName,
    num? openingBalance,
    num? balance,
    num? creditLimit,
    int? rating,
    String? lastDate,
    String? createdAt,
    bool? isDeleted,
    String? deletedAt,
  }) {
    return CustomerProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      groupName: groupName ?? this.groupName,
      openingBalance: openingBalance ?? this.openingBalance,
      balance: balance ?? this.balance,
      creditLimit: creditLimit ?? this.creditLimit,
      rating: rating ?? this.rating,
      lastDate: lastDate ?? this.lastDate,
      createdAt: createdAt ?? this.createdAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }
}

class CustomersListScreen extends StatefulWidget {
  const CustomersListScreen({
    super.key,
    required this.customers,
    required this.onSelectCustomer,
    required this.onAddCustomer,
    this.onEditCustomer,
    this.onDeleteCustomer,
  });

  final List<CustomerProfile> customers;
  final void Function(CustomerProfile customer) onSelectCustomer;
  final void Function(CustomerProfile customer) onAddCustomer;
  final void Function(CustomerProfile updated)? onEditCustomer;
  final void Function(CustomerProfile customer)? onDeleteCustomer;

  @override
  State<CustomersListScreen> createState() => _CustomersListScreenState();
}

class _CustomersListScreenState extends State<CustomersListScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedGroup = 'سب';
  int _sortMode = 0; // 0 = حالیہ، 1 = زیادہ بقایا، 2 = نام (الف ب)

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> get _groups {
    final set = <String>{'سب'};
    for (final c in widget.customers) {
      if (c.isDeleted) continue;
      final g = c.groupName.trim();
      if (g.isNotEmpty) set.add(g);
    }
    return set.toList();
  }

  List<CustomerProfile> get _filtered {
    final activeGroups = _groups;
    final effectiveGroup =
        activeGroups.contains(_selectedGroup) ? _selectedGroup : 'سب';
    final list = widget.customers.where((c) {
      if (c.isDeleted) return false;
      final g = c.groupName.trim();
      final matchGroup = effectiveGroup == 'سب' || g == effectiveGroup;
      final q = _query.trim().toLowerCase();
      final matchQuery = q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          g.toLowerCase().contains(q);
      return matchGroup && matchQuery;
    }).toList();

    if (_sortMode == 1) {
      list.sort((a, b) => b.balance.compareTo(a.balance));
    } else if (_sortMode == 2) {
      list.sort((a, b) => a.name.compareTo(b.name));
    }
    return list;
  }

  Future<void> _openCustomerFormSheet({CustomerProfile? existing}) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final groupCtrl = TextEditingController(
        text: existing?.groupName.trim().isNotEmpty == true
            ? existing!.groupName.trim()
            : 'عام گاہک');
    final limitCtrl = TextEditingController(
        text: existing != null ? formatKhataQty(existing.creditLimit) : '0');
    final openingCtrl = TextEditingController(
        text: existing != null ? formatKhataQty(existing.openingBalance) : '0');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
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
                    Text(
                      isEditing ? 'گاہک کی معلومات تبدیل کریں' : 'نیا گاہک شامل کریں',
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'گاہک کا پورا نام',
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
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'فون نمبر',
                        hintText: '03XX-XXXXXXX',
                        filled: true,
                        fillColor: kKhataCardBg,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      validator: (v) {
                        if (!isValidLoosePhone(v ?? '')) {
                          return 'درست فون نمبر درج کریں';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: groupCtrl,
                      decoration: InputDecoration(
                        labelText: 'گروپ / علاقہ',
                        hintText: 'مثلاً محلہ، ہول سیل، مستقل گاہک',
                        filled: true,
                        fillColor: kKhataCardBg,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: openingCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true, signed: true),
                            decoration: InputDecoration(
                              labelText: 'سابقہ بقایا (Opening)',
                              prefixText: 'Rs ',
                              filled: true,
                              fillColor: kKhataCardBg,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            validator: (v) {
                              if (parseKhataNumber(v) == null) {
                                return 'درست رقم درج کریں';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: limitCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: 'ادھار حد (Limit)',
                              prefixText: 'Rs ',
                              filled: true,
                              fillColor: kKhataCardBg,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            validator: (v) {
                              final n = parseKhataNumber(v);
                              if (n == null || n < 0) {
                                return 'درست حد درج کریں';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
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
                          final cleanPhone = phoneCtrl.text.trim();
                          final normPhone = normalizeKhataDigits(cleanPhone)
                              .replaceAll(RegExp(r'[\s\-()]'), '');
                          if (!isEditing &&
                              normPhone.isNotEmpty &&
                              widget.customers.any((c) {
                                if (c.isDeleted) return false;
                                final existingNorm =
                                    normalizeKhataDigits(c.phone.trim())
                                        .replaceAll(RegExp(r'[\s\-()]'), '');
                                return existingNorm == normPhone;
                              })) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'انتباہ: فون نمبر $cleanPhone پہلے سے ایک گاہک کے ساتھ درج ہے'),
                              ),
                            );
                          }
                          final now = DateTime.now();
                          final iso = formatIsoDate(now);
                          final openingVal =
                              parseKhataNumber(openingCtrl.text) ?? 0;
                          final limitVal = parseKhataNumber(limitCtrl.text) ?? 0;
                          final cleanGroup = groupCtrl.text.trim().isEmpty
                              ? 'عام گاہک'
                              : groupCtrl.text.trim();

                          if (isEditing) {
                            final deltaOpening =
                                openingVal - existing.openingBalance;
                            final updated = existing.copyWith(
                              name: nameCtrl.text.trim(),
                              phone: cleanPhone,
                              groupName: cleanGroup,
                              openingBalance: openingVal,
                              balance: existing.balance + deltaOpening,
                              creditLimit: limitVal,
                            );
                            widget.onEditCustomer?.call(updated);
                          } else {
                            widget.onAddCustomer(
                              CustomerProfile(
                                id: now.millisecondsSinceEpoch.toString(),
                                name: nameCtrl.text.trim(),
                                phone: cleanPhone,
                                groupName: cleanGroup,
                                openingBalance: openingVal,
                                balance: openingVal,
                                creditLimit: limitVal,
                                lastDate: iso,
                                createdAt: now.toIso8601String(),
                              ),
                            );
                          }
                          Navigator.of(ctx).pop();
                        },
                        icon: Icon(isEditing
                            ? Icons.save_as_outlined
                            : Icons.person_add_alt_1),
                        label: Text(
                          isEditing ? 'تبدیلی محفوظ کریں' : 'گاہک محفوظ کریں',
                          style: const TextStyle(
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
      phoneCtrl.dispose();
      groupCtrl.dispose();
      limitCtrl.dispose();
      openingCtrl.dispose();
    });
  }

  Future<void> _onLongPressCustomer(CustomerProfile c) async {
    final action = await showModalBottomSheet<String>(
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
            Text(
              c.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (widget.onEditCustomer != null)
              ListTile(
                tileColor: kKhataCardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: kKhataBorder),
                ),
                leading: const Icon(Icons.edit_outlined, color: kKhataInk),
                title: const Text('معلومات تبدیل کریں (Edit)'),
                onTap: () => Navigator.of(ctx).pop('edit'),
              ),
            if (widget.onDeleteCustomer != null) ...[
              const SizedBox(height: 8),
              ListTile(
                tileColor: kKhataCardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: kKhataBorder),
                ),
                leading: const Icon(Icons.delete_outline, color: kKhataPayable),
                title: const Text(
                  'ری سائیکل بن میں بھیجیں (Delete)',
                  style: TextStyle(color: kKhataPayable),
                ),
                onTap: () => Navigator.of(ctx).pop('delete'),
              ),
            ],
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;
    if (action == 'edit') {
      await _openCustomerFormSheet(existing: c);
    } else if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: kKhataCardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('گاہک حذف کریں؟',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text(
            'کیا آپ "${c.name}" کو ری سائیکل بن میں بھیجنا چاہتے ہیں؟ بعد میں وہاں سے بحال کیا جا سکتا ہے۔',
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
        widget.onDeleteCustomer?.call(c);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCustomers =
        widget.customers.where((c) => !c.isDeleted).toList();
    final groups = _groups;
    final effectiveGroup =
        groups.contains(_selectedGroup) ? _selectedGroup : 'سب';
    final items = _filtered;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: Text(
          'گاہکوں کی فہرست (${activeCustomers.length})',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'ترتیب دیں',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (val) => setState(() => _sortMode = val),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 0, child: Text('حالیہ ترتیب')),
              PopupMenuItem(value: 1, child: Text('زیادہ بقایا پہلے')),
              PopupMenuItem(value: 2, child: Text('نام کے لحاظ سے')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        onPressed: () => _openCustomerFormSheet(),
        icon: const Icon(Icons.person_add),
        label: const Text('نیا گاہک'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'نام، فون نمبر یا گروپ تلاش کریں…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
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
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: groups.map((g) {
                final active = effectiveGroup == g;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(g),
                    selected: active,
                    selectedColor: kKhataInk,
                    backgroundColor: kKhataCardBg,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : kKhataTextDark,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) => setState(() => _selectedGroup = g),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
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
                  Icon(Icons.people_outline, size: 46, color: Colors.black38),
                  SizedBox(height: 8),
                  Text('کوئی گاہک نہیں ملا',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text(
                    'نیا گاہک شامل کرنے کے لیے نیچے بٹن دبائیں، یا ترمیم/حذف کے لیے کارڈ کو دبا کر رکھیں',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kKhataTextMuted, fontSize: 12),
                  ),
                ],
              ),
            )
          else
            ...items.map((c) {
              final color = c.balance > 0
                  ? kKhataReceivable
                  : c.balance < 0
                      ? kKhataPayable
                      : kKhataTextMuted;
              final cleanGroup = c.groupName.trim();
              final subtitleParts = <String>[
                if (cleanGroup.isNotEmpty) cleanGroup,
                if (c.phone.trim().isNotEmpty) c.phone.trim(),
                if (c.lastDate.trim().isNotEmpty) 'آخری: ${c.lastDate.trim()}',
              ];
              return Card(
                elevation: 0,
                color: kKhataCardBg,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: c.isOverLimit ? kKhataPayable : kKhataBorder,
                  ),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: kKhataTintCream,
                    child: Text(
                      c.name.trim().isNotEmpty
                          ? c.name.trim().characters.first
                          : '؟',
                      style: const TextStyle(
                          color: kKhataInk, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(c.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      if (c.isOverLimit)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: kKhataTintAmber,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'حد سے زائد',
                            style: TextStyle(
                              color: kKhataPayable,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    subtitleParts.join(' • '),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatKhataMoney(c.balance.abs()),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        c.balance > 0
                            ? 'لینے ہیں'
                            : c.balance < 0
                                ? 'دینے ہیں'
                                : 'برابر',
                        style: const TextStyle(
                            fontSize: 11, color: kKhataTextMuted),
                      ),
                    ],
                  ),
                  onTap: () => widget.onSelectCustomer(c),
                  onLongPress: () => _onLongPressCustomer(c),
                ),
              );
            }),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
