import 'package:flutter/material.dart';

import '../models/plan_item.dart';
import '../theme/palette.dart';
import '../utils/date_text.dart';

class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onToggleDone,
    this.number,
    this.status,
    this.selected = false,
    this.selectionMode = false,
    this.onLongPress,
    this.trailing,
  });

  final PlanItem item;
  final int? number;
  final DdlStatus? status;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;
  final VoidCallback? onLongPress;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Color? color = AppPalette.colorAt(item.color);
    final bool done = item.isDone;
    final bool overdue = status == DdlStatus.overdue;

    final Color titleColor = done
        ? AppPalette.green
        : overdue
            ? AppPalette.gray
            : AppPalette.ink;
    final Color descColor = done
        ? AppPalette.greenSoft
        : overdue
            ? AppPalette.gray
            : AppPalette.inkSecondary;
    final Color dateColor = done
        ? AppPalette.green
        : overdue
            ? AppPalette.gray
            : AppPalette.red;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 6,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          color: AppPalette.tintFor(color),
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Stack(
              children: <Widget>[
                if (color != null)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: SizedBox(width: 4, child: ColoredBox(color: color)),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _CompletionDot(
                        active: selectionMode ? selected : done,
                        isSelection: selectionMode,
                        onTap: selectionMode ? onTap : onToggleDone,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                if (number != null) ...<Widget>[
                                  _NumberBadge(number: number!),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      height: 1.35,
                                      color: titleColor,
                                      decoration: done
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                      decorationColor: titleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (status != null && item.dueDate != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  formatDueLabel(item, DateTime.now()),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: .1,
                                    color: dateColor,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            if (item.description.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  item.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.5,
                                    color: descColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionDot extends StatelessWidget {
  const _CompletionDot({
    required this.active,
    required this.onTap,
    this.isSelection = false,
  });

  final bool active;
  final bool isSelection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fill = isSelection ? AppPalette.accent : AppPalette.green;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 21,
        height: 21,
        margin: const EdgeInsets.only(top: 1),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? fill : Colors.white,
          border: Border.all(
            color: active ? fill : AppPalette.checkBorder,
            width: 1.7,
          ),
        ),
        child: active
            ? const Icon(Icons.check, size: 13, color: Colors.white)
            : null,
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 17,
      height: 17,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppPalette.accentSoft,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        '$number',
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: AppPalette.accentInk,
        ),
      ),
    );
  }
}
