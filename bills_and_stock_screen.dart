import 'package:flutter/material.dart';
import 'utils.dart';

class StockItem {
  const StockItem({
    required this.id,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.costPrice,
    required this.salePrice,
    this.lowStockThreshold = 5,
  });

  final String id;
  final String name;
  final String unit;
  final num quantity;
  final num costPrice;
  final num salePrice;
  final num lowStockThreshold;

  bool get isLowStock => quantity <= lowStockThreshold;

  StockItem copyWith({
    String? id,
    String? name,
    String? unit,
    num? quantity,
    num? costPrice,
    num? salePrice,
    num? lowStockThreshold,
  }) {
    return StockItem(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      costPrice: costPrice ?? this.costPrice,
      salePrice: salePrice ?? this.salePrice,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
    );
  }
}

class BillLineItem {
  const BillLineItem({
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
  });

  final String itemName;
  final num quantity;
  final num unitPrice;

  num get lineTotal => quantity * unitPrice;
}

class CustomerBill {
  const CustomerBill({
    required this.id,
    required this.billNumber,
    required this.customerName,
    required this.date,
    required this.items,
    required this.paidAmount,
  });

  final String id;
  final String billNumber;
  final String customerName;
  final String date;
  final List<BillLineItem> items;
  final num paidAmount;

  num get totalAmount =>
      items.fold<num>(0, (sum, item) => sum + item.lineTotal);

  num get remainingUdhaar => totalAmount - paidAmount;
}

class BillsAndStockScreen extends StatefulWidget {
  const BillsAndStockScreen({
    super.key,
    required this.stockItems,
    required this.bills,
    required this.onAddStockItem,
    required this.onUpdateStockQuantity,
    required this.onCreateBill,
  });

  final List<StockItem> stockItems;
  final List<CustomerBill> bills;
  final void Function(StockItem item) onAddStockItem;
  final void Function(String itemId, num delta) onUpdateStockQuantity;
  final void Function(CustomerBill bill) onCreateBill;

  @override
  State<BillsAndStockScreen> createState() => _BillsAndStockScreenState();
}

class _BillsAndStockScreenState extends State<BillsAndStockScreen> {
  int _tabIndex = 0;

  num get _totalStockValue => widget.stockItems
      .fold<num>(0, (sum, item) => sum + (item.quantity * item.costPrice));

  int get _lowStockCount =>
      widget.stockItems.where((item) => item.isLowStock).length;

  Future<void> _openAddStockSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'عدد');
    final qtyCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final saleCtrl = TextEditingController();
    final thresholdCtrl = TextEditingController(text: '5');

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
                      'نیا سامان اسٹاک میں شامل کریں',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'آئٹم / سامان کا نام',
                        hintText: 'مثلاً چینی، چاول، صابن',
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
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: qtyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: 'مقدار',
                              filled: true,
                              fillColor: kKhataCardBg,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            validator: (v) {
                              final n = parseKhataNumber(v);
                              if (n == null || n < 0) {
                                return 'درست مقدار لکھیں';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: unitCtrl,
                            decoration: InputDecoration(
                              labelText: 'اکائی (Unit)',
                              hintText: 'کلو / عدد / بوری',
                              filled: true,
                              fillColor: kKhataCardBg,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: costCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: 'قیمتِ خرید',
                              prefixText: 'Rs ',
                              filled: true,
                              fillColor: kKhataCardBg,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            validator: (v) {
                              final n = parseKhataNumber(v);
                              if (n == null || n < 0) {
                                return 'قیمت درج کریں';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: saleCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: 'قیمتِ فروخت',
                              prefixText: 'Rs ',
                              filled: true,
                              fillColor: kKhataCardBg,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            validator: (v) {
                              final n = parseKhataNumber(v);
                              if (n == null || n <= 0) {
                                return 'قیمت درج کریں';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: thresholdCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'کم اسٹاک تنبیہ حد (Low Stock Alert)',
                        filled: true,
                        fillColor: kKhataCardBg,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      validator: (v) {
                        final n = parseKhataNumber(v);
                        if (n == null || n < 0) {
                          return 'درست حد لکھیں';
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
                          widget.onAddStockItem(
                            StockItem(
                              id: DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              name: nameCtrl.text.trim(),
                              unit: unitCtrl.text.trim().isEmpty
                                  ? 'عدد'
                                  : unitCtrl.text.trim(),
                              quantity: parseKhataNumber(qtyCtrl.text) ?? 0,
                              costPrice: parseKhataNumber(costCtrl.text) ?? 0,
                              salePrice: parseKhataNumber(saleCtrl.text) ?? 0,
                              lowStockThreshold:
                                  parseKhataNumber(thresholdCtrl.text) ?? 5,
                            ),
                          );
                          setState(() {});
                          Navigator.of(sheetCtx).pop();
                        },
                        icon: const Icon(Icons.inventory_2_outlined),
                        label: const Text(
                          'اسٹاک محفوظ کریں',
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
      unitCtrl.dispose();
      qtyCtrl.dispose();
      costCtrl.dispose();
      saleCtrl.dispose();
      thresholdCtrl.dispose();
    });
  }

  Future<void> _openCreateBillSheet() async {
    final formKey = GlobalKey<FormState>();
    final customerCtrl = TextEditingController();
    final itemCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();
    final paidCtrl = TextEditingController(text: '0');
    final List<BillLineItem> lines = [];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final subTotal =
                lines.fold<num>(0, (sum, l) => sum + l.lineTotal);

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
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
                          'نیا بل / پرچی بنائیں',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: customerCtrl,
                          decoration: InputDecoration(
                            labelText: 'گاہک کا نام',
                            hintText: 'مثلاً طارق محمود یا نقد گاہک',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'گاہک کا نام درج کریں'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        const Text('آئٹم شامل کریں',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: itemCtrl,
                          decoration: InputDecoration(
                            labelText: 'چیز کا نام',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: qtyCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                  labelText: 'تعداد',
                                  filled: true,
                                  fillColor: kKhataCardBg,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: priceCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                  labelText: 'فی نرخ',
                                  prefixText: 'Rs ',
                                  filled: true,
                                  fillColor: kKhataCardBg,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: kKhataInk,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 16),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: () {
                                final name = itemCtrl.text.trim();
                                final q = parseKhataNumber(qtyCtrl.text) ?? 0;
                                final p = parseKhataNumber(priceCtrl.text) ?? 0;
                                if (name.isEmpty || q <= 0 || p <= 0) return;
                                setModalState(() {
                                  lines.add(BillLineItem(
                                    itemName: name,
                                    quantity: q,
                                    unitPrice: p,
                                  ));
                                  itemCtrl.clear();
                                  qtyCtrl.text = '1';
                                  priceCtrl.clear();
                                });
                              },
                              child: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        if (lines.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: kKhataCardBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: kKhataBorder),
                            ),
                            child: Column(
                              children: [
                                ...lines.map((l) => Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 3),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                              '${l.itemName} (${formatKhataQty(l.quantity)} × ${formatKhataMoney(l.unitPrice)})'),
                                          Text(formatKhataMoney(l.lineTotal),
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    )),
                                const Divider(),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('کل بل رقم',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Text(formatKhataMoney(subTotal),
                                        style: const TextStyle(
                                            color: kKhataInk,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: paidCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: 'نقد وصول شدہ رقم',
                            prefixText: 'Rs ',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          validator: (v) {
                            final paid = parseKhataNumber(v);
                            if (paid == null || paid < 0) {
                              return 'درست رقم درج کریں';
                            }
                            if (paid > subTotal) {
                              return 'وصول شدہ رقم کل بل سے زیادہ نہیں ہو سکتی';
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
                            onPressed: lines.isEmpty
                                ? null
                                : () {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    final now = DateTime.now();
                                    final paidVal =
                                        parseKhataNumber(paidCtrl.text) ?? 0;
                                    final bill = CustomerBill(
                                      id: now.millisecondsSinceEpoch
                                          .toString(),
                                      billNumber:
                                          'INV-${widget.bills.length + 101}-${now.millisecondsSinceEpoch % 10000}',
                                      customerName: customerCtrl.text.trim(),
                                      date: formatIsoDate(now),
                                      items: List.of(lines),
                                      paidAmount: paidVal,
                                    );
                                    widget.onCreateBill(bill);
                                    setState(() {});
                                    Navigator.of(sheetCtx).pop();
                                  },
                            icon: const Icon(Icons.receipt_long_outlined),
                            label: const Text(
                              'بل محفوظ کریں',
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
      customerCtrl.dispose();
      itemCtrl.dispose();
      qtyCtrl.dispose();
      priceCtrl.dispose();
      paidCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text(
          'بل اور اسٹاک (Bills & Stock)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        onPressed:
            _tabIndex == 0 ? _openCreateBillSheet : _openAddStockSheet,
        icon: Icon(_tabIndex == 0 ? Icons.receipt_long : Icons.add_box),
        label: Text(_tabIndex == 0 ? 'نیا بل بنائیں' : 'نیا اسٹاک'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _TopCard(
                  title: 'اسٹاک کی مالیت',
                  value: formatKhataMoney(_totalStockValue),
                  color: kKhataInk,
                  icon: Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TopCard(
                  title: 'کم اسٹاک آئٹمز',
                  value: '$_lowStockCount آئٹم',
                  color: kKhataPayable,
                  icon: Icons.warning_amber_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment<int>(
                value: 0,
                label: Text('بل / انوائس'),
                icon: Icon(Icons.receipt_long_outlined),
              ),
              ButtonSegment<int>(
                value: 1,
                label: Text('اسٹاک / مال'),
                icon: Icon(Icons.inventory_outlined),
              ),
            ],
            selected: {_tabIndex},
            onSelectionChanged: (v) => setState(() => _tabIndex = v.first),
          ),
          const SizedBox(height: 14),
          if (_tabIndex == 0) ...[
            if (widget.bills.isEmpty)
              const _EmptyStateBox(
                icon: Icons.receipt_long_outlined,
                title: 'ابھی کوئی بل نہیں بنایا گیا',
                subtitle: 'گاہک کے لیے آئٹم وار بل بنانے کے لیے نیچے بٹن دبائیں',
              )
            else
              ...widget.bills.map((bill) => Card(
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
                      leading: const CircleAvatar(
                        backgroundColor: kKhataTintCream,
                        child: Icon(Icons.receipt_outlined, color: kKhataInk),
                      ),
                      title: Text(
                        '${bill.customerName} (${bill.billNumber})',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${bill.date} • ${bill.items.length} آئٹمز\nوصول: ${formatKhataMoney(bill.paidAmount)} | بقایا: ${formatKhataMoney(bill.remainingUdhaar)}',
                        style: const TextStyle(fontSize: 12, height: 1.4),
                      ),
                      trailing: Text(
                        formatKhataMoney(bill.totalAmount),
                        style: const TextStyle(
                          color: kKhataInk,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  )),
          ] else ...[
            if (widget.stockItems.isEmpty)
              const _EmptyStateBox(
                icon: Icons.inventory_2_outlined,
                title: 'اسٹاک میں کوئی سامان درج نہیں',
                subtitle: 'دکان کا مال اور مقدار درج کرنے کے لیے نیچے بٹن دبائیں',
              )
            else
              ...widget.stockItems.map((item) => Card(
                    elevation: 0,
                    color: kKhataCardBg,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: item.isLowStock ? kKhataPayable : kKhataBorder,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 8),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(item.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ),
                          if (item.isLowStock)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: kKhataTintAmber,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'کم اسٹاک',
                                style: TextStyle(
                                    color: kKhataPayable,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        'موجودہ: ${formatKhataQty(item.quantity)} ${item.unit} • فروخت نرخ: ${formatKhataMoney(item.salePrice)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: item.quantity > 0
                                ? () {
                                    final num step =
                                        item.quantity >= 1 ? 1 : item.quantity;
                                    widget.onUpdateStockQuantity(
                                        item.id, -step);
                                    setState(() {});
                                  }
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          IconButton(
                            onPressed: () {
                              widget.onUpdateStockQuantity(item.id, 1);
                              setState(() {});
                            },
                            icon: const Icon(Icons.add_circle_outline,
                                color: kKhataInk),
                          ),
                        ],
                      ),
                    ),
                  )),
          ],
          const SizedBox(height: 85),
        ],
      ),
    );
  }
}

class _TopCard extends StatelessWidget {
  const _TopCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String title;
  final String value;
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
            child: Text(value,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w800, fontSize: 18)),
          ),
        ],
      ),
    );
  }
}

class _EmptyStateBox extends StatelessWidget {
  const _EmptyStateBox({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: kKhataCardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kKhataBorder),
      ),
      child: Column(
        children: [
          Icon(icon, size: 46, color: Colors.black38),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kKhataTextMuted)),
        ],
      ),
    );
  }
}
