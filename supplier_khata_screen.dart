import 'package:flutter/material.dart';
import 'utils.dart';

class SupplierAccount {
  const SupplierAccount({
    required this.id,
    required this.name,
    required this.companyName,
    required this.phone,
    required this.totalPurchased,
    required this.totalPaid,
    this.lastActivity = '',
  });

  final String id;
  final String name;
  final String companyName;
  final String phone;
  final num totalPurchased;
  final num totalPaid;
  final String lastActivity;

  num get balanceDue => totalPurchased - totalPaid;

  SupplierAccount copyWith({
    String? id,
    String? name,
    String? companyName,
    String? phone,
    num? totalPurchased,
    num? totalPaid,
    String? lastActivity,
  }) {
    return SupplierAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      companyName: companyName ?? this.companyName,
      phone: phone ?? this.phone,
      totalPurchased: totalPurchased ?? this.totalPurchased,
      totalPaid: totalPaid ?? this.totalPaid,
      lastActivity: lastActivity ?? this.lastActivity,
    );
  }
}

class SupplierKhataScreen extends StatefulWidget {
  const SupplierKhataScreen({
    super.key,
    required this.suppliers,
    required this.onAddSupplier,
    this.onSelectSupplier,
    this.onRecordSupplierEntry,
  });

  final List<SupplierAccount> suppliers;
  final void Function(SupplierAccount supplier) onAddSupplier;
  final void Function(SupplierAccount supplier)? onSelectSupplier;
  final void Function({
    required String supplierId,
    required num amount,
    required bool isPurchase,
    required String date,
    required String note,
  })? onRecordSupplierEntry;

  @override
  State<SupplierKhataScreen> createState() => _SupplierKhataScreenState();
}

class _SupplierKhataScreenState extends State<SupplierKhataScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  int _filterMode = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SupplierAccount> get _filteredSuppliers {
    return widget.suppliers.where((s) {
      final matchesText = _query.trim().isEmpty ||
          s.name.toLowerCase().contains(_query.trim().toLowerCase()) ||
          s.companyName.toLowerCase().contains(_query.trim().toLowerCase()) ||
          s.phone.toLowerCase().contains(_query.trim().toLowerCase());
      if (!matchesText) return false;
      if (_filterMode == 1) return s.balanceDue > 0;
      if (_filterMode == 2) return s.balanceDue <= 0;
      return true;
    }).toList();
  }

  num get _totalPayableToSuppliers => widget.suppliers
      .where((s) => s.balanceDue > 0)
      .fold<num>(0, (sum, s) => sum + s.balanceDue);

  num get _totalAdvancePaid => widget.suppliers
      .where((s) => s.balanceDue < 0)
      .fold<num>(0, (sum, s) => sum + s.balanceDue.abs());

  Future<void> _openSupplierEntrySheet(SupplierAccount supplier) async {
    if (widget.onRecordSupplierEntry == null) {
      widget.onSelectSupplier?.call(supplier);
      return;
    }
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime pickedDate = DateTime.now();
    bool isPurchase = true;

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
                          '${supplier.name} — سپلائر کھاتہ اندراج',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'موجودہ بقایا: ${formatKhataMoney(supplier.balanceDue)}',
                          style: const TextStyle(
                              color: kKhataTextMuted, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('مال لیا (خریداری)'),
                              icon: Icon(Icons.inventory_2_outlined),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('ادائیگی کی'),
                              icon: Icon(Icons.payments_outlined),
                            ),
                          ],
                          selected: {isPurchase},
                          onSelectionChanged: (val) =>
                              setModalState(() => isPurchase = val.first),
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
                            labelText: 'تفصیل / بل نمبر (اختیاری)',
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
                              widget.onRecordSupplierEntry!(
                                supplierId: supplier.id,
                                amount: parseKhataNumber(amountCtrl.text) ?? 0,
                                isPurchase: isPurchase,
                                date: formatIsoDate(pickedDate),
                                note: noteCtrl.text.trim(),
                              );
                              setState(() {});
                              widget.onSelectSupplier?.call(supplier);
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

  Future<void> _openAddSupplierSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final companyCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final openingDueCtrl = TextEditingController(text: '0');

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
                      'نیا سپلائر / تاجر شامل کریں',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'سپلائر کا نام',
                        hintText: 'مثلاً حاجی عبدالمجید',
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
                      controller: companyCtrl,
                      decoration: InputDecoration(
                        labelText: 'دکان / کمپنی کا نام (اختیاری)',
                        hintText: 'مثلاً مدینہ ہول سیل ٹریڈرز',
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
                      controller: openingDueCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                      decoration: InputDecoration(
                        labelText: 'سابقہ واجب الادا رقم (ایڈوانس ہو تو - لکھیں)',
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
                          final supplier = SupplierAccount(
                            id: DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
                            name: nameCtrl.text.trim(),
                            companyName: companyCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            totalPurchased:
                                parseKhataNumber(openingDueCtrl.text) ?? 0,
                            totalPaid: 0,
                            lastActivity: formatIsoDate(DateTime.now()),
                          );
                          widget.onAddSupplier(supplier);
                          setState(() {});
                          Navigator.of(sheetCtx).pop();
                        },
                        icon: const Icon(Icons.store_mall_directory_outlined),
                        label: const Text(
                          'سپلائر محفوظ کریں',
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
      companyCtrl.dispose();
      phoneCtrl.dispose();
      openingDueCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredSuppliers;

    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'سپلائر کھاتہ (Suppliers)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        onPressed: _openAddSupplierSheet,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('نیا سپلائر'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _SupplierStatCard(
                  title: 'سپلائرز کو دینے ہیں',
                  amount: formatKhataMoney(_totalPayableToSuppliers),
                  color: kKhataPayable,
                  icon: Icons.call_made_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SupplierStatCard(
                  title: 'ایڈوانس جمع شدہ',
                  amount: formatKhataMoney(_totalAdvancePaid),
                  color: kKhataReceivable,
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _query = val),
            decoration: InputDecoration(
              hintText: 'سپلائر، کمپنی یا فون نمبر تلاش کریں…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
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
          const SizedBox(height: 12),
          Row(
            children: [
              ChoiceChip(
                label: Text('سب (${widget.suppliers.length})'),
                selected: _filterMode == 0,
                selectedColor: kKhataInk,
                backgroundColor: kKhataCardBg,
                labelStyle: TextStyle(
                    color: _filterMode == 0 ? Colors.white : kKhataTextDark,
                    fontWeight: FontWeight.bold),
                onSelected: (_) => setState(() => _filterMode = 0),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('واجب الادا'),
                selected: _filterMode == 1,
                selectedColor: kKhataInk,
                backgroundColor: kKhataCardBg,
                labelStyle: TextStyle(
                    color: _filterMode == 1 ? Colors.white : kKhataTextDark,
                    fontWeight: FontWeight.bold),
                onSelected: (_) => setState(() => _filterMode = 1),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('حساب برابر'),
                selected: _filterMode == 2,
                selectedColor: kKhataInk,
                backgroundColor: kKhataCardBg,
                labelStyle: TextStyle(
                    color: _filterMode == 2 ? Colors.white : kKhataTextDark,
                    fontWeight: FontWeight.bold),
                onSelected: (_) => setState(() => _filterMode = 2),
              ),
            ],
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
                  Icon(Icons.local_shipping_outlined,
                      size: 46, color: Colors.black38),
                  SizedBox(height: 10),
                  Text('کوئی سپلائر ریکارڈ نہیں ملا',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text(
                    'ہول سیل یا مال خریدنے والے تاجر کا کھاتہ شامل کرنے کے لیے نیچے بٹن دبائیں',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kKhataTextMuted),
                  ),
                ],
              ),
            )
          else
            ...list.map((supplier) {
              final due = supplier.balanceDue;
              final statusColor = due > 0
                  ? kKhataPayable
                  : due < 0
                      ? kKhataReceivable
                      : kKhataTextMuted;

              final meta = [
                if (supplier.companyName.isNotEmpty) supplier.companyName,
                if (supplier.phone.isNotEmpty) supplier.phone,
                if (supplier.lastActivity.isNotEmpty) supplier.lastActivity,
              ].join(' • ');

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
                  leading: const CircleAvatar(
                    radius: 24,
                    backgroundColor: kKhataTintCream,
                    child:
                        Icon(Icons.local_shipping_outlined, color: kKhataInk),
                  ),
                  title: Text(
                    supplier.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(meta.isEmpty ? 'تفصیل درج نہیں' : meta),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatKhataMoney(due.abs()),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        due > 0
                            ? 'دینے ہیں'
                            : due < 0
                                ? 'ایڈوانس'
                                : 'برابر',
                        style: const TextStyle(
                            fontSize: 11, color: kKhataTextMuted),
                      ),
                    ],
                  ),
                  onTap: () => _openSupplierEntrySheet(supplier),
                ),
              );
            }),
          const SizedBox(height: 85),
        ],
      ),
    );
  }
}

class _SupplierStatCard extends StatelessWidget {
  const _SupplierStatCard({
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
