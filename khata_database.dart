import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class KhataMetaDatabase {
  KhataMetaDatabase._();
  static final KhataMetaDatabase instance = KhataMetaDatabase._();
  static Database? _metaDb;

  Future<Database> get database async {
    if (_metaDb != null) return _metaDb!;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'mera_khata_meta_v1.db');
    _metaDb = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE shops (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            address TEXT,
            phone TEXT,
            ownerName TEXT,
            dbFileName TEXT NOT NULL,
            isActive INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE staff (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            phone TEXT NOT NULL,
            roleLabel TEXT NOT NULL,
            canAddTransaction INTEGER DEFAULT 1,
            canDeleteEntry INTEGER DEFAULT 0,
            canViewReports INTEGER DEFAULT 0,
            isEnabled INTEGER DEFAULT 1
          )
        ''');
      },
    );
    return _metaDb!;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows =
        await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<Map<String, String>> getAllSettings() async {
    final db = await database;
    final rows = await db.query('settings');
    return {
      for (final r in rows)
        if (r['key'] is String && r['value'] is String)
          r['key'] as String: r['value'] as String,
    };
  }

  Future<List<Map<String, dynamic>>> fetchShops() async {
    final db = await database;
    return db.query('shops', orderBy: 'rowid ASC');
  }

  Future<void> upsertShop(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('shops', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> setActiveShop(String shopId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('shops', {'isActive': 0});
      await txn
          .update('shops', {'isActive': 1}, where: 'id = ?', whereArgs: [shopId]);
    });
  }

  Future<List<Map<String, dynamic>>> fetchStaff() async {
    final db = await database;
    return db.query('staff', orderBy: 'rowid ASC');
  }

  Future<void> upsertStaff(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('staff', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateStaffEnabled(String id, bool enabled) async {
    final db = await database;
    await db.update('staff', {'isEnabled': enabled ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }
}

class KhataDatabase {
  KhataDatabase._();
  static final KhataDatabase instance = KhataDatabase._();

  Database? _db;
  String _currentFileName = 'mera_khata_v1.db';
  String _currentFilePath = '';

  String get currentFileName => _currentFileName;
  String get currentFilePath => _currentFilePath;

  Future<String> resolveDbPath(String fileName) async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, fileName);
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    return openForFile(_currentFileName);
  }

  Future<Database> openForFile(String fileName) async {
    if (_db != null && _db!.isOpen && _currentFileName == fileName) {
      return _db!;
    }
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
    _currentFileName = fileName;
    final path = await resolveDbPath(fileName);
    _currentFilePath = path;

    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await _createV1Tables(db);
        await _createV2Tables(db);
        await _createIndexes(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _upgradeFromV1ToV2(db);
        }
        await _createIndexes(db);
      },
    );
    return _db!;
  }

  Future<void> closeDatabase() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  Future<void> closeAndReopen() async {
    final targetFile = _currentFileName;
    await closeDatabase();
    await openForFile(targetFile);
  }

  Future<void> _createV1Tables(Database db) async {
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        groupName TEXT,
        openingBalance REAL DEFAULT 0,
        creditLimit REAL DEFAULT 0,
        createdAt TEXT,
        isDeleted INTEGER DEFAULT 0,
        deletedAt TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        customerId TEXT NOT NULL,
        isCredit INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        description TEXT,
        note TEXT,
        createdAt TEXT,
        isDeleted INTEGER DEFAULT 0,
        deletedAt TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE cashbook (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        isCashIn INTEGER NOT NULL,
        date TEXT NOT NULL,
        time TEXT,
        category TEXT,
        note TEXT
      )
    ''');
  }

  Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        customerName TEXT NOT NULL,
        phone TEXT,
        amount REAL NOT NULL,
        isReceivable INTEGER NOT NULL,
        dueDate TEXT NOT NULL,
        note TEXT,
        isCompleted INTEGER DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE suppliers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        companyName TEXT,
        phone TEXT,
        totalPurchased REAL DEFAULT 0,
        totalPaid REAL DEFAULT 0,
        lastActivity TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE employees (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        role TEXT,
        phone TEXT,
        monthlySalary REAL DEFAULT 0,
        advanceTaken REAL DEFAULT 0,
        salaryPaid REAL DEFAULT 0,
        presentDays INTEGER DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE stock (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        unit TEXT,
        quantity REAL DEFAULT 0,
        costPrice REAL DEFAULT 0,
        salePrice REAL DEFAULT 0,
        lowStockThreshold REAL DEFAULT 5
      )
    ''');
    await db.execute('''
      CREATE TABLE bills (
        id TEXT PRIMARY KEY,
        billNumber TEXT NOT NULL,
        customerName TEXT NOT NULL,
        date TEXT NOT NULL,
        paidAmount REAL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE bill_items (
        id TEXT PRIMARY KEY,
        billId TEXT NOT NULL,
        itemName TEXT NOT NULL,
        quantity REAL NOT NULL,
        unitPrice REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE audit_logs (
        id TEXT PRIMARY KEY,
        actionTitle TEXT NOT NULL,
        actorName TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        detail TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE installments (
        id TEXT PRIMARY KEY,
        customerName TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        downPayment REAL NOT NULL,
        installmentCount INTEGER NOT NULL,
        frequencyLabel TEXT NOT NULL,
        startDate TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgradeFromV1ToV2(Database db) async {
    Future<void> safeAlter(String sql) async {
      try {
        await db.execute(sql);
      } catch (_) {}
    }

    await safeAlter('ALTER TABLE customers ADD COLUMN isDeleted INTEGER DEFAULT 0');
    await safeAlter('ALTER TABLE customers ADD COLUMN deletedAt TEXT');
    await safeAlter('ALTER TABLE transactions ADD COLUMN note TEXT');
    await safeAlter('ALTER TABLE transactions ADD COLUMN createdAt TEXT');
    await safeAlter('ALTER TABLE transactions ADD COLUMN isDeleted INTEGER DEFAULT 0');
    await safeAlter('ALTER TABLE transactions ADD COLUMN deletedAt TEXT');
    await _createV2Tables(db);
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_customerId ON transactions(customerId)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_date ON transactions(date)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_cashbook_date ON cashbook(date)');
  }

  Future<void> upsertCustomer(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('customers', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchAllCustomers() async {
    final db = await database;
    return db.query('customers', orderBy: 'createdAt DESC, rowid DESC');
  }

  Future<void> softDeleteCustomer(String id, String deletedAt) async {
    final db = await database;
    await db.update(
      'customers',
      {'isDeleted': 1, 'deletedAt': deletedAt},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> restoreCustomer(String id) async {
    final db = await database;
    await db.update(
      'customers',
      {'isDeleted': 0, 'deletedAt': ''},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> permanentDeleteCustomer(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'customerId = ?', whereArgs: [id]);
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> upsertTransaction(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('transactions', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchAllTransactions() async {
    final db = await database;
    return db.query('transactions',
        orderBy: 'date DESC, createdAt DESC, rowid DESC');
  }

  Future<List<Map<String, dynamic>>> fetchTransactions(String customerId) async {
    final db = await database;
    return db.query(
      'transactions',
      where: 'customerId = ?',
      whereArgs: [customerId],
      orderBy: 'date DESC, createdAt DESC, rowid DESC',
    );
  }

  Future<void> softDeleteTransaction(String id, String deletedAt) async {
    final db = await database;
    await db.update(
      'transactions',
      {'isDeleted': 1, 'deletedAt': deletedAt},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> restoreTransaction(String id) async {
    final db = await database;
    await db.update(
      'transactions',
      {'isDeleted': 0, 'deletedAt': ''},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> permanentDeleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> insertCashEntry(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('cashbook', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchAllCashEntries() async {
    final db = await database;
    return db.query('cashbook', orderBy: 'date DESC, time DESC, rowid DESC');
  }

  Future<List<Map<String, dynamic>>> fetchCashEntries(String date) async {
    final db = await database;
    return db.query('cashbook',
        where: 'date = ?', whereArgs: [date], orderBy: 'time DESC, rowid DESC');
  }

  Future<void> upsertReminder(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('reminders', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchReminders() async {
    final db = await database;
    return db.query('reminders', orderBy: 'dueDate ASC, rowid ASC');
  }

  Future<void> deleteReminder(String id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> upsertSupplier(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('suppliers', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchSuppliers() async {
    final db = await database;
    return db.query('suppliers', orderBy: 'rowid DESC');
  }

  Future<void> upsertEmployee(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('employees', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchEmployees() async {
    final db = await database;
    return db.query('employees', orderBy: 'rowid DESC');
  }

  Future<void> resetMonthlyEmployeeCycles() async {
    final db = await database;
    await db.update('employees', {'advanceTaken': 0, 'salaryPaid': 0});
  }

  Future<void> upsertStockItem(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('stock', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchStockItems() async {
    final db = await database;
    return db.query('stock', orderBy: 'rowid DESC');
  }

  Future<void> insertBillWithItems(
    Map<String, dynamic> billRow,
    List<Map<String, dynamic>> itemRows,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('bills', billRow,
          conflictAlgorithm: ConflictAlgorithm.replace);
      for (final item in itemRows) {
        await txn.insert('bill_items', item,
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<Map<String, dynamic>>> fetchBills() async {
    final db = await database;
    return db.query('bills', orderBy: 'date DESC, rowid DESC');
  }

  Future<List<Map<String, dynamic>>> fetchBillItems(String billId) async {
    final db = await database;
    return db.query('bill_items', where: 'billId = ?', whereArgs: [billId]);
  }

  Future<void> insertAuditLog(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('audit_logs', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchAuditLogs() async {
    final db = await database;
    return db.query('audit_logs', orderBy: 'rowid DESC');
  }

  Future<void> insertInstallmentPlan(Map<String, dynamic> row) async {
    final db = await database;
    await db.insert('installments', row,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchInstallmentPlans() async {
    final db = await database;
    return db.query('installments', orderBy: 'rowid DESC');
  }
}
