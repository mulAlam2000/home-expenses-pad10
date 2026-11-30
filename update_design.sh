#!/usr/bin/env bash
set -e

if [ ! -f "pubspec.yaml" ]; then
  echo "خطأ: يرجى تشغيل السكربت داخل مجلد home_expenses الذي يحتوي على pubspec.yaml"
  exit 1
fi

mkdir -p lib/models lib/db lib/screens .github/workflows

# التأكد من استخدام Java 21 في ملف البناء
sed -i "s/java-version: '17'/java-version: '21'/" .github/workflows/build.yml 2>/dev/null || true

# 1. lib/models/expense.dart
cat << 'EOF' > lib/models/expense.dart
class Expense {
  final int? id;
  final String itemName;
  final double price;
  final String category;
  final String? productImagePath;
  final String? receiptImagePath;
  final String createdAt;

  Expense({
    this.id,
    required this.itemName,
    required this.price,
    required this.category,
    this.productImagePath,
    this.receiptImagePath,
    required this.createdAt,
  });

  Expense copyWith({
    int? id,
    String? itemName,
    double? price,
    String? category,
    String? productImagePath,
    String? receiptImagePath,
    String? createdAt,
    bool clearProductImage = false,
    bool clearReceiptImage = false,
  }) {
    return Expense(
      id: id ?? this.id,
      itemName: itemName ?? this.itemName,
      price: price ?? this.price,
      category: category ?? this.category,
      productImagePath:
          clearProductImage ? null : (productImagePath ?? this.productImagePath),
      receiptImagePath:
          clearReceiptImage ? null : (receiptImagePath ?? this.receiptImagePath),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item_name': itemName,
      'price': price,
      'category': category,
      'product_image_path': productImagePath,
      'receipt_image_path': receiptImagePath,
      'created_at': createdAt,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      itemName: map['item_name'] as String,
      price: (map['price'] as num).toDouble(),
      category: map['category'] as String,
      productImagePath: map['product_image_path'] as String?,
      receiptImagePath: map['receipt_image_path'] as String?,
      createdAt: map['created_at'] as String,
    );
  }
}
EOF

# 2. lib/models/app_settings.dart
cat << 'EOF' > lib/models/app_settings.dart
import 'dart:convert';
import 'package:flutter/material.dart';

enum AppThemeId {
  emeraldLight,
  cobaltLight,
  warmPaper,
  lavenderLight,
  midnightDark,
  oledDark,
  amberNight,
  cyberDark,
}

enum SortOrder { newest, oldest, priceHigh, priceLow }

enum SplitPreset { balanced, listFocus, formFocus }

class AppThemeConfig {
  final AppThemeId id;
  final String name;
  final bool isDark;
  final Color bg;
  final Color surface;
  final Color card;
  final Color border;
  final Color primary;
  final Color secondary;
  final Color textPrimary;
  final Color textSecondary;

  const AppThemeConfig({
    required this.id,
    required this.name,
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.card,
    required this.border,
    required this.primary,
    required this.secondary,
    required this.textPrimary,
    required this.textSecondary,
  });
}

const List<AppThemeConfig> kAppThemes = [
  // 4 ثيمات نهارية
  AppThemeConfig(
    id: AppThemeId.emeraldLight,
    name: 'زمردي عصري',
    isDark: false,
    bg: Color(0xFFF1F5F9),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFF8FAFC),
    border: Color(0xFFE2E8F0),
    primary: Color(0xFF0D9488),
    secondary: Color(0xFF14B8A6),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF64748B),
  ),
  AppThemeConfig(
    id: AppThemeId.cobaltLight,
    name: 'أزرق ملكي',
    isDark: false,
    bg: Color(0xFFEFF4FB),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFF6F9FE),
    border: Color(0xFFDCE6F7),
    primary: Color(0xFF2563EB),
    secondary: Color(0xFF3B82F6),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
  ),
  AppThemeConfig(
    id: AppThemeId.warmPaper,
    name: 'ورقي دافئ',
    isDark: false,
    bg: Color(0xFFF5F0E6),
    surface: Color(0xFFFFFDF9),
    card: Color(0xFFFAF6EE),
    border: Color(0xFFE6DEC8),
    primary: Color(0xFFC2410C),
    secondary: Color(0xFFEA580C),
    textPrimary: Color(0xFF292524),
    textSecondary: Color(0xFF78716C),
  ),
  AppThemeConfig(
    id: AppThemeId.lavenderLight,
    name: 'لافندر ناعم',
    isDark: false,
    bg: Color(0xFFF5F3FF),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFFAF8FF),
    border: Color(0xFFE4DDFB),
    primary: Color(0xFF7C3AED),
    secondary: Color(0xFF8B5CF6),
    textPrimary: Color(0xFF1E1B4B),
    textSecondary: Color(0xFF6B7280),
  ),

  // 4 ثيمات ليلية
  AppThemeConfig(
    id: AppThemeId.midnightDark,
    name: 'داكن كربوني',
    isDark: true,
    bg: Color(0xFF0B0F17),
    surface: Color(0xFF131924),
    card: Color(0xFF1B2332),
    border: Color(0xFF263145),
    primary: Color(0xFF3B82F6),
    secondary: Color(0xFF60A5FA),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
  ),
  AppThemeConfig(
    id: AppThemeId.oledDark,
    name: 'OLED أسود',
    isDark: true,
    bg: Color(0xFF000000),
    surface: Color(0xFF0C0E12),
    card: Color(0xFF15181F),
    border: Color(0xFF232732),
    primary: Color(0xFF10B981),
    secondary: Color(0xFF34D399),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFF9CA3AF),
  ),
  AppThemeConfig(
    id: AppThemeId.amberNight,
    name: 'ليلي دافئ',
    isDark: true,
    bg: Color(0xFF141210),
    surface: Color(0xFF1E1A16),
    card: Color(0xFF29231E),
    border: Color(0xFF3B322A),
    primary: Color(0xFFF59E0B),
    secondary: Color(0xFFFBBF24),
    textPrimary: Color(0xFFFEF3C7),
    textSecondary: Color(0xFFA8A29E),
  ),
  AppThemeConfig(
    id: AppThemeId.cyberDark,
    name: 'نيون بنفسجي',
    isDark: true,
    bg: Color(0xFF0F0B1A),
    surface: Color(0xFF18122B),
    card: Color(0xFF221A3B),
    border: Color(0xFF342859),
    primary: Color(0xFFA855F7),
    secondary: Color(0xFF22D3EE),
    textPrimary: Color(0xFFF5F3FF),
    textSecondary: Color(0xFFA78BFA),
  ),
];

AppThemeConfig themeById(AppThemeId id) {
  return kAppThemes.firstWhere((t) => t.id == id, orElse: () => kAppThemes.first);
}

class AppSettings {
  final AppThemeId themeId;
  final String currency;
  final double monthlyBudget;
  final bool showDecimals;
  final int imageQuality;
  final int maxImageWidth;
  final bool showProductPhotoBox;
  final bool showReceiptPhotoBox;
  final List<String> categories;
  final String defaultCategory;
  final SplitPreset splitPreset;
  final SortOrder sortOrder;
  final bool confirmBeforeDelete;
  final double cornerRadius;
  final double fontScale;

  const AppSettings({
    this.themeId = AppThemeId.emeraldLight,
    this.currency = 'ج.م',
    this.monthlyBudget = 0,
    this.showDecimals = true,
    this.imageQuality = 70,
    this.maxImageWidth = 1600,
    this.showProductPhotoBox = true,
    this.showReceiptPhotoBox = true,
    this.categories = const [
      'خضروات وفواكه',
      'بقالة',
      'لحوم وألبان',
      'منظفات',
      'صحة وعناية',
      'أخرى',
    ],
    this.defaultCategory = 'بقالة',
    this.splitPreset = SplitPreset.balanced,
    this.sortOrder = SortOrder.newest,
    this.confirmBeforeDelete = true,
    this.cornerRadius = 18,
    this.fontScale = 1.0,
  });

  AppSettings copyWith({
    AppThemeId? themeId,
    String? currency,
    double? monthlyBudget,
    bool? showDecimals,
    int? imageQuality,
    int? maxImageWidth,
    bool? showProductPhotoBox,
    bool? showReceiptPhotoBox,
    List<String>? categories,
    String? defaultCategory,
    SplitPreset? splitPreset,
    SortOrder? sortOrder,
    bool? confirmBeforeDelete,
    double? cornerRadius,
    double? fontScale,
  }) {
    return AppSettings(
      themeId: themeId ?? this.themeId,
      currency: currency ?? this.currency,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      showDecimals: showDecimals ?? this.showDecimals,
      imageQuality: imageQuality ?? this.imageQuality,
      maxImageWidth: maxImageWidth ?? this.maxImageWidth,
      showProductPhotoBox: showProductPhotoBox ?? this.showProductPhotoBox,
      showReceiptPhotoBox: showReceiptPhotoBox ?? this.showReceiptPhotoBox,
      categories: categories ?? this.categories,
      defaultCategory: defaultCategory ?? this.defaultCategory,
      splitPreset: splitPreset ?? this.splitPreset,
      sortOrder: sortOrder ?? this.sortOrder,
      confirmBeforeDelete: confirmBeforeDelete ?? this.confirmBeforeDelete,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      fontScale: fontScale ?? this.fontScale,
    );
  }

  String toJsonString() {
    return jsonEncode({
      'themeId': themeId.name,
      'currency': currency,
      'monthlyBudget': monthlyBudget,
      'showDecimals': showDecimals,
      'imageQuality': imageQuality,
      'maxImageWidth': maxImageWidth,
      'showProductPhotoBox': showProductPhotoBox,
      'showReceiptPhotoBox': showReceiptPhotoBox,
      'categories': categories,
      'defaultCategory': defaultCategory,
      'splitPreset': splitPreset.name,
      'sortOrder': sortOrder.name,
      'confirmBeforeDelete': confirmBeforeDelete,
      'cornerRadius': cornerRadius,
      'fontScale': fontScale,
    });
  }

  factory AppSettings.fromJsonString(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final cats = (m['categories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          const AppSettings().categories;

      return AppSettings(
        themeId: AppThemeId.values.firstWhere(
          (e) => e.name == m['themeId'],
          orElse: () => AppThemeId.emeraldLight,
        ),
        currency: (m['currency'] as String?) ?? 'ج.م',
        monthlyBudget: ((m['monthlyBudget'] as num?) ?? 0).toDouble(),
        showDecimals: (m['showDecimals'] as bool?) ?? true,
        imageQuality: ((m['imageQuality'] as num?) ?? 70).toInt().clamp(25, 100),
        maxImageWidth: ((m['maxImageWidth'] as num?) ?? 1600).toInt(),
        showProductPhotoBox: (m['showProductPhotoBox'] as bool?) ?? true,
        showReceiptPhotoBox: (m['showReceiptPhotoBox'] as bool?) ?? true,
        categories: cats.isEmpty ? const AppSettings().categories : cats,
        defaultCategory: (m['defaultCategory'] as String?) ?? 'بقالة',
        splitPreset: SplitPreset.values.firstWhere(
          (e) => e.name == m['splitPreset'],
          orElse: () => SplitPreset.balanced,
        ),
        sortOrder: SortOrder.values.firstWhere(
          (e) => e.name == m['sortOrder'],
          orElse: () => SortOrder.newest,
        ),
        confirmBeforeDelete: (m['confirmBeforeDelete'] as bool?) ?? true,
        cornerRadius: ((m['cornerRadius'] as num?) ?? 18).toDouble(),
        fontScale: ((m['fontScale'] as num?) ?? 1.0).toDouble(),
      );
    } catch (_) {
      return const AppSettings();
    }
  }

  String formatPrice(double value) {
    final numStr = showDecimals ? value.toStringAsFixed(2) : value.round().toString();
    return '$numStr $currency';
  }
}
EOF

# 3. lib/db/database_helper.dart
cat << 'EOF' > lib/db/database_helper.dart
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'home_expenses.db');
    return openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            item_name TEXT NOT NULL,
            price REAL NOT NULL,
            category TEXT NOT NULL,
            product_image_path TEXT,
            receipt_image_path TEXT,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE app_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        }
      },
    );
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return db.insert('expenses', expense.toMap());
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query('expenses', orderBy: 'id DESC');
    return rows.map((r) => Expense.fromMap(r)).toList();
  }

  Future<void> deleteExpense(Expense expense) async {
    final db = await database;
    if (expense.id != null) {
      await db.delete('expenses', where: 'id = ?', whereArgs: [expense.id]);
    }
    await _deleteFileIfExists(expense.productImagePath);
    await _deleteFileIfExists(expense.receiptImagePath);
  }

  Future<void> clearAllExpenses() async {
    final all = await getAllExpenses();
    for (final e in all) {
      await _deleteFileIfExists(e.productImagePath);
      await _deleteFileIfExists(e.receiptImagePath);
    }
    final db = await database;
    await db.delete('expenses');
  }

  Future<void> importExpenses(List<Expense> items) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final item in items) {
        final map = item.toMap();
        map.remove('id');
        await txn.insert('expenses', map);
      }
    });
  }

  Future<AppSettings> loadSettings() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['main_settings'],
    );
    if (rows.isEmpty) return const AppSettings();
    return AppSettings.fromJsonString(rows.first['value'] as String);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': 'main_settings', 'value': settings.toJsonString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _deleteFileIfExists(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    final f = File(filePath);
    if (await f.exists()) {
      await f.delete();
    }
  }

  Future<String> saveImagePermanently(String sourcePath, String prefix) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(docsDir.path, 'expense_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final fileName = '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final destPath = p.join(imagesDir.path, fileName);
    final savedFile = await File(sourcePath).copy(destPath);
    return savedFile.path;
  }
}
EOF

# 4. lib/screens/settings_sheet.dart
cat << 'EOF' > lib/screens/settings_sheet.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';

class SettingsDialog extends StatefulWidget {
  final AppSettings settings;
  final List<Expense> expenses;
  final ValueChanged<AppSettings> onSettingsChanged;
  final Future<void> Function(List<Expense> items) onImportExpenses;
  final Future<void> Function() onClearAllData;

  const SettingsDialog({
    super.key,
    required this.settings,
    required this.expenses,
    required this.onSettingsChanged,
    required this.onImportExpenses,
    required this.onClearAllData,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  int _tabIndex = 0;
  late AppSettings _draft;
  late TextEditingController _customCurrencyCtrl;
  late TextEditingController _budgetCtrl;
  final _newCatCtrl = TextEditingController();
  bool _confirmClear = false;

  final List<String> _quickCurrencies = const ['ج.م', 'ج.س', 'ر.س', 'د.إ', 'د.ك', '\$', '€'];

  @override
  void initState() {
    super.initState();
    _draft = widget.settings;
    _customCurrencyCtrl = TextEditingController(text: _draft.currency);
    _budgetCtrl = TextEditingController(
      text: _draft.monthlyBudget > 0 ? _draft.monthlyBudget.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _customCurrencyCtrl.dispose();
    _budgetCtrl.dispose();
    _newCatCtrl.dispose();
    super.dispose();
  }

  void _update(AppSettings next) {
    setState(() => _draft = next);
    widget.onSettingsChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeById(_draft.themeId);
    final tabs = [
      (Icons.palette_outlined, 'المظهر والثيمات'),
      (Icons.account_balance_wallet_outlined, 'العملة والميزانية'),
      (Icons.camera_alt_outlined, 'التصنيفات والصور'),
      (Icons.tune_rounded, 'التخطيط والبيانات'),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: theme.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920, maxHeight: 650),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: theme.border)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.primary.withAlpha(30),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.settings_rounded, color: theme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'إعدادات التطبيق الشاملة',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.textPrimary,
                            ),
                          ),
                          Text(
                            'كل التغييرات تُحفظ وتُطبق فوراً على التابلت',
                            style: TextStyle(fontSize: 12, color: theme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: theme.textSecondary),
                    ),
                  ],
                ),
              ),

              // Two-Pane Tablet Settings Body
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sidebar Tabs
                    Container(
                      width: 220,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.card,
                        border: Border(left: BorderSide(color: theme.border)),
                      ),
                      child: Column(
                        children: List.generate(tabs.length, (i) {
                          final active = _tabIndex == i;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: InkWell(
                              onTap: () => setState(() => _tabIndex = i),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? theme.primary.withAlpha(30)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: active ? theme.primary : Colors.transparent,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      tabs[i].$1,
                                      size: 20,
                                      color: active ? theme.primary : theme.textSecondary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        tabs[i].$2,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: active ? FontWeight.bold : FontWeight.w500,
                                          color: active ? theme.primary : theme.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    // Tab Content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(22),
                        child: switch (_tabIndex) {
                          0 => _buildAppearanceTab(theme),
                          1 => _buildCurrencyBudgetTab(theme),
                          2 => _buildCategoriesCameraTab(theme),
                          _ => _buildLayoutDataTab(theme),
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppearanceTab(AppThemeConfig theme) {
    final lightThemes = kAppThemes.where((t) => !t.isDark).toList();
    final darkThemes = kAppThemes.where((t) => t.isDark).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('☀️ الثيمات النهارية', theme),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: lightThemes.map((t) => _themeCard(t, theme)).toList(),
        ),
        const SizedBox(height: 22),
        _sectionTitle('🌙 الثيمات الليلية', theme),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: darkThemes.map((t) => _themeCard(t, theme)).toList(),
        ),
        const SizedBox(height: 24),
        _sectionTitle('📐 تخصيص الشكل والخط', theme),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text('حجم النصوص:', style: TextStyle(color: theme.textPrimary)),
            ),
            Wrap(
              spacing: 8,
              children: [
                ('صغير', 0.92),
                ('متوسط', 1.0),
                ('كبير', 1.12),
              ].map((item) {
                final selected = (_draft.fontScale - item.$2).abs() < 0.03;
                return ChoiceChip(
                  label: Text(item.$1),
                  selected: selected,
                  onSelected: (_) => _update(_draft.copyWith(fontScale: item.$2)),
                );
              }).toList(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'نعومة حواف البطاقات (${_draft.cornerRadius.round()})',
                style: TextStyle(color: theme.textPrimary),
              ),
            ),
            SizedBox(
              width: 240,
              child: Slider(
                value: _draft.cornerRadius,
                min: 8,
                max: 28,
                divisions: 5,
                onChanged: (v) => _update(_draft.copyWith(cornerRadius: v)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _themeCard(AppThemeConfig item, AppThemeConfig activeTheme) {
    final selected = _draft.themeId == item.id;
    return InkWell(
      onTap: () => _update(_draft.copyWith(themeId: item.id)),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 145,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: item.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? item.primary : activeTheme.border,
            width: selected ? 2.2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _dot(item.bg),
                    const SizedBox(width: 4),
                    _dot(item.primary),
                    const SizedBox(width: 4),
                    _dot(item.secondary),
                  ],
                ),
                if (selected)
                  Icon(Icons.check_circle, size: 18, color: item.primary)
                else
                  Icon(
                    item.isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                    size: 16,
                    color: item.textSecondary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: item.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.withAlpha(80)),
        ),
      );

  Widget _buildCurrencyBudgetTab(AppThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('💰 العملة المستخدمة', theme),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _quickCurrencies.map((c) {
            return ChoiceChip(
              label: Text(c),
              selected: _draft.currency == c,
              onSelected: (_) {
                _customCurrencyCtrl.text = c;
                _update(_draft.copyWith(currency: c));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SizedBox(
              width: 220,
              child: TextField(
                controller: _customCurrencyCtrl,
                style: TextStyle(color: theme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'أو اكتب رمز عملة مخصص',
                  filled: true,
                  fillColor: theme.card,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (v) {
                  if (v.trim().isNotEmpty) {
                    _update(_draft.copyWith(currency: v.trim()));
                  }
                },
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: SwitchListTile(
                title: Text('إظهار الكسور العشرية (.00)', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
                value: _draft.showDecimals,
                onChanged: (v) => _update(_draft.copyWith(showDecimals: v)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _sectionTitle('📊 الميزانية الشهرية (اختياري)', theme),
        const SizedBox(height: 8),
        Text(
          'حدد سقف مصروفات الشهر ليظهر لك شريط متابعة وتنبيه عند الاقتراب من الحد.',
          style: TextStyle(fontSize: 12, color: theme.textSecondary),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              width: 260,
              child: TextField(
                controller: _budgetCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: theme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'الحد الشهري (${_draft.currency})',
                  hintText: 'اتركه فارغاً لإلغاء الحد',
                  filled: true,
                  fillColor: theme.card,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (v) {
                  final parsed = double.tryParse(v.trim()) ?? 0;
                  _update(_draft.copyWith(monthlyBudget: parsed.clamp(0, 10000000)));
                },
              ),
            ),
            const SizedBox(width: 12),
            if (_draft.monthlyBudget > 0)
              TextButton(
                onPressed: () {
                  _budgetCtrl.clear();
                  _update(_draft.copyWith(monthlyBudget: 0));
                },
                child: const Text('إلغاء الميزانية'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoriesCameraTab(AppThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('📷 إعدادات الكاميرا وضغط الصور', theme),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'جودة ضغط الصور: ${_draft.imageQuality}%',
                style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600),
              ),
            ),
            SizedBox(
              width: 260,
              child: Slider(
                value: _draft.imageQuality.toDouble(),
                min: 30,
                max: 100,
                divisions: 14,
                label: '${_draft.imageQuality}%',
                onChanged: (v) => _update(_draft.copyWith(imageQuality: v.round())),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text('الدقة القصوى للصور:', style: TextStyle(color: theme.textPrimary)),
            ),
            Wrap(
              spacing: 8,
              children: [1024, 1600, 2400].map((px) {
                return ChoiceChip(
                  label: Text('${px}px'),
                  selected: _draft.maxImageWidth == px,
                  onSelected: (_) => _update(_draft.copyWith(maxImageWidth: px)),
                );
              }).toList(),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('إظهار مربع صورة المنتج في نموذج الإضافة', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
          value: _draft.showProductPhotoBox,
          onChanged: (v) => _update(_draft.copyWith(showProductPhotoBox: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('إظهار مربع صورة الفاتورة في نموذج الإضافة', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
          value: _draft.showReceiptPhotoBox,
          onChanged: (v) => _update(_draft.copyWith(showReceiptPhotoBox: v)),
        ),
        const Divider(height: 28),
        _sectionTitle('🏷️ إدارة التصنيفات', theme),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _newCatCtrl,
                style: TextStyle(color: theme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'أضف تصنيفاً جديداً (مثال: مخابز، فواتير، أطفال...)',
                  filled: true,
                  fillColor: theme.card,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () {
                final val = _newCatCtrl.text.trim();
                if (val.isEmpty || _draft.categories.contains(val)) return;
                _update(_draft.copyWith(categories: [..._draft.categories, val]));
                _newCatCtrl.clear();
              },
              icon: const Icon(Icons.add),
              label: const Text('إضافة'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _draft.categories.map((cat) {
            final isDefault = _draft.defaultCategory == cat;
            return InputChip(
              label: Text(isDefault ? '$cat (افتراضي)' : cat),
              selected: isDefault,
              onPressed: () => _update(_draft.copyWith(defaultCategory: cat)),
              onDeleted: _draft.categories.length <= 1
                  ? null
                  : () {
                      final next = _draft.categories.where((c) => c != cat).toList();
                      _update(_draft.copyWith(
                        categories: next,
                        defaultCategory: isDefault ? next.first : _draft.defaultCategory,
                      ));
                    },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLayoutDataTab(AppThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('📱 تخطيط شاشة Honor Pad 10', theme),
        const SizedBox(height: 10),
        Text('نسبة تقسيم الشاشة:', style: TextStyle(color: theme.textSecondary, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            (SplitPreset.balanced, 'متوازن (50 / 50)'),
            (SplitPreset.listFocus, 'تكبير القائمة (40 / 60)'),
            (SplitPreset.formFocus, 'تكبير الإدخال (55 / 45)'),
          ].map((item) {
            return ChoiceChip(
              label: Text(item.$2),
              selected: _draft.splitPreset == item.$1,
              onSelected: (_) => _update(_draft.copyWith(splitPreset: item.$1)),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Text('الترتيب الافتراضي للقائمة:', style: TextStyle(color: theme.textSecondary, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            (SortOrder.newest, 'الأحدث أولاً'),
            (SortOrder.oldest, 'الأقدم أولاً'),
            (SortOrder.priceHigh, 'الأعلى سعراً'),
            (SortOrder.priceLow, 'الأقل سعراً'),
          ].map((item) {
            return ChoiceChip(
              label: Text(item.$2),
              selected: _draft.sortOrder == item.$1,
              onSelected: (_) => _update(_draft.copyWith(sortOrder: item.$1)),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('طلب تأكيد قبل حذف أي غرض', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
          value: _draft.confirmBeforeDelete,
          onChanged: (v) => _update(_draft.copyWith(confirmBeforeDelete: v)),
        ),
        const Divider(height: 28),
        _sectionTitle('💾 النسخ الاحتياطي وإدارة البيانات', theme),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () async {
                final jsonText = jsonEncode({
                  'exported_at': DateTime.now().toIso8601String(),
                  'expenses': widget.expenses.map((e) => e.toMap()).toList(),
                });
                await Clipboard.setData(ClipboardData(text: jsonText));
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ النسخة الاحتياطية (JSON) للحافظة!')),
                );
              },
              icon: const Icon(Icons.copy_all_rounded),
              label: const Text('نسخ نسخة احتياطية JSON'),
            ),
            OutlinedButton.icon(
              onPressed: () => _showImportDialog(theme),
              icon: const Icon(Icons.upload_rounded),
              label: const Text('استيراد بيانات JSON'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (!_confirmClear)
          TextButton.icon(
            onPressed: () => setState(() => _confirmClear = true),
            icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
            label: const Text('مسح جميع المشتريات', style: TextStyle(color: Colors.redAccent)),
          )
        else
          Row(
            children: [
              const Text('تأكيد مسح كل السجلات نهائياً؟', style: TextStyle(color: Colors.redAccent)),
              const SizedBox(width: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                onPressed: () async {
                  await widget.onClearAllData();
                  if (!mounted) return;
                  setState(() => _confirmClear = false);
                  Navigator.pop(context);
                },
                child: const Text('نعم، امسح الكل'),
              ),
              TextButton(
                onPressed: () => setState(() => _confirmClear = false),
                child: const Text('إلغاء'),
              ),
            ],
          ),
      ],
    );
  }

  void _showImportDialog(AppThemeConfig theme) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: theme.surface,
          title: Text('لصق بيانات JSON', style: TextStyle(color: theme.textPrimary)),
          content: SizedBox(
            width: 440,
            child: TextField(
              controller: ctrl,
              maxLines: 6,
              style: TextStyle(color: theme.textPrimary, fontSize: 12),
              decoration: InputDecoration(
                hintText: '{"expenses": [...]}',
                filled: true,
                fillColor: theme.card,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                try {
                  final decoded = jsonDecode(ctrl.text.trim()) as Map<String, dynamic>;
                  final list = (decoded['expenses'] as List<dynamic>)
                      .map((e) => Expense.fromMap(e as Map<String, dynamic>))
                      .toList();
                  await widget.onImportExpenses(list);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تم استيراد ${list.length} سجل بنجاح')),
                  );
                } catch (_) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('صيغة JSON غير صحيحة')),
                  );
                }
              },
              child: const Text('استيراد'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, AppThemeConfig theme) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: theme.textPrimary,
      ),
    );
  }
}
EOF

# 5. lib/main.dart
cat << 'EOF' > lib/main.dart
import 'package:flutter/material.dart';
import 'db/database_helper.dart';
import 'models/app_settings.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HomeExpensesApp());
}

class HomeExpensesApp extends StatefulWidget {
  const HomeExpensesApp({super.key});

  @override
  State<HomeExpensesApp> createState() => _HomeExpensesAppState();
}

class _HomeExpensesAppState extends State<HomeExpensesApp> {
  AppSettings _settings = const AppSettings();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _initSettings();
  }

  Future<void> _initSettings() async {
    final s = await DatabaseHelper.instance.loadSettings();
    if (!mounted) return;
    setState(() {
      _settings = s;
      _loaded = true;
    });
  }

  Future<void> _updateSettings(AppSettings next) async {
    setState(() => _settings = next);
    await DatabaseHelper.instance.saveSettings(next);
  }

  @override
  Widget build(BuildContext context) {
    final themeCfg = themeById(_settings.themeId);

    return MaterialApp(
      title: 'مشترياتي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: themeCfg.primary,
          brightness: themeCfg.isDark ? Brightness.dark : Brightness.light,
          surface: themeCfg.surface,
        ),
        scaffoldBackgroundColor: themeCfg.bg,
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: _loaded
            ? HomeScreen(
                settings: _settings,
                onSettingsChanged: _updateSettings,
              )
            : Scaffold(
                backgroundColor: themeCfg.bg,
                body: Center(
                  child: CircularProgressIndicator(color: themeCfg.primary),
                ),
              ),
      ),
    );
  }
}
EOF

# 6. lib/screens/home_screen.dart
cat << 'EOF' > lib/screens/home_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../db/database_helper.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';
import 'settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  const HomeScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _searchController = TextEditingController();
  final _picker = ImagePicker();

  late String _selectedCategory;
  String _filterCategory = 'الكل';
  String _searchQuery = '';
  late SortOrder _activeSort;

  String? _tempProductImagePath;
  String? _tempReceiptImagePath;
  bool _isSaving = false;
  bool _isLoading = true;

  List<Expense> _expenses = [];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.settings.defaultCategory;
    _activeSort = widget.settings.sortOrder;
    _loadExpenses();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.settings.categories.contains(_selectedCategory)) {
      _selectedCategory = widget.settings.categories.first;
    }
    if (oldWidget.settings.sortOrder != widget.settings.sortOrder) {
      _activeSort = widget.settings.sortOrder;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses() async {
    final data = await DatabaseHelper.instance.getAllExpenses();
    if (!mounted) return;
    setState(() {
      _expenses = data;
      _isLoading = false;
    });
  }

  Future<void> _pickImage({
    required bool isProduct,
    required ImageSource source,
  }) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: widget.settings.imageQuality,
        maxWidth: widget.settings.maxImageWidth.toDouble(),
      );
      if (picked == null || !mounted) return;
      setState(() {
        if (isProduct) {
          _tempProductImagePath = picked.path;
        } else {
          _tempReceiptImagePath = picked.path;
        }
      });
    } catch (_) {
      if (!mounted) return;
      _showSnack('تعذر فتح الكاميرا/المعرض: تأكد من منح الإذن للتطبيق');
    }
  }

  Future<void> _saveExpense() async {
    final name = _nameController.text.trim();
    final priceText = _priceController.text.trim().replaceAll(',', '.');
    final price = double.tryParse(priceText);

    if (name.isEmpty) {
      _showSnack('من فضلك أدخل اسم الغرض');
      return;
    }
    if (price == null || price <= 0) {
      _showSnack('من فضلك أدخل سعراً صحيحاً');
      return;
    }

    setState(() => _isSaving = true);

    try {
      String? savedProductPath;
      String? savedReceiptPath;

      if (_tempProductImagePath != null) {
        savedProductPath = await DatabaseHelper.instance.saveImagePermanently(
          _tempProductImagePath!,
          'prod',
        );
      }
      if (_tempReceiptImagePath != null) {
        savedReceiptPath = await DatabaseHelper.instance.saveImagePermanently(
          _tempReceiptImagePath!,
          'rcpt',
        );
      }

      final expense = Expense(
        itemName: name,
        price: price,
        category: _selectedCategory,
        productImagePath: savedProductPath,
        receiptImagePath: savedReceiptPath,
        createdAt: DateTime.now().toIso8601String(),
      );

      await DatabaseHelper.instance.insertExpense(expense);

      _nameController.clear();
      _priceController.clear();
      if (!mounted) return;
      setState(() {
        _tempProductImagePath = null;
        _tempReceiptImagePath = null;
      });
      await _loadExpenses();
      _showSnack('تم حفظ "$name" بنجاح');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteExpense(Expense expense) async {
    if (widget.settings.confirmBeforeDelete) {
      final theme = themeById(widget.settings.themeId);
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: theme.surface,
            title: Text('حذف السجل', style: TextStyle(color: theme.textPrimary)),
            content: Text(
              'هل تريد حذف "${expense.itemName}" وصوره نهائياً؟',
              style: TextStyle(color: theme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حذف'),
              ),
            ],
          ),
        ),
      );
      if (confirm != true) return;
    }

    await DatabaseHelper.instance.deleteExpense(expense);
    await _loadExpenses();
  }

  void _toggleDayNight() {
    final current = themeById(widget.settings.themeId);
    final nextId = current.isDark ? AppThemeId.emeraldLight : AppThemeId.midnightDark;
    widget.onSettingsChanged(widget.settings.copyWith(themeId: nextId));
  }

  void _openThemeQuickPicker() {
    final currentTheme = themeById(widget.settings.themeId);
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: currentTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: currentTheme.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.palette_rounded, color: currentTheme.primary),
                      const SizedBox(width: 10),
                      Text(
                        'اختر ثيم التطبيق',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: currentTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close, color: currentTheme.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('☀️ ثيمات نهارية', style: TextStyle(fontWeight: FontWeight.bold, color: currentTheme.textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: kAppThemes.where((t) => !t.isDark).map((t) {
                      return _QuickThemeTile(
                        item: t,
                        isSelected: t.id == widget.settings.themeId,
                        onTap: () {
                          widget.onSettingsChanged(widget.settings.copyWith(themeId: t.id));
                          Navigator.pop(ctx);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('🌙 ثيمات ليلية', style: TextStyle(fontWeight: FontWeight.bold, color: currentTheme.textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: kAppThemes.where((t) => t.isDark).map((t) {
                      return _QuickThemeTile(
                        item: t,
                        isSelected: t.id == widget.settings.themeId,
                        onTap: () {
                          widget.onSettingsChanged(widget.settings.copyWith(themeId: t.id));
                          Navigator.pop(ctx);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openSettingsModal() {
    showDialog(
      context: context,
      builder: (ctx) => SettingsDialog(
        settings: widget.settings,
        expenses: _expenses,
        onSettingsChanged: widget.onSettingsChanged,
        onImportExpenses: (items) async {
          await DatabaseHelper.instance.importExpenses(items);
          await _loadExpenses();
        },
        onClearAllData: () async {
          await DatabaseHelper.instance.clearAllExpenses();
          await _loadExpenses();
        },
      ),
    );
  }

  void _openEditDialog(Expense expense) {
    final theme = themeById(widget.settings.themeId);
    final nameCtrl = TextEditingController(text: expense.itemName);
    final priceCtrl = TextEditingController(text: expense.price.toStringAsFixed(2));
    String cat = widget.settings.categories.contains(expense.category)
        ? expense.category
        : widget.settings.categories.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: theme.surface,
            title: Text('تعديل الغرض', style: TextStyle(color: theme.textPrimary)),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    style: TextStyle(color: theme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'اسم الغرض',
                      filled: true,
                      fillColor: theme.card,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: theme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'السعر (${widget.settings.currency})',
                      filled: true,
                      fillColor: theme.card,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: widget.settings.categories.map((c) {
                      return ChoiceChip(
                        label: Text(c, style: const TextStyle(fontSize: 12)),
                        selected: cat == c,
                        onSelected: (_) => setLocal(() => cat = c),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: theme.primary),
                onPressed: () async {
                  final newName = nameCtrl.text.trim();
                  final newPrice = double.tryParse(priceCtrl.text.trim().replaceAll(',', '.'));
                  if (newName.isEmpty || newPrice == null || newPrice <= 0) return;
                  await DatabaseHelper.instance.updateExpense(
                    expense.copyWith(itemName: newName, price: newPrice, category: cat),
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  await _loadExpenses();
                },
                child: const Text('حفظ التعديل'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDetailsModal(Expense expense) {
    final theme = themeById(widget.settings.themeId);
    final previousPrices = _expenses
        .where((e) =>
            e.id != expense.id &&
            e.itemName.trim().toLowerCase() ==
                expense.itemName.trim().toLowerCase())
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: theme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(widget.settings.cornerRadius + 4),
            side: BorderSide(color: theme.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880, maxHeight: 640),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              expense.itemName,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: theme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${expense.category}  •  ${_formatDate(expense.createdAt)}',
                              style: TextStyle(color: theme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: theme.primary.withAlpha(30),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.settings.formatPrice(expense.price),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: theme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'تعديل',
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openEditDialog(expense);
                        },
                        icon: Icon(Icons.edit_outlined, color: theme.primary),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close, color: theme.textSecondary),
                      ),
                    ],
                  ),
                  if (previousPrices.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withAlpha(30),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.withAlpha(120)),
                      ),
                      child: Text(
                        'مقارنة الأسعار السابقة: ' +
                            previousPrices
                                .take(4)
                                .map((e) =>
                                    '${widget.settings.formatPrice(e.price)} (${_shortDate(e.createdAt)})')
                                .join('  |  '),
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _LargeImageViewerBox(
                            title: 'صورة المنتج',
                            imagePath: expense.productImagePath,
                            emptyIcon: Icons.shopping_bag_outlined,
                            theme: theme,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _LargeImageViewerBox(
                            title: 'صورة الفاتورة',
                            imagePath: expense.receiptImagePath,
                            emptyIcon: Icons.receipt_long_outlined,
                            theme: theme,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Expense> get _filteredExpenses {
    final list = _expenses.where((e) {
      final matchesCat =
          _filterCategory == 'الكل' || e.category == _filterCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          e.itemName.toLowerCase().contains(q) ||
          e.category.toLowerCase().contains(q);
      return matchesCat && matchesSearch;
    }).toList();

    switch (_activeSort) {
      case SortOrder.newest:
        list.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
      case SortOrder.oldest:
        list.sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
      case SortOrder.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case SortOrder.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
    }
    return list;
  }

  double get _currentMonthTotal {
    final now = DateTime.now();
    return _expenses.where((e) {
      final dt = DateTime.tryParse(e.createdAt);
      return dt != null && dt.year == now.year && dt.month == now.month;
    }).fold<double>(0, (s, e) => s + e.price);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _shortDate(String iso) {
    final dt = DateTime.tryParse(iso);
    return dt == null ? '' : '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeById(widget.settings.themeId);
    final filtered = _filteredExpenses;
    final totalAll = _expenses.fold<double>(0, (s, e) => s + e.price);
    final totalFiltered = filtered.fold<double>(0, (s, e) => s + e.price);

    final (flexForm, flexList) = switch (widget.settings.splitPreset) {
      SplitPreset.balanced => (5, 5),
      SplitPreset.listFocus => (4, 6),
      SplitPreset.formFocus => (6, 5),
    };

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(widget.settings.fontScale),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        color: theme.bg,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(68),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: theme.surface,
                border: Border(bottom: BorderSide(color: theme.border)),
              ),
              child: SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [theme.primary, theme.secondary],
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.shopping_bag_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'مشترياتي',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                        Text(
                          'لوحة مصروفات المنزل الذكية',
                          style: TextStyle(fontSize: 11, color: theme.textSecondary),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // زر تبديل الليلي والنهاري السريع
                    _HeaderActionChip(
                      icon: theme.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                      label: theme.isDark ? 'نهاري' : 'ليلي',
                      theme: theme,
                      onTap: _toggleDayNight,
                    ),
                    const SizedBox(width: 8),
                    // زر اختيار الثيم من بين 8 ثيمات
                    _HeaderActionChip(
                      icon: Icons.palette_outlined,
                      label: theme.name,
                      theme: theme,
                      onTap: _openThemeQuickPicker,
                    ),
                    const SizedBox(width: 8),
                    // زر قائمة الإعدادات الشاملة
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _openSettingsModal,
                      icon: const Icon(Icons.settings_rounded, size: 18),
                      label: const Text('الإعدادات'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isTabletWide = constraints.maxWidth >= 720;
              if (!isTabletWide) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _buildAddFormCard(theme),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 540,
                        child: _buildListPane(theme, filtered, totalAll, totalFiltered),
                      ),
                    ],
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: flexForm,
                      child: SingleChildScrollView(
                        child: _buildAddFormCard(theme),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: flexList,
                      child: _buildListPane(theme, filtered, totalAll, totalFiltered),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAddFormCard(AppThemeConfig theme) {
    final radius = widget.settings.cornerRadius;
    final showAnyPhoto =
        widget.settings.showProductPhotoBox || widget.settings.showReceiptPhotoBox;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.add_circle_outline, color: theme.primary),
              const SizedBox(width: 8),
              Text(
                'إضافة غرض جديد',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _nameController,
                  style: TextStyle(color: theme.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'اسم الغرض',
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                    filled: true,
                    fillColor: theme.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _priceController,
                  style: TextStyle(color: theme.textPrimary),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'السعر (${widget.settings.currency})',
                    prefixIcon: const Icon(Icons.payments_outlined),
                    filled: true,
                    fillColor: theme.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.border),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'التصنيف:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: theme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: widget.settings.categories.map((cat) {
              final selected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(cat),
                selected: selected,
                selectedColor: theme.primary.withAlpha(45),
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            }).toList(),
          ),
          if (showAnyPhoto) ...[
            const SizedBox(height: 16),
            Text(
              'التقاط ومعاينة الصور (ضغط تلقائي ${widget.settings.imageQuality}%):',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (widget.settings.showProductPhotoBox)
                  Expanded(
                    child: _PhotoPreviewBox(
                      title: 'صورة المنتج',
                      imagePath: _tempProductImagePath,
                      icon: Icons.shopping_bag_outlined,
                      theme: theme,
                      onCamera: () => _pickImage(isProduct: true, source: ImageSource.camera),
                      onGallery: () => _pickImage(isProduct: true, source: ImageSource.gallery),
                      onClear: () => setState(() => _tempProductImagePath = null),
                    ),
                  ),
                if (widget.settings.showProductPhotoBox &&
                    widget.settings.showReceiptPhotoBox)
                  const SizedBox(width: 12),
                if (widget.settings.showReceiptPhotoBox)
                  Expanded(
                    child: _PhotoPreviewBox(
                      title: 'صورة الفاتورة',
                      imagePath: _tempReceiptImagePath,
                      icon: Icons.receipt_long_outlined,
                      theme: theme,
                      onCamera: () => _pickImage(isProduct: false, source: ImageSource.camera),
                      onGallery: () => _pickImage(isProduct: false, source: ImageSource.gallery),
                      onClear: () => setState(() => _tempReceiptImagePath = null),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _isSaving ? null : _saveExpense,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                _isSaving ? 'جاري الحفظ...' : 'حفظ المشتريات',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListPane(
    AppThemeConfig theme,
    List<Expense> filtered,
    double totalAll,
    double totalFiltered,
  ) {
    final radius = widget.settings.cornerRadius;
    final budget = widget.settings.monthlyBudget;
    final monthTotal = _currentMonthTotal;
    final budgetRatio = budget > 0 ? (monthTotal / budget).clamp(0.0, 1.0) : 0.0;
    final overBudget = budget > 0 && monthTotal > budget;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        children: [
          // شريط الإجماليات العصري
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.primary.withAlpha(22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.primary.withAlpha(55)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _SummaryStat(
                      label: 'إجمالي المصروفات',
                      value: widget.settings.formatPrice(totalAll),
                      theme: theme,
                    ),
                    Container(width: 1, height: 30, color: theme.border),
                    _SummaryStat(
                      label: 'المعروض حالياً',
                      value: widget.settings.formatPrice(totalFiltered),
                      theme: theme,
                    ),
                    Container(width: 1, height: 30, color: theme.border),
                    _SummaryStat(
                      label: 'مصروفات الشهر',
                      value: widget.settings.formatPrice(monthTotal),
                      theme: theme,
                    ),
                  ],
                ),
                if (budget > 0) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        overBudget
                            ? 'تجاوزت الميزانية (${widget.settings.formatPrice(budget)})!'
                            : 'الميزانية الشهرية (${(budgetRatio * 100).round()}%)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: overBudget ? Colors.redAccent : theme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: budgetRatio,
                            minHeight: 8,
                            backgroundColor: theme.card,
                            color: overBudget
                                ? Colors.redAccent
                                : (budgetRatio > 0.8 ? Colors.amber : theme.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // شريط البحث + الترتيب
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: theme.textPrimary),
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم الغرض لمقارنة الأسعار...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: theme.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<SortOrder>(
                tooltip: 'ترتيب',
                color: theme.surface,
                onSelected: (v) => setState(() => _activeSort = v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: SortOrder.newest, child: Text('الأحدث أولاً')),
                  PopupMenuItem(value: SortOrder.oldest, child: Text('الأقدم أولاً')),
                  PopupMenuItem(value: SortOrder.priceHigh, child: Text('الأعلى سعراً')),
                  PopupMenuItem(value: SortOrder.priceLow, child: Text('الأقل سعراً')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: theme.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.border),
                  ),
                  child: Icon(Icons.sort_rounded, color: theme.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // فلاتر التصنيف
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['الكل', ...widget.settings.categories].map((cat) {
                final active = _filterCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(cat, style: const TextStyle(fontSize: 12)),
                    selected: active,
                    selectedColor: theme.primary.withAlpha(45),
                    onSelected: (_) => setState(() => _filterCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // قائمة المشتريات
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: theme.primary))
                : filtered.isEmpty
                    ? Center(
                        child: Text(
                          _expenses.isEmpty
                              ? 'لا توجد مشتريات مسجلة بعد.\nأضف أول غرض من النموذج الجانبي!'
                              : 'لا توجد نتائج مطابقة للبحث.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final item = filtered[i];
                          return InkWell(
                            onTap: () => _openDetailsModal(item),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.card,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: theme.border),
                              ),
                              child: Row(
                                children: [
                                  _ThumbAvatar(path: item.productImagePath, theme: theme),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.itemName,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: theme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 8,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: theme.primary.withAlpha(28),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                item.category,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: theme.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              _formatDate(item.createdAt),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: theme.textSecondary,
                                              ),
                                            ),
                                            if (item.productImagePath != null)
                                              Icon(Icons.photo_outlined, size: 15, color: theme.secondary),
                                            if (item.receiptImagePath != null)
                                              const Icon(Icons.receipt_long, size: 15, color: Colors.orange),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    widget.settings.formatPrice(item.price),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: theme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: 'تعديل',
                                    icon: Icon(Icons.edit_outlined, size: 19, color: theme.textSecondary),
                                    onPressed: () => _openEditDialog(item),
                                  ),
                                  IconButton(
                                    tooltip: 'حذف',
                                    icon: Icon(Icons.delete_outline, size: 20, color: Colors.red.shade400),
                                    onPressed: () => _deleteExpense(item),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _HeaderActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppThemeConfig theme;
  final VoidCallback onTap;

  const _HeaderActionChip({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: theme.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickThemeTile extends StatelessWidget {
  final AppThemeConfig item;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickThemeTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: item.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? item.primary : item.border,
            width: isSelected ? 2.2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [item.primary, item.secondary]),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: item.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPreviewBox extends StatelessWidget {
  final String title;
  final String? imagePath;
  final IconData icon;
  final AppThemeConfig theme;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onClear;

  const _PhotoPreviewBox({
    required this.title,
    required this.imagePath,
    required this.icon,
    required this.theme,
    required this.onCamera,
    required this.onGallery,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null && File(imagePath!).existsSync();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasImage ? theme.primary : theme.border,
          width: hasImage ? 1.6 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: theme.textPrimary,
                ),
              ),
              if (hasImage)
                InkWell(
                  onTap: onClear,
                  child: const Icon(Icons.close, size: 18, color: Colors.redAccent),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 110,
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.bg,
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? Image.file(File(imagePath!), fit: BoxFit.cover)
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 32, color: theme.textSecondary),
                      const SizedBox(height: 4),
                      Text(
                        'لا توجد صورة',
                        style: TextStyle(fontSize: 11, color: theme.textSecondary),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCamera,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.primary,
                    side: BorderSide(color: theme.border),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, size: 16),
                  label: const Text('كاميرا', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onGallery,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.textPrimary,
                    side: BorderSide(color: theme.border),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                  label: const Text('معرض', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LargeImageViewerBox extends StatelessWidget {
  final String title;
  final String? imagePath;
  final IconData emptyIcon;
  final AppThemeConfig theme;

  const _LargeImageViewerBox({
    required this.title,
    required this.imagePath,
    required this.emptyIcon,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final exists = imagePath != null && File(imagePath!).existsSync();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.bold, color: theme.textPrimary),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: exists
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: InteractiveViewer(
                      minScale: 1,
                      maxScale: 4,
                      child: Image.file(
                        File(imagePath!),
                        fit: BoxFit.contain,
                        width: double.infinity,
                      ),
                    ),
                  )
                : Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(emptyIcon, size: 48, color: theme.textSecondary),
                        const SizedBox(height: 6),
                        Text(
                          'لم يتم إرفاق صورة',
                          style: TextStyle(color: theme.textSecondary),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ThumbAvatar extends StatelessWidget {
  final String? path;
  final AppThemeConfig theme;
  const _ThumbAvatar({required this.path, required this.theme});

  @override
  Widget build(BuildContext context) {
    final exists = path != null && File(path!).existsSync();
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: theme.primary.withAlpha(28),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: exists
          ? Image.file(File(path!), fit: BoxFit.cover)
          : Icon(Icons.shopping_bag_outlined, color: theme.primary),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final AppThemeConfig theme;
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: theme.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: theme.primary,
          ),
        ),
      ],
    );
  }
}
EOF

echo "=================================================="
echo "تم تحديث التصميم والثيمات والإعدادات بنجاح!"
echo "=================================================="
