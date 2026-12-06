import 'package:flutter/material.dart';
import 'utils.dart';

class ShopProfile {
  const ShopProfile({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    this.isActive = false,
  });

  final String id;
  final String name;
  final String address;
  final String phone;
  final bool isActive;
}

class StaffAccessMember {
  const StaffAccessMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.roleLabel,
    required this.canAddTransaction,
    required this.canDeleteEntry,
    required this.canViewReports,
    this.isEnabled = true,
  });

  final String id;
  final String name;
  final String phone;
  final String roleLabel;
  final bool canAddTransaction;
  final bool canDeleteEntry;
  final bool canViewReports;
  final bool isEnabled;
}

class SettingsAndSecurityScreen extends StatefulWidget {
  const SettingsAndSecurityScreen({
    super.key,
    required this.shops,
    required this.activeShopId,
    required this.onSwitchShop,
    required this.onAddShop,
    required this.staffMembers,
    required this.onAddStaffMember,
    required this.onToggleStaffStatus,
    this.pinLockEnabled = false,
    this.biometricEnabled = false,
    this.onSavePinLock,
    this.onToggleBiometric,
    this.onVerifyCurrentPin,
    this.onOpenBackupScreen,
  });

  final List<ShopProfile> shops;
  final String activeShopId;
  final void Function(String shopId) onSwitchShop;
  final void Function(ShopProfile shop) onAddShop;
  final List<StaffAccessMember> staffMembers;
  final void Function(StaffAccessMember member) onAddStaffMember;
  final void Function(String memberId, bool isEnabled) onToggleStaffStatus;
  final bool pinLockEnabled;
  final bool biometricEnabled;
  final void Function(bool enabled, String? newPin)? onSavePinLock;
  final ValueChanged<bool>? onToggleBiometric;
  final bool Function(String candidatePin)? onVerifyCurrentPin;
  final VoidCallback? onOpenBackupScreen;

  @override
  State<SettingsAndSecurityScreen> createState() =>
      _SettingsAndSecurityScreenState();
}

class _SettingsAndSecurityScreenState extends State<SettingsAndSecurityScreen> {
  late bool _pinEnabled;

  @override
  void initState() {
    super.initState();
    _pinEnabled = widget.pinLockEnabled;
  }

  @override
  void didUpdateWidget(covariant SettingsAndSecurityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pinLockEnabled != widget.pinLockEnabled) {
      _pinEnabled = widget.pinLockEnabled;
    }
  }

  Future<bool> _askAndVerifyCurrentPin(String title) async {
    if (widget.onVerifyCurrentPin == null) return true;
    final currentCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? errorMsg;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: kKhataCardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: currentCtrl,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'موجودہ 4 ہندسوں کا PIN',
                errorText: errorMsg,
                filled: true,
                fillColor: kKhataCreamBg,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              validator: (v) {
                final clean = normalizeKhataDigits((v ?? '').trim());
                if (clean.length != 4) return 'پورا 4 ہندسوں کا PIN لکھیں';
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('منسوخ کریں'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kKhataInk),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final clean = normalizeKhataDigits(currentCtrl.text.trim());
                if (widget.onVerifyCurrentPin!(clean)) {
                  Navigator.of(ctx).pop(true);
                } else {
                  setDialogState(() => errorMsg = 'موجودہ PIN درست نہیں ہے');
                }
              },
              child: const Text('تصدیق کریں'),
            ),
          ],
        ),
      ),
    );

    Future<void>.delayed(const Duration(milliseconds: 500), () {
      currentCtrl.dispose();
    });
    return ok == true;
  }

  Future<void> _openSetPinDialog({bool requireCurrent = false}) async {
    if (requireCurrent && _pinEnabled) {
      final verified = await _askAndVerifyCurrentPin(
          'PIN تبدیل کرنے سے پہلے موجودہ PIN لکھیں');
      if (!verified || !mounted) return;
    }

    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final savedPin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kKhataCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('4 ہندسوں کا PIN لاک لگائیں',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: pinCtrl,
                obscureText: true,
                maxLength: 4,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'نیا PIN کوڈ',
                  filled: true,
                  fillColor: kKhataCreamBg,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                validator: (v) {
                  final clean = normalizeKhataDigits((v ?? '').trim());
                  if (clean.length != 4 ||
                      !RegExp(r'^[0-9]{4}$').hasMatch(clean)) {
                    return 'صرف 4 ہندسوں کا PIN درج کریں';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                maxLength: 4,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'PIN کی تصدیق کریں',
                  filled: true,
                  fillColor: kKhataCreamBg,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                validator: (v) {
                  final cleanA = normalizeKhataDigits(pinCtrl.text.trim());
                  final cleanB = normalizeKhataDigits((v ?? '').trim());
                  if (cleanA != cleanB) {
                    return 'دونوں PIN یکساں نہیں ہیں';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('منسوخ کریں'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kKhataInk),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx)
                  .pop(normalizeKhataDigits(pinCtrl.text.trim()));
            },
            child: const Text('محفوظ کریں'),
          ),
        ],
      ),
    );

    Future<void>.delayed(const Duration(milliseconds: 500), () {
      pinCtrl.dispose();
      confirmCtrl.dispose();
    });

    if (savedPin != null) {
      setState(() => _pinEnabled = true);
      widget.onSavePinLock?.call(true, savedPin);
    } else if (!requireCurrent) {
      setState(() => _pinEnabled = widget.pinLockEnabled);
    }
  }

  Future<void> _handleDisablePin() async {
    final verified =
        await _askAndVerifyCurrentPin('PIN ختم کرنے کے لیے موجودہ PIN لکھیں');
    if (!verified || !mounted) {
      setState(() => _pinEnabled = true);
      return;
    }
    setState(() => _pinEnabled = false);
    widget.onSavePinLock?.call(false, null);
  }

  Future<void> _openAddShopSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addrCtrl = TextEditingController();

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
                      'نئی دکان / برانچ شامل کریں',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'دکان / کاروبار کا نام',
                        hintText: 'مثلاً الرحمان کریانہ اسٹور',
                        filled: true,
                        fillColor: kKhataCardBg,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'دکان کا نام درج کریں'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'رابطہ نمبر (اختیاری)',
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
                      controller: addrCtrl,
                      decoration: InputDecoration(
                        labelText: 'پتہ / بازار (اختیاری)',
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
                          widget.onAddShop(
                            ShopProfile(
                              id: DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              name: nameCtrl.text.trim(),
                              address: addrCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                            ),
                          );
                          setState(() {});
                          Navigator.of(sheetCtx).pop();
                        },
                        icon: const Icon(Icons.storefront_outlined),
                        label: const Text(
                          'دکان محفوظ کریں',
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
      phoneCtrl.dispose();
      addrCtrl.dispose();
    });
  }

  Future<void> _openAddMunshiSheet() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String role = 'منشی / کیشیئر';
    bool canAdd = true;
    bool canDelete = false;
    bool canReports = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                          'نیا منشی / اسٹاف رسائی دیں',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: nameCtrl,
                          decoration: InputDecoration(
                            labelText: 'نام',
                            hintText: 'مثلاً زاہد حسین',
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
                            labelText: 'موبائل نمبر',
                            hintText: '03XX-XXXXXXX',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          validator: (v) {
                            if ((v ?? '').trim().isEmpty) {
                              return 'موبائل نمبر درج کریں';
                            }
                            if (!isValidLoosePhone(v!)) {
                              return 'درست موبائل نمبر درج کریں';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: role,
                          decoration: InputDecoration(
                            labelText: 'کردار (Role)',
                            filled: true,
                            fillColor: kKhataCardBg,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: 'منشی / کیشیئر',
                                child: Text('منشی / کیشیئر')),
                            DropdownMenuItem(
                                value: 'سیلز مین', child: Text('سیلز مین')),
                            DropdownMenuItem(
                                value: 'پارٹنر / مینیجر',
                                child: Text('پارٹنر / مینیجر')),
                          ],
                          onChanged: (v) {
                            if (v != null) setModalState(() => role = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          activeColor: kKhataInk,
                          title: const Text('نیا لین دین درج کر سکے'),
                          value: canAdd,
                          onChanged: (v) =>
                              setModalState(() => canAdd = v ?? true),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          activeColor: kKhataInk,
                          title: const Text('رپورٹس دیکھ سکے'),
                          value: canReports,
                          onChanged: (v) =>
                              setModalState(() => canReports = v ?? false),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          activeColor: kKhataInk,
                          title: const Text('پرانا اندراج حذف کر سکے'),
                          value: canDelete,
                          onChanged: (v) =>
                              setModalState(() => canDelete = v ?? false),
                        ),
                        const SizedBox(height: 12),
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
                              widget.onAddStaffMember(
                                StaffAccessMember(
                                  id: DateTime.now()
                                      .millisecondsSinceEpoch
                                      .toString(),
                                  name: nameCtrl.text.trim(),
                                  phone: phoneCtrl.text.trim(),
                                  roleLabel: role,
                                  canAddTransaction: canAdd,
                                  canDeleteEntry: canDelete,
                                  canViewReports: canReports,
                                ),
                              );
                              setState(() {});
                              Navigator.of(sheetCtx).pop();
                            },
                            icon: const Icon(Icons.admin_panel_settings_outlined),
                            label: const Text(
                              'منشی شامل کریں',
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
      nameCtrl.dispose();
      phoneCtrl.dispose();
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
          'ترتیبات، دکانیں اور سیکیورٹی',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'میری دکانیں / کاروبار',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton.icon(
                onPressed: _openAddShopSheet,
                icon: const Icon(Icons.add_business_outlined,
                    size: 18, color: kKhataInk),
                label: const Text(
                  'نئی دکان',
                  style: TextStyle(color: kKhataInk, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (widget.shops.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Text('ابھی کوئی دکان شامل نہیں کی گئی'),
            )
          else
            ...widget.shops.map((shop) {
              final selected = shop.id == widget.activeShopId;
              return Card(
                elevation: 0,
                color: kKhataCardBg,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: selected ? kKhataInk : kKhataBorder,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: selected ? kKhataInk : kKhataTintCream,
                    child: Icon(
                      Icons.storefront_rounded,
                      color: selected ? Colors.white : kKhataInk,
                    ),
                  ),
                  title: Text(shop.name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    [
                      if (shop.address.isNotEmpty) shop.address,
                      if (shop.phone.isNotEmpty) shop.phone,
                    ].join(' • ').isEmpty
                        ? 'بنیادی دکان'
                        : [
                            if (shop.address.isNotEmpty) shop.address,
                            if (shop.phone.isNotEmpty) shop.phone,
                          ].join(' • '),
                  ),
                  trailing: selected
                      ? const Chip(
                          label: Text('فعال',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 11)),
                          backgroundColor: kKhataInk,
                        )
                      : TextButton(
                          onPressed: () {
                            widget.onSwitchShop(shop.id);
                            setState(() {});
                          },
                          child: const Text('منتخب کریں',
                              style: TextStyle(color: kKhataInk)),
                        ),
                ),
              );
            }),
          const SizedBox(height: 18),
          const Text(
            'سیکیورٹی اور ایپ لاک',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: kKhataCardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kKhataBorder),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: kKhataInk,
                  secondary: const CircleAvatar(
                    backgroundColor: kKhataTintCream,
                    child: Icon(Icons.pin_outlined, color: kKhataInk),
                  ),
                  title: const Text('4 ہندسوں کا PIN لاک',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('ایپ کھلتے یا بیک گراؤنڈ سے آتے وقت PIN'),
                  value: _pinEnabled,
                  onChanged: (val) {
                    if (val) {
                      _openSetPinDialog(requireCurrent: false);
                    } else {
                      _handleDisablePin();
                    }
                  },
                ),
                if (_pinEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_reset, color: kKhataInk),
                    title: const Text('PIN کوڈ تبدیل کریں'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _openSetPinDialog(requireCurrent: true),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'منشی / اسٹاف ریکارڈ',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton.icon(
                onPressed: _openAddMunshiSheet,
                icon: const Icon(Icons.person_add_alt_1_outlined,
                    size: 18, color: kKhataInk),
                label: const Text(
                  'نیا منشی',
                  style: TextStyle(color: kKhataInk, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'نوٹ: اجازتیں محفوظ کی جاتی ہیں؛ حقیقی پابندی کے لیے الگ یوزر لاگ اِن درکار ہے۔',
            style: TextStyle(color: kKhataTextMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          if (widget.staffMembers.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: kKhataCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kKhataBorder),
              ),
              child: const Text(
                'ابھی کوئی منشی یا اسٹاف ممبر شامل نہیں کیا گیا۔',
                style: TextStyle(color: kKhataTextMuted),
              ),
            )
          else
            ...widget.staffMembers.map((member) => Card(
                  elevation: 0,
                  color: kKhataCardBg,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: kKhataBorder),
                  ),
                  child: SwitchListTile(
                    activeColor: kKhataInk,
                    secondary: const CircleAvatar(
                      backgroundColor: kKhataTintAmber,
                      child:
                          Icon(Icons.badge_outlined, color: kKhataPayable),
                    ),
                    title: Text('${member.name} (${member.roleLabel})',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '${member.phone} • ${member.canAddTransaction ? 'اندراج' : ''}${member.canViewReports ? ' • رپورٹس' : ''}${member.canDeleteEntry ? ' • حذف' : ''}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: member.isEnabled,
                    onChanged: (val) {
                      widget.onToggleStaffStatus(member.id, val);
                      setState(() {});
                    },
                  ),
                )),
          if (widget.onOpenBackupScreen != null) ...[
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: kKhataCardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: kKhataBorder),
              ),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: kKhataTintCream,
                  child: Icon(Icons.backup_outlined, color: kKhataInk),
                ),
                title: const Text('ڈیٹا بیک اپ اور بحالی',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('کھاتہ محفوظ کریں یا پرانا ڈیٹا واپس لائیں'),
                trailing: const Icon(Icons.chevron_left),
                onTap: widget.onOpenBackupScreen,
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
