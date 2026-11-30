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
