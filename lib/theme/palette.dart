import 'package:flutter/material.dart';

/// 全局配色。换整套视觉只改这里。
class AppPalette {
  const AppPalette._();

  static const Color background = Color(0xFFFAF7F2);
  static const Color card = Color(0xFFFFFFFF);
  static const Color navBar = Color(0xFFFDFBF8);
  static const Color ink = Color(0xFF2B2724);
  static const Color inkSecondary = Color(0xFF8C837A);
  static const Color line = Color(0xFFEFE8DF);
  static const Color field = Color(0xFFFBF8F3);
  static const Color accent = Color(0xFFC08552);
  static const Color accentSoft = Color(0xFFF5E9DB);
  static const Color accentInk = Color(0xFFA9764F);
  static const Color red = Color(0xFFD4514B);
  static const Color green = Color(0xFF4E8F63);
  static const Color greenSoft = Color(0xFFA9BFAF);
  static const Color gray = Color(0xFFA69C92);
  static const Color checkBorder = Color(0xFFDCD3C8);
  static const Color dragHandle = Color(0xFFD5CBC0);

  /// 条目颜色：只染左侧色条与卡片底色。
  static const List<Color> itemColors = <Color>[
    Color(0xFFC97B5E), // 陶土
    Color(0xFFC98A4B), // 赭石
    Color(0xFFD9A441), // 琥珀
    Color(0xFF8A9B5C), // 苔绿
    Color(0xFF5E8C74), // 松绿
    Color(0xFF6C7FA6), // 靛蓝
    Color(0xFF9A7FA6), // 藤紫
    Color(0xFFB98A8A), // 灰粉
  ];

  static const List<String> itemColorNames = <String>[
    '陶土',
    '赭石',
    '琥珀',
    '苔绿',
    '松绿',
    '靛蓝',
    '藤紫',
    '灰粉',
  ];

  static Color? colorAt(int? index) {
    if (index == null || index < 0 || index >= itemColors.length) return null;
    return itemColors[index];
  }

  static Color tintFor(Color? color) {
    if (color == null) return card;
    return Color.alphaBlend(color.withValues(alpha: 0.07), card);
  }
}
