import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../db/database_helper.dart';
import '../models/expense.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _searchController = TextEditingController();
  final _picker = ImagePicker();

  final List<String> _categories = const [
    'خضروات وفواكه',
    'بقالة',
    'لحوم وألبان',
    'منظفات',
    'صحة وعناية',
    'أخرى',
  ];

  final List<String> _currencies = const ['ج.م', 'ج.س', 'ر.س', 'د.إ', '\$'];
  String _currency = 'ج.م';

  String _selectedCategory = 'بقالة';
  String _filterCategory = 'الكل';
  String _searchQuery = '';

  String? _tempProductImagePath;
  String? _tempReceiptImagePath;
  bool _isSaving = false;
  bool _isLoading = true;

  List<Expense> _expenses = [];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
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
        imageQuality: 70, // ضغط الصورة 70% لتوفير مساحة التابلت
        maxWidth: 1600,
      );
      if (picked == null || !mounted) return;
      setState(() {
        if (isProduct) {
          _tempProductImagePath = picked.path;
        } else {
          _tempReceiptImagePath = picked.path;
        }
      });
    } catch (e) {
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

  Future<void> _confirmDelete(Expense expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف السجل'),
          content: Text('هل تريد حذف "${expense.itemName}" وصوره نهائياً؟'),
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
    if (confirm == true) {
      await DatabaseHelper.instance.deleteExpense(expense);
      await _loadExpenses();
    }
  }

  void _openDetailsModal(Expense expense) {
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860, maxHeight: 620),
            child: Padding(
              padding: const EdgeInsets.all(20),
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
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${expense.category}  •  ${_formatDate(expense.createdAt)}',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F766E).withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${expense.price.toStringAsFixed(2)} $_currency',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  if (previousPrices.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Text(
                        'مقارنة الأسعار السابقة لنفس الغرض: ' +
                            previousPrices
                                .take(4)
                                .map((e) =>
                                    '${e.price.toStringAsFixed(2)} $_currency (${_shortDate(e.createdAt)})')
                                .join('  |  '),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.amber.shade900,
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
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _LargeImageViewerBox(
                            title: 'صورة الفاتورة',
                            imagePath: expense.receiptImagePath,
                            emptyIcon: Icons.receipt_long_outlined,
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
    return _expenses.where((e) {
      final matchesCat =
          _filterCategory == 'الكل' || e.category == _filterCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          e.itemName.toLowerCase().contains(q) ||
          e.category.toLowerCase().contains(q);
      return matchesCat && matchesSearch;
    }).toList();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y/$m/$d  $hh:$mm';
  }

  String _shortDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredExpenses;
    final totalAll = _expenses.fold<double>(0, (s, e) => s + e.price);
    final totalFiltered = filtered.fold<double>(0, (s, e) => s + e.price);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.shopping_cart_checkout, size: 24),
            SizedBox(width: 10),
            Text(
              'مشترياتي — مصروفات المنزل',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _currency,
                dropdownColor: const Color(0xFF115E59),
                iconEnabledColor: Colors.white,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                items: _currencies
                    .map((c) => DropdownMenuItem(value: c, child: Text('العملة: $c')))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _currency = v);
                },
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTabletWide = constraints.maxWidth >= 720;
          if (!isTabletWide) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _buildAddFormCard(),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 520,
                    child: _buildListPane(filtered, totalAll, totalFiltered),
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
                // النصف الأيمن (في RTL البداية يمين): نموذج الإضافة ومعاينة الصور
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    child: _buildAddFormCard(),
                  ),
                ),
                const SizedBox(width: 16),
                // النصف الأيسر: الإجمالي + البحث + القائمة
                Expanded(
                  flex: 6,
                  child: _buildListPane(filtered, totalAll, totalFiltered),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddFormCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'إضافة غرض جديد',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'اسم الغرض (مثال: زيت طعام)',
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'السعر ($_currency)',
                    prefixIcon: const Icon(Icons.payments_outlined),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'التصنيف:',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _categories.map((cat) {
              final selected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(cat),
                selected: selected,
                selectedColor: const Color(0xFF0F766E).withAlpha(35),
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'التقاط ومعاينة الصور (تُضغط تلقائياً بنسبة 70%):',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PhotoPreviewBox(
                  title: 'صورة المنتج',
                  imagePath: _tempProductImagePath,
                  icon: Icons.shopping_bag_outlined,
                  onCamera: () => _pickImage(isProduct: true, source: ImageSource.camera),
                  onGallery: () => _pickImage(isProduct: true, source: ImageSource.gallery),
                  onClear: () => setState(() => _tempProductImagePath = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PhotoPreviewBox(
                  title: 'صورة الفاتورة',
                  imagePath: _tempReceiptImagePath,
                  icon: Icons.receipt_long_outlined,
                  onCamera: () => _pickImage(isProduct: false, source: ImageSource.camera),
                  onGallery: () => _pickImage(isProduct: false, source: ImageSource.gallery),
                  onClear: () => setState(() => _tempReceiptImagePath = null),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _isSaving ? null : _saveExpense,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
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
    List<Expense> filtered,
    double totalAll,
    double totalFiltered,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // شريط الإجماليات العلوي
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F766E).withAlpha(18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SummaryStat(
                  label: 'إجمالي المصروفات',
                  value: '${totalAll.toStringAsFixed(2)} $_currency',
                ),
                Container(width: 1, height: 32, color: Colors.grey.shade300),
                _SummaryStat(
                  label: 'المجموع المعروض',
                  value: '${totalFiltered.toStringAsFixed(2)} $_currency',
                ),
                Container(width: 1, height: 32, color: Colors.grey.shade300),
                _SummaryStat(
                  label: 'عدد المشتريات',
                  value: '${filtered.length}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // شريط البحث ومقارنة الأسعار
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'ابحث باسم الغرض لمقارنة أسعاره السابقة...',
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
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // فلاتر التصنيف السريعة
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['الكل', ..._categories].map((cat) {
                final active = _filterCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(cat, style: const TextStyle(fontSize: 12)),
                    selected: active,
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
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Text(
                          _expenses.isEmpty
                              ? 'لا توجد مشتريات مسجلة بعد.\nأضف أول غرض من النموذج الجانبي!'
                              : 'لا توجد نتائج مطابقة للبحث.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade500),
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
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Row(
                                children: [
                                  _ThumbAvatar(path: item.productImagePath),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.itemName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 8,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              item.category,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.teal.shade700,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              _formatDate(item.createdAt),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                            if (item.productImagePath != null)
                                              const Icon(Icons.photo_outlined, size: 15, color: Colors.teal),
                                            if (item.receiptImagePath != null)
                                              const Icon(Icons.receipt_long, size: 15, color: Colors.orange),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${item.price.toStringAsFixed(2)} $_currency',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: Colors.red.shade400,
                                    ),
                                    onPressed: () => _confirmDelete(item),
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

class _PhotoPreviewBox extends StatelessWidget {
  final String title;
  final String? imagePath;
  final IconData icon;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onClear;

  const _PhotoPreviewBox({
    required this.title,
    required this.imagePath,
    required this.icon,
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
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasImage ? const Color(0xFF0F766E) : Colors.grey.shade300,
          width: hasImage ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              if (hasImage)
                InkWell(
                  onTap: onClear,
                  child: const Icon(Icons.close, size: 18, color: Colors.red),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 115,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? Image.file(File(imagePath!), fit: BoxFit.cover)
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 34, color: Colors.grey.shade500),
                      const SizedBox(height: 4),
                      Text(
                        'لا توجد صورة',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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

  const _LargeImageViewerBox({
    required this.title,
    required this.imagePath,
    required this.emptyIcon,
  });

  @override
  Widget build(BuildContext context) {
    final exists = imagePath != null && File(imagePath!).existsSync();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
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
                        Icon(emptyIcon, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 6),
                        Text(
                          'لم يتم إرفاق صورة',
                          style: TextStyle(color: Colors.grey.shade500),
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
  const _ThumbAvatar({required this.path});

  @override
  Widget build(BuildContext context) {
    final exists = path != null && File(path!).existsSync();
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF0F766E).withAlpha(22),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: exists
          ? Image.file(File(path!), fit: BoxFit.cover)
          : const Icon(Icons.shopping_bag_outlined, color: Color(0xFF0F766E)),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F766E),
          ),
        ),
      ],
    );
  }
}
