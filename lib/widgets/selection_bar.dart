import 'package:flutter/material.dart';

import '../theme/palette.dart';

class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.count,
    required this.onDelete,
  });

  final int count;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
      decoration: const BoxDecoration(
        color: AppPalette.navBar,
        border: Border(top: BorderSide(color: AppPalette.line)),
      ),
      child: Row(
        children: <Widget>[
          Text(
            '已选 $count 项',
            style: const TextStyle(fontSize: 13, color: AppPalette.inkSecondary),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 19, color: AppPalette.red),
            label: const Text('删除', style: TextStyle(color: AppPalette.red)),
          ),
        ],
      ),
    );
  }
}
