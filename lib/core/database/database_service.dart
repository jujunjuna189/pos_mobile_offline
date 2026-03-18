import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'pos_offline.db');
    return await openDatabase(
      path,
      version: 8,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE products ADD COLUMN unit TEXT DEFAULT "Pcs"');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE categories(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT UNIQUE
        )
      ''');
      await db.execute('''
        CREATE TABLE units(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT UNIQUE
        )
      ''');
      
      // Seed default categories
      await db.insert('categories', {'name': 'MAKANAN'});
      await db.insert('categories', {'name': 'MINUMAN'});
      await db.insert('categories', {'name': 'SNACK'});
      await db.insert('categories', {'name': 'DESERT'});

      // Seed default units
      await db.insert('units', {'name': 'Pcs'});
      await db.insert('units', {'name': 'Gelas'});
      await db.insert('units', {'name': 'Porsi'});
      await db.insert('units', {'name': 'Pack'});
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE products ADD COLUMN wholesale_price REAL DEFAULT 0');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE products ADD COLUMN min_qty_wholesale INTEGER DEFAULT 0');
    }
    if (oldVersion < 6) {
      // min_stock repurposed — add min_qty_wholesale if coming from v5
      // SQLite can't drop columns, so we add the correct column if not exists
      try {
        await db.execute('ALTER TABLE products ADD COLUMN min_qty_wholesale INTEGER DEFAULT 0');
      } catch (_) {} // column may already exist
    }
    if (oldVersion < 7) {
      await db.execute('ALTER TABLE transactions ADD COLUMN payment_method TEXT');
      await db.execute('ALTER TABLE transactions ADD COLUMN received_amount REAL');
      await db.execute('ALTER TABLE transactions ADD COLUMN change_amount REAL');
      await db.execute('ALTER TABLE transactions ADD COLUMN customer_name TEXT');
      // Fix missing product_name in items
      try {
        await db.execute('ALTER TABLE transaction_items ADD COLUMN product_name TEXT');
      } catch (_) {}
    }
    if (oldVersion < 8) {
      try {
        await db.execute('ALTER TABLE transaction_items ADD COLUMN product_name TEXT');
      } catch (_) {}
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        email TEXT UNIQUE,
        password TEXT,
        role TEXT
      )
    ''');

    // Categories table
    await db.execute('''
      CREATE TABLE categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE
      )
    ''');

    // Units table
    await db.execute('''
      CREATE TABLE units(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE
      )
    ''');

    // Products table
    await db.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        price REAL,
        wholesale_price REAL DEFAULT 0,
        min_qty_wholesale INTEGER DEFAULT 0,
        stock INTEGER,
        category TEXT,
        unit TEXT,
        imagePath TEXT
      )
    ''');

    // Transactions table
    await db.execute('''
      CREATE TABLE transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total_amount REAL,
        payment_status TEXT,
        payment_method TEXT,
        received_amount REAL,
        change_amount REAL,
        customer_name TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Transaction items table
    await db.execute('''
      CREATE TABLE transaction_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER,
        product_id INTEGER,
        quantity INTEGER,
        price REAL,
        product_name TEXT,
        FOREIGN KEY (transaction_id) REFERENCES transactions (id),
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');

    // Seed default categories
    await db.insert('categories', {'name': 'MAKANAN'});
    await db.insert('categories', {'name': 'MINUMAN'});
    await db.insert('categories', {'name': 'SNACK'});
    await db.insert('categories', {'name': 'DESERT'});

    // Seed default units
    await db.insert('units', {'name': 'Pcs'});
    await db.insert('units', {'name': 'Gelas'});
    await db.insert('units', {'name': 'Porsi'});
    await db.insert('units', {'name': 'Pack'});

    // Insert dummy admin
    await db.insert('users', {
      'name': 'Admin',
      'email': 'admin@pos.com',
      'password': 'password123',
      'role': 'admin'
    });

    // Insert dummy products
    await _seedDummyProducts(db);
  }

  Future<void> _seedDummyProducts(Database db) async {
    final List<Map<String, dynamic>> dummyProducts = [
      {
        'name': 'Ayam Bakar',
        'price': 25000.0,
        'stock': 19,
        'category': 'MAKANAN',
        'unit': 'Pcs',
        'imagePath': 'https://img.freepik.com/free-photo/grilled-chicken-legs-with-spices-herbs_2829-19816.jpg',
      },
      {
        'name': 'Ekspresso Kopi',
        'price': 15000.0,
        'stock': 33,
        'category': 'MINUMAN',
        'unit': 'Gelas',
        'imagePath': 'https://img.freepik.com/free-photo/cup-coffee-with-roasted-beans-wooden-table_23-2148336750.jpg',
      },
      {
        'name': 'Kentang Goreng',
        'price': 12000.0,
        'stock': 15,
        'category': 'SNACK',
        'unit': 'Porsi',
        'imagePath': 'https://img.freepik.com/free-photo/crispy-french-fries-with-ketchup-mayonnaise_1150-26461.jpg',
      },
      {
        'name': 'Cheese Cake',
        'price': 4000.0,
        'stock': 8,
        'category': 'DESERT',
        'unit': 'Pcs',
        'imagePath': 'https://img.freepik.com/free-photo/gourmet-berry-cheesecake-slice_23-2148247854.jpg',
      },
    ];

    for (var product in dummyProducts) {
      await db.insert('products', product);
    }
  }

  // Product CRUD
  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await database;
    return await db.query('products', orderBy: 'id DESC');
  }

  Future<int> insertProduct(Map<String, dynamic> product) async {
    final db = await database;
    return await db.insert('products', product);
  }

  Future<int> updateProduct(int id, Map<String, dynamic> product) async {
    final db = await database;
    return await db.update('products', product, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  // Categories CRUD
  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await database;
    return await db.query('categories', orderBy: 'name ASC');
  }

  Future<int> insertCategory(String name) async {
    final db = await database;
    return await db.insert('categories', {'name': name.toUpperCase()});
  }

  Future<int> updateCategory(int id, String name) async {
    final db = await database;
    return await db.update('categories', {'name': name.toUpperCase()}, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // Units CRUD
  Future<List<Map<String, dynamic>>> getUnits() async {
    final db = await database;
    return await db.query('units', orderBy: 'name ASC');
  }

  Future<int> insertUnit(String name) async {
    final db = await database;
    return await db.insert('units', {'name': name});
  }

  Future<int> updateUnit(int id, String name) async {
    final db = await database;
    return await db.update('units', {'name': name}, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteUnit(int id) async {
    final db = await database;
    return await db.delete('units', where: 'id = ?', whereArgs: [id]);
  }

  // Transaction CRUD
  Future<int> insertTransaction(Map<String, dynamic> transaction, List<Map<String, dynamic>> items) async {
    final db = await database;
    return await db.transaction((txn) async {
      int id = await txn.insert('transactions', transaction);
      for (var item in items) {
        await txn.insert('transaction_items', {
          ...item,
          'transaction_id': id,
        });
      }
      return id;
    });
  }

  Future<List<Map<String, dynamic>>> getTransactions() async {
    final db = await database;
    final List<Map<String, dynamic>> transactions = await db.query('transactions', orderBy: 'id DESC');
    
    List<Map<String, dynamic>> result = [];
    for (var tx in transactions) {
      final List<Map<String, dynamic>> items = await db.query(
        'transaction_items', 
        where: 'transaction_id = ?', 
        whereArgs: [tx['id']]
      );
      result.add({
        ...tx,
        'items': items,
      });
    }
    return result;
  }
}
