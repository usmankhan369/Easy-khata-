import 'package:flutter/material.dart';
import 'utils.dart';
import 'home_screen.dart';
import 'customers_list_screen.dart';
import 'customer_ledger_screen.dart';
import 'add_transaction_screen.dart';
import 'reminders_screen.dart';
import 'statements_screen.dart';
import 'supplier_khata_screen.dart';
import 'backup_restore_screen.dart';
import 'employee_khata_screen.dart';
import 'daily_cash_book_screen.dart';
import 'reports_screen.dart';
import 'bills_and_stock_screen.dart';
import 'settings_and_security_screen.dart';
import 'extra_tools_screen.dart';
import 'onboarding_and_tutorials_screen.dart';
import 'khata_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MeraKhataApp());
}

class MeraKhataApp extends StatefulWidget {
  const MeraKhataApp({super.key});

  @override
  State<MeraKhataApp> createState() => _MeraKhataAppState();
}

class _MeraKhataAppState extends State<MeraKhataApp>
    with WidgetsBindingObserver {
  late final KhataStore _store;
  bool _initialized = false;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store = KhataStore();
    _boot();
  }

  Future<void> _boot() async {
    await _store.init();
    if (!mounted) return;
    setState(() {
      _initialized = true;
      _locked = _store.pinLockEnabled;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _store.pinLockEnabled) {
      setState(() => _locked = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'میرا کھاتہ',
          theme: ThemeData(
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: kKhataInk,
                foregroundColor: kKhataCardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: kKhataInk,
                side: const BorderSide(color: kKhataInk),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: kKhataInk,
              foregroundColor: kKhataCardBg,
            ),
            segmentedButtonTheme: SegmentedButtonThemeData(
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return kKhataInk;
                  }
                  return kKhataCardBg;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return kKhataCardBg;
                  }
                  return kKhataTextDark;
                }),
              ),
            ),
            brightness: Brightness.light,
            primaryColor: kKhataInk,
            appBarTheme: const AppBarTheme(
              backgroundColor: kKhataInk,
              foregroundColor: Colors.white,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
            ),
            colorScheme: ColorScheme.fromSeed(
              seedColor: kKhataInk,
              surface: kKhataCreamBg,
            ),
            scaffoldBackgroundColor: kKhataCreamBg,
            textTheme: const TextTheme(
              bodyMedium: TextStyle(height: 1.45),
              bodyLarge: TextStyle(height: 1.45),
              titleLarge: TextStyle(height: 1.35, fontWeight: FontWeight.w800),
            ),
            useMaterial3: true,
          ),
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            final baseScale = mediaQuery.textScaler.scale(1.0);
            final effectiveScale =
                _store.largeTextMode ? baseScale * 1.25 : baseScale;
            return Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: TextScaler.linear(effectiveScale),
                ),
                child: !_initialized
                    ? const Scaffold(
                        backgroundColor: kKhataCreamBg,
                        body: Center(child: CircularProgressIndicator()),
                      )
                    : _locked && _store.pinLockEnabled
                        ? _PinLockScreen(
                            store: _store,
                            onUnlocked: () => setState(() => _locked = false),
                          )
                        : (child ?? const SizedBox.shrink()),
              ),
            );
          },
          home: MainNavigationShell(store: _store),
        );
      },
    );
  }
}

class _PinLockScreen extends StatefulWidget {
  const _PinLockScreen({
    required this.store,
    required this.onUnlocked,
  });

  final KhataStore store;
  final VoidCallback onUnlocked;

  @override
  State<_PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<_PinLockScreen> {
  final _pinCtrl = TextEditingController();
  String? _error;
  DateTime? _lockoutUntil;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  bool get _isLockedOut {
    if (_lockoutUntil == null) return false;
    if (DateTime.now().isAfter(_lockoutUntil!)) {
      _lockoutUntil = null;
      return false;
    }
    return true;
  }

  Future<void> _verify() async {
    if (_isLockedOut) {
      final secs = _lockoutUntil!.difference(DateTime.now()).inSeconds + 1;
      setState(() => _error = 'براہِ کرم $secs سیکنڈ انتظار کریں');
      return;
    }
    final clean = normalizeKhataDigits(_pinCtrl.text.trim());
    if (widget.store.verifyPin(clean)) {
      await widget.store.resetPinAttempts();
      widget.onUnlocked();
    } else {
      await widget.store.recordFailedPinAttempt();
      final fails = widget.store.failedPinAttempts;
      if (fails >= 5) {
        final until = DateTime.now().add(const Duration(seconds: 30));
        await widget.store.resetPinAttempts();
        setState(() {
          _lockoutUntil = until;
          _error = '5 غلط کوششیں! 30 سیکنڈ کے لیے لاک کر دیا گیا ہے';
          _pinCtrl.clear();
        });
      } else {
        setState(() {
          _error = 'غلط PIN کوڈ ($fails / 5)';
          _pinCtrl.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kKhataCreamBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_outline_rounded,
                  size: 56, color: kKhataInk),
              const SizedBox(height: 14),
              const Text(
                'میرا کھاتہ لاک ہے',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'کھاتہ کھولنے کے لیے 4 ہندسوں کا PIN درج کریں',
                textAlign: TextAlign.center,
                style: TextStyle(color: kKhataTextMuted),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _pinCtrl,
                obscureText: true,
                maxLength: 4,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: '• • • •',
                  errorText: _error,
                  filled: true,
                  fillColor: kKhataCardBg,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kKhataInk,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _verify,
                  icon: const Icon(Icons.lock_open_rounded),
                  label: const Text('ان لاک کریں',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key, required this.store});

  final KhataStore store;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _navIndex = 0;
  String _reportPeriod = 'آج';

  KhataStore get _store => widget.store;

  Future<void> _openCustomerPickerForTransaction() async {
    final activeCustomers = _store.activeCustomers;
    if (activeCustomers.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پہلے کم از کم ایک گاہک شامل کریں')),
      );
      setState(() => _navIndex = 1);
      return;
    }

    final chosen = await showModalBottomSheet<CustomerProfile>(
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
            const Text(
              'لین دین کے لیے گاہک منتخب کریں',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: activeCustomers.length,
                itemBuilder: (_, idx) {
                  final c = activeCustomers[idx];
                  return Card(
                    elevation: 0,
                    color: kKhataCardBg,
                    child: ListTile(
                      title: Text(c.name,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('بقایا: ${formatKhataMoney(c.balance)}'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.of(ctx).pop(c),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (chosen != null && mounted) {
      _openAddTransactionForCustomer(chosen.id);
    }
  }

  void _openAddTransactionForCustomer(String customerId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: _store,
          builder: (ctx, _) {
            final customer = _store.customerById(customerId);
            if (customer == null) {
              return const Scaffold(
                body: Center(child: Text('گاہک دستیاب نہیں')),
              );
            }
            return AddTransactionScreen(
              customerName: customer.name,
              currentBalance: customer.balance,
              creditLimit: customer.creditLimit,
              onSave: ({
                required bool isCredit,
                required num amount,
                required String date,
                required String description,
              }) async {
                await _store.addLedgerEntry(
                  customerId: customer.id,
                  isCredit: isCredit,
                  amount: amount,
                  date: date,
                  description: description,
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _openCustomerLedger(String customerId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: _store,
          builder: (ctx, _) {
            final customer = _store.customerById(customerId);
            if (customer == null) {
              return const Scaffold(
                body: Center(child: Text('گاہک نہیں ملا')),
              );
            }
            final entries = _store.ledgerForCustomer(customer.id);
            return CustomerLedgerScreen(
              customerName: customer.name,
              phone: customer.phone,
              openingBalance: customer.openingBalance,
              entries: entries,
              onOpenStatement: () {
                final statementRows =
                    _store.buildStatementEntries(customer.id);
                Navigator.of(ctx).push(
                  MaterialPageRoute(
                    builder: (_) => StatementsScreen(
                      shopName: _store.activeShopName,
                      shopPhone: _store.activeShopPhone,
                      customerName: customer.name,
                      customerPhone: customer.phone,
                      openingBalance: customer.openingBalance,
                      entries: statementRows,
                      paymentAccounts: const [],
                    ),
                  ),
                );
              },
              onAddTransaction: () =>
                  _openAddTransactionForCustomer(customer.id),
              onDeleteEntry: (entry) =>
                  _store.softDeleteLedgerEntry(entry.id),
            );
          },
        ),
      ),
    );
  }

  void _openRemindersRoute() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: _store,
          builder: (_, __) => RemindersScreen(
            reminders: _store.reminders,
            onAddReminder: (r) => _store.addReminder(r),
            onToggleComplete: (id, done) =>
                _store.toggleReminderComplete(id, done),
            onDeleteReminder: (id) => _store.deleteReminder(id),
          ),
        ),
      ),
    );
  }

  void _openBillsStockRoute() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: _store,
          builder: (_, __) => BillsAndStockScreen(
            stockItems: _store.stockItems,
            bills: _store.bills,
            onAddStockItem: (item) => _store.addStockItem(item),
            onUpdateStockQuantity: (id, delta) =>
                _store.updateStockQuantity(id, delta),
            onCreateBill: (bill) => _store.createBill(bill),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportData = _store.computeReportForPeriod(_reportPeriod);
    final todayIso = formatIsoDate(DateTime.now());
    final currentCashInHand = _store.currentCashInHand;
    final pendingReminders =
        _store.reminders.where((r) => !r.isCompleted).length;
    final lowStockCount =
        _store.stockItems.where((s) => s.isLowStock).length;

    final pages = [
      KhataHomeScreen(
        shopName: _store.activeShopName,
        customerCount: _store.activeCustomers.length,
        totalReceivable: _store.totalReceivable,
        totalPayable: _store.totalPayable,
        cashInHand: currentCashInHand,
        pendingRemindersCount: pendingReminders,
        lowStockCount: lowStockCount,
        onCustomersTap: () => setState(() => _navIndex = 1),
        onTransactionsTap: _openCustomerPickerForTransaction,
        onReportsTap: () => setState(() => _navIndex = 3),
        onCashBookTap: () => setState(() => _navIndex = 2),
        onRemindersTap: _openRemindersRoute,
        onBillsStockTap: _openBillsStockRoute,
        onSettingsTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ListenableBuilder(
                listenable: _store,
                builder: (ctx, _) => SettingsAndSecurityScreen(
                  shops: _store.shops,
                  activeShopId: _store.activeShopId,
                  onSwitchShop: (shopId) => _store.switchShop(shopId),
                  onAddShop: (shop) => _store.addShop(shop),
                  staffMembers: _store.staffMembers,
                  onAddStaffMember: (m) => _store.addStaffMember(m),
                  onToggleStaffStatus: (id, enabled) =>
                      _store.toggleStaffStatus(id, enabled),
                  pinLockEnabled: _store.pinLockEnabled,
                  biometricEnabled: false,
                  onVerifyCurrentPin: (pin) => _store.verifyPin(pin),
                  onSavePinLock: (enabled, newPin) =>
                      _store.savePinLock(enabled, newPin),
                  onOpenBackupScreen: () {
                    Navigator.of(ctx).push(
                      MaterialPageRoute(
                        builder: (_) => ListenableBuilder(
                          listenable: _store,
                          builder: (_, __) => BackupRestoreScreen(
                            lastBackupTime: _store.lastBackupTime,
                            totalCustomers: _store.activeCustomers.length,
                            totalTransactions: _store.activeTransactionsCount,
                            history: _store.backupHistory,
                            autoBackupEnabled: _store.autoBackupEnabled,
                            onToggleAutoBackup: (v) =>
                                _store.setAutoBackupEnabled(v),
                            onCreateLocalBackup: () =>
                                _store.createLocalBackup(context),
                            onExportExcelOrCsv: () =>
                                _store.exportCsvBackup(context),
                            onRestoreHistoryItem: (item) =>
                                _store.restoreFromBackup(item, context),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
      CustomersListScreen(
        customers: _store.customers,
        onSelectCustomer: (c) => _openCustomerLedger(c.id),
        onAddCustomer: (c) => _store.addCustomer(c),
        onEditCustomer: (c) => _store.editCustomer(c),
        onDeleteCustomer: (c) => _store.softDeleteCustomer(c.id),
      ),
      DailyCashBookScreen(
        openingCashInHand: _store.openingCashForDate(todayIso),
        openingCashForDate: (isoDate) => _store.openingCashForDate(isoDate),
        entries: _store.cashEntries,
        onAddEntry: (entry) => _store.addCashEntry(entry),
        onUpdateBaseOpeningCash: (val) => _store.setBaseOpeningCash(val),
      ),
      KhataReportsScreen(
        totalReceivable: _store.totalReceivable,
        totalPayable: _store.totalPayable,
        totalCreditGiven: reportData.creditGiven,
        totalCreditReceived: reportData.creditReceived,
        totalCashIn: reportData.cashIn,
        totalCashOut: reportData.cashOut,
        breakdowns: reportData.breakdowns,
        initialPeriod: _reportPeriod,
        onPeriodChanged: (p) => setState(() => _reportPeriod = p),
      ),
      _MoreHubScreen(
        onOpenReminders: _openRemindersRoute,
        onOpenSuppliers: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ListenableBuilder(
              listenable: _store,
              builder: (_, __) => SupplierKhataScreen(
                suppliers: _store.suppliers,
                onAddSupplier: (s) => _store.addSupplier(s),
                onRecordSupplierEntry: ({
                  required String supplierId,
                  required num amount,
                  required bool isPurchase,
                  required String date,
                  required String note,
                }) =>
                    _store.recordSupplierEntry(
                  supplierId: supplierId,
                  amount: amount,
                  isPurchase: isPurchase,
                  date: date,
                  note: note,
                ),
              ),
            ),
          ),
        ),
        onOpenEmployees: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ListenableBuilder(
              listenable: _store,
              builder: (_, __) => EmployeeKhataScreen(
                employees: _store.employees,
                onAddEmployee: (e) => _store.addEmployee(e),
                onRecordPayment: ({
                  required String employeeId,
                  required num amount,
                  required bool isAdvance,
                  required String date,
                  required String note,
                }) =>
                    _store.recordEmployeePayment(
                  employeeId: employeeId,
                  amount: amount,
                  isAdvance: isAdvance,
                  date: date,
                  note: note,
                ),
                onStartNewMonth: () => _store.startNewEmployeeMonth(),
              ),
            ),
          ),
        ),
        onOpenBillsStock: _openBillsStockRoute,
        onOpenExtraTools: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ListenableBuilder(
              listenable: _store,
              builder: (_, __) => ExtraToolsScreen(
                deletedItems: _store.deletedItems,
                onRestoreDeletedItem: (id) => _store.restoreDeletedItem(id),
                onPermanentDelete: (id) => _store.permanentDeleteItem(id),
                auditLogs: _store.auditLogs,
                customerNames:
                    _store.activeCustomers.map((c) => c.name).toList(),
                seasonalMode: _store.seasonalMode,
                onChangeSeasonalMode: (m) => _store.setSeasonalMode(m),
                largeTextMode: _store.largeTextMode,
                onToggleLargeTextMode: (v) => _store.setLargeTextMode(v),
                onSaveInstallmentPlan: (plan) =>
                    _store.saveInstallmentPlan(plan),
                onSaveVoiceEntry: ({
                  required String customerName,
                  required num amount,
                  required bool isCredit,
                  required String transcript,
                }) =>
                    _store.saveVoiceEntry(
                  customerName: customerName,
                  amount: amount,
                  isCredit: isCredit,
                  transcript: transcript,
                  context: context,
                ),
              ),
            ),
          ),
        ),
        onOpenTutorials: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ListenableBuilder(
              listenable: _store,
              builder: (_, __) => OnboardingAndTutorialsScreen(
                lessons: _store.defaultLessons,
                initialShopName: _store.activeShopName,
                initialOwnerName: _store.ownerName,
                initialPhone: _store.activeShopPhone,
                selectedLanguage: _store.selectedLanguage,
                onChangeLanguage: (lang) => _store.setSelectedLanguage(lang),
                onCompleteOnboarding: ({
                  required String shopName,
                  required String ownerName,
                  required String phone,
                  required String language,
                }) =>
                    _store.completeOnboarding(
                  shopName: shopName,
                  ownerName: ownerName,
                  phone: phone,
                  language: language,
                ),
              ),
            ),
          ),
        ),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _navIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        indicatorColor: kKhataTintCream,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: kKhataInk),
            label: 'ہوم',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people, color: kKhataInk),
            label: 'گاہک',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale, color: kKhataInk),
            label: 'روزنامچہ',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: kKhataInk),
            label: 'رپورٹس',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded, color: kKhataInk),
            label: 'مزید',
          ),
        ],
      ),
    );
  }
}

class _MoreHubScreen extends StatelessWidget {
  const _MoreHubScreen({
    required this.onOpenReminders,
    required this.onOpenSuppliers,
    required this.onOpenEmployees,
    required this.onOpenBillsStock,
    required this.onOpenExtraTools,
    required this.onOpenTutorials,
  });

  final VoidCallback onOpenReminders;
  final VoidCallback onOpenSuppliers;
  final VoidCallback onOpenEmployees;
  final VoidCallback onOpenBillsStock;
  final VoidCallback onOpenExtraTools;
  final VoidCallback onOpenTutorials;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kKhataCreamBg,
      appBar: AppBar(
        backgroundColor: kKhataInk,
        foregroundColor: Colors.white,
        title: const Text('مزید سہولیات',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HubTile(
            icon: Icons.notifications_active_outlined,
            title: 'یاد دہانیاں (Reminders)',
            subtitle: 'واجب الوصول اور واجب الادا تاریخیں',
            onTap: onOpenReminders,
          ),
          _HubTile(
            icon: Icons.local_shipping_outlined,
            title: 'سپلائر کھاتہ',
            subtitle: 'تاجروں اور ہول سیلرز کا حساب',
            onTap: onOpenSuppliers,
          ),
          _HubTile(
            icon: Icons.badge_outlined,
            title: 'ملازمین کا کھاتہ',
            subtitle: 'اسٹاف کی تنخواہ اور پیشگی رقم',
            onTap: onOpenEmployees,
          ),
          _HubTile(
            icon: Icons.inventory_2_outlined,
            title: 'بل اور اسٹاک',
            subtitle: 'انوائس بنائیں اور سامان کی مقدار دیکھیں',
            onTap: onOpenBillsStock,
          ),
          _HubTile(
            icon: Icons.auto_awesome_outlined,
            title: 'سمارٹ ٹولز (Voice، اقساط، ری سائیکل بن)',
            subtitle: 'آواز سے اندراج، قسط پلان اور آڈٹ ہسٹری',
            onTap: onOpenExtraTools,
          ),
          _HubTile(
            icon: Icons.menu_book_outlined,
            title: 'رہنمائی، زبانیں اور دکان سیٹ اپ',
            subtitle: 'اردو رہنمائی اسباق اور دکان کی تفصیل',
            onTap: onOpenTutorials,
          ),
        ],
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: kKhataTintCream,
          child: Icon(icon, color: kKhataInk),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }
}
