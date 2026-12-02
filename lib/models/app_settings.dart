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

enum ScreenOrientationMode { auto, landscape, portrait }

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
  final ScreenOrientationMode orientationMode;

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
    this.orientationMode = ScreenOrientationMode.auto,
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
    ScreenOrientationMode? orientationMode,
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
      orientationMode: orientationMode ?? this.orientationMode,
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
      'orientationMode': orientationMode.name,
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
        orientationMode: ScreenOrientationMode.values.firstWhere(
          (e) => e.name == m['orientationMode'],
          orElse: () => ScreenOrientationMode.auto,
        ),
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
