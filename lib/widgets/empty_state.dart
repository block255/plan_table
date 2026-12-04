import 'package:flutter/material.dart';

import '../theme/palette.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 46, color: const Color(0xFFD8CFC4)),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(fontSize: 14, color: AppPalette.inkSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: AppPalette.gray),
          ),
        ],
      ),
    );
  }
}
