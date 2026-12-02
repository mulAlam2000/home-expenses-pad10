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
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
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
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'إعدادات التطبيق الشاملة',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: theme.textPrimary,
                            ),
                          ),
                          Text(
                            'تُحفظ وتُطبق فوراً على جهازك',
                            style: TextStyle(fontSize: 11, color: theme.textSecondary),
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

              // Responsive Body (Sidebar on Wide, Top Tabs on Narrow)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 620;
                    if (!wide) {
                      return Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: theme.card,
                              border: Border(bottom: BorderSide(color: theme.border)),
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: List.generate(tabs.length, (i) {
                                  final active = _tabIndex == i;
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: ChoiceChip(
                                      avatar: Icon(
                                        tabs[i].$1,
                                        size: 16,
                                        color: active ? theme.primary : theme.textSecondary,
                                      ),
                                      label: Text(tabs[i].$2, style: const TextStyle(fontSize: 12)),
                                      selected: active,
                                      selectedColor: theme.primary.withAlpha(35),
                                      onSelected: (_) => setState(() => _tabIndex = i),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: _buildCurrentTab(theme),
                            ),
                          ),
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 215,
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
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: active ? theme.primary.withAlpha(30) : Colors.transparent,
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
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(22),
                            child: _buildCurrentTab(theme),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTab(AppThemeConfig theme) {
    return switch (_tabIndex) {
      0 => _buildAppearanceTab(theme),
      1 => _buildCurrencyBudgetTab(theme),
      2 => _buildCategoriesCameraTab(theme),
      _ => _buildLayoutDataTab(theme),
    };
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
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('حجم النصوص:', style: TextStyle(color: theme.textPrimary)),
            ...[('صغير', 0.92), ('متوسط', 1.0), ('كبير', 1.12)].map((item) {
              final selected = (_draft.fontScale - item.$2).abs() < 0.03;
              return ChoiceChip(
                label: Text(item.$1),
                selected: selected,
                onSelected: (_) => _update(_draft.copyWith(fontScale: item.$2)),
              );
            }),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'نعومة حواف البطاقات (${_draft.cornerRadius.round()})',
          style: TextStyle(color: theme.textPrimary),
        ),
        Slider(
          value: _draft.cornerRadius,
          min: 8,
          max: 28,
          divisions: 5,
          onChanged: (v) => _update(_draft.copyWith(cornerRadius: v)),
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
        width: 140,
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
        width: 13,
        height: 13,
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
        const SizedBox(height: 14),
        TextField(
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
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('إظهار الكسور العشرية (.00)', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
          value: _draft.showDecimals,
          onChanged: (v) => _update(_draft.copyWith(showDecimals: v)),
        ),
        const SizedBox(height: 18),
        _sectionTitle('📊 الميزانية الشهرية (اختياري)', theme),
        const SizedBox(height: 6),
        Text(
          'حدد سقف مصروفات الشهر ليظهر لك شريط متابعة وتنبيه عند الاقتراب من الحد.',
          style: TextStyle(fontSize: 12, color: theme.textSecondary),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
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
            if (_draft.monthlyBudget > 0) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  _budgetCtrl.clear();
                  _update(_draft.copyWith(monthlyBudget: 0));
                },
                child: const Text('إلغاء'),
              ),
            ],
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
        Text(
          'جودة ضغط الصور: ${_draft.imageQuality}%',
          style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600),
        ),
        Slider(
          value: _draft.imageQuality.toDouble(),
          min: 30,
          max: 100,
          divisions: 14,
          label: '${_draft.imageQuality}%',
          onChanged: (v) => _update(_draft.copyWith(imageQuality: v.round())),
        ),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('الدقة القصوى:', style: TextStyle(color: theme.textPrimary)),
            ...[1024, 1600, 2400].map((px) {
              return ChoiceChip(
                label: Text('${px}px'),
                selected: _draft.maxImageWidth == px,
                onSelected: (_) => _update(_draft.copyWith(maxImageWidth: px)),
              );
            }),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('إظهار مربع صورة المنتج', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
          value: _draft.showProductPhotoBox,
          onChanged: (v) => _update(_draft.copyWith(showProductPhotoBox: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('إظهار مربع صورة الفاتورة', style: TextStyle(color: theme.textPrimary, fontSize: 14)),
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
                  hintText: 'تصنيف جديد...',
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
        _sectionTitle('🔄 اتجاه الشاشة (Orientation)', theme),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            (ScreenOrientationMode.auto, 'تلقائي (حسب التابلت/الهاتف)'),
            (ScreenOrientationMode.landscape, 'أفقي ثابت (Landscape)'),
            (ScreenOrientationMode.portrait, 'عمودي ثابت (Portrait)'),
          ].map((item) {
            return ChoiceChip(
              label: Text(item.$2, style: const TextStyle(fontSize: 12)),
              selected: _draft.orientationMode == item.$1,
              onSelected: (_) => _update(_draft.copyWith(orientationMode: item.$1)),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _sectionTitle('📱 تخطيط الشاشة العريضة', theme),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            (SplitPreset.balanced, 'متوازن (50 / 50)'),
            (SplitPreset.listFocus, 'تكبير القائمة (40 / 60)'),
            (SplitPreset.formFocus, 'تكبير الإدخال (55 / 45)'),
          ].map((item) {
            return ChoiceChip(
              label: Text(item.$2, style: const TextStyle(fontSize: 12)),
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
          runSpacing: 8,
          children: [
            (SortOrder.newest, 'الأحدث أولاً'),
            (SortOrder.oldest, 'الأقدم أولاً'),
            (SortOrder.priceHigh, 'الأعلى سعراً'),
            (SortOrder.priceLow, 'الأقل سعراً'),
          ].map((item) {
            return ChoiceChip(
              label: Text(item.$2, style: const TextStyle(fontSize: 12)),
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
              label: const Text('نسخ نسخة JSON'),
            ),
            OutlinedButton.icon(
              onPressed: () => _showImportDialog(theme),
              icon: const Icon(Icons.upload_rounded),
              label: const Text('استيراد JSON'),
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
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('تأكيد مسح كل السجلات نهائياً؟', style: TextStyle(color: Colors.redAccent)),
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
