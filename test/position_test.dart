import 'package:flutter_test/flutter_test.dart';
import 'package:plan_table/models/plan_item.dart';

PlanItem short(int position, String title) {
  return PlanItem(
    id: title,
    kind: ItemKind.shortTerm,
    title: title,
    createdAt: DateTime(2026, 1, 1),
    position: position,
  );
}

void main() {
  group('手动序号', () {
    test('按 position 排序', () {
      final List<PlanItem> items = <PlanItem>[
        short(2, 'c'),
        short(0, 'a'),
        short(1, 'b'),
      ];
      final List<String> order = sortedByKind(ItemKind.shortTerm, items)
          .map((PlanItem e) => e.title)
          .toList();
      expect(order, <String>['a', 'b', 'c']);
    });

    test('重排后序号变成 0..n-1', () {
      final List<PlanItem> moved = <PlanItem>[
        short(7, 'b'),
        short(9, 'c'),
        short(12, 'a'),
      ];
      final List<PlanItem> normalized = withNormalizedPositions(moved);
      expect(
        normalized.map((PlanItem e) => e.position).toList(),
        <int>[0, 1, 2],
      );
      expect(
        normalized.map((PlanItem e) => e.title).toList(),
        <String>['b', 'c', 'a'],
      );
    });
  });
}
